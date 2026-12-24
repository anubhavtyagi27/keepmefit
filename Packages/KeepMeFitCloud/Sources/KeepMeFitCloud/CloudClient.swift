import Foundation
import KeepMeFitCore
import Supabase

/// Where the server is. The publishable key is safe to ship in an app; row
/// level security is what protects the data.
public struct CloudConfig: Sendable {
    public var url: URL
    public var publishableKey: String

    /// `nil` when either value is missing, which turns accounts and sync off.
    public init?(url: String, publishableKey: String) {
        guard let url = URL(string: url), url.scheme == "https", !publishableKey.isEmpty else { return nil }
        self.url = url
        self.publishableKey = publishableKey
    }
}

/// Per-serving values worked out by the server from a recipe's ingredients.
public struct NutritionEstimate: Sendable {
    public var nutrition: Nutrition
    public var servings: Int
}

public struct CloudClient: Sendable {
    private let client: SupabaseClient

    public init(config: CloudConfig) {
        #if canImport(Security)
        // The session is kept in the Keychain.
        client = SupabaseClient(supabaseURL: config.url, supabaseKey: config.publishableKey)
        #else
        // Linux has no Keychain. This exists so the package compiles in tests.
        client = SupabaseClient(
            supabaseURL: config.url, supabaseKey: config.publishableKey,
            options: SupabaseClientOptions(auth: .init(storage: NoStorage())))
        #endif
    }

    // MARK: Account

    public var userID: String? { client.auth.currentUser?.id.uuidString }

    public func signInWithApple(idToken: String, nonce: String) async throws {
        _ = try await client.auth.signInWithIdToken(
            credentials: OpenIDConnectCredentials(provider: .apple, idToken: idToken, nonce: nonce))
    }

    public func signOut() async throws {
        try await client.auth.signOut()
    }

    /// Removes the account and everything stored for it on the server.
    public func deleteAccount() async throws {
        try await client.functions.invoke("delete-account")
        try? await client.auth.signOut(scope: .local)
    }

    // MARK: Sync

    private struct Row: Codable {
        var kind: String
        var id: String
        var data: AnyJSON?
        var deleted: Bool
        var seq: Int?
    }

    /// Changes made after `cursor`, oldest first, and the cursor to use next.
    public func changes(after cursor: Int64) async throws -> (changes: [SyncChange], cursor: Int64) {
        var changes: [SyncChange] = []
        var cursor = cursor
        while true {
            let rows: [Row] = try await client.from("records")
                .select("kind,id,data,deleted,seq")
                .gt("seq", value: Int(cursor))
                .order("seq", ascending: true)
                .limit(100)
                .execute().value
            for row in rows {
                cursor = max(cursor, Int64(row.seq ?? 0))
                guard let kind = SyncKind(rawValue: row.kind) else { continue }
                let payload = row.deleted ? nil : try row.data.map { try JSONEncoder().encode($0) }
                changes.append(SyncChange(key: SyncKey(kind, row.id), payload: payload))
            }
            if rows.isEmpty { return (changes, cursor) }
        }
    }

    public func send(_ changes: [SyncChange]) async throws {
        // Small batches, because recipe payloads carry photos.
        for start in stride(from: 0, to: changes.count, by: 10) {
            let rows = try changes[start ..< min(start + 10, changes.count)].map { change in
                Row(kind: change.key.kind.rawValue, id: change.key.id,
                    data: try change.payload.map { try JSONDecoder().decode(AnyJSON.self, from: $0) },
                    deleted: change.payload == nil)
            }
            try await client.from("records")
                .upsert(rows, onConflict: "user_id,kind,id", returning: .minimal)
                .execute()
        }
    }

    // MARK: Nutrition

    private struct EstimateRequest: Encodable {
        var title: String
        var servings: Int?
        var ingredients: [String]
    }

    private struct EstimateResponse: Decodable {
        var servings: Int
        var calories: Double
        var protein: Double
        var carbs: Double
        var fat: Double
        var fiber: Double
    }

    public func estimateNutrition(title: String, servings: Int?, ingredients: [String]) async throws -> NutritionEstimate {
        let response: EstimateResponse = try await client.functions.invoke(
            "estimate-recipe",
            options: FunctionInvokeOptions(body: EstimateRequest(title: title, servings: servings, ingredients: ingredients)))
        return NutritionEstimate(
            nutrition: Nutrition(calories: response.calories, protein: response.protein,
                                 carbs: response.carbs, fat: response.fat, fiber: response.fiber),
            servings: response.servings)
    }

    /// A short explanation the server sent with a failed request, if it did.
    public static func serverMessage(_ error: any Error) -> String? {
        guard case let FunctionsError.httpError(_, data) = error,
              let body = try? JSONDecoder().decode([String: String].self, from: data) else { return nil }
        return body["error"]
    }
}

#if !canImport(Security)
private struct NoStorage: AuthLocalStorage {
    func store(key: String, value: Data) throws {}
    func retrieve(key: String) throws -> Data? { nil }
    func remove(key: String) throws {}
}
#endif
