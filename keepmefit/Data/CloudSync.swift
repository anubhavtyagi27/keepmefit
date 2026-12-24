import Foundation
import KeepMeFitCloud
import KeepMeFitCore
import Observation
import SwiftData

/// The account, and keeping this device in step with the server.
@Observable
final class CloudSync {
    /// `nil` when the app was built without server details.
    let client: CloudClient?
    private(set) var userID: String?
    private(set) var isSyncing = false
    private(set) var lastSynced: Date?
    var errorMessage: String?

    init() {
        let values = Bundle.main.url(forResource: "Cloud", withExtension: "plist")
            .flatMap { NSDictionary(contentsOf: $0) as? [String: String] } ?? [:]
        client = CloudConfig(url: values["SupabaseURL"] ?? "",
                             publishableKey: values["SupabasePublishableKey"] ?? "")
            .map(CloudClient.init(config:))
        userID = client?.userID
    }

    var isSignedIn: Bool { userID != nil }

    func signIn(idToken: String, nonce: String, context: ModelContext) async {
        guard let client else { return }
        do {
            try await client.signInWithApple(idToken: idToken, nonce: nonce)
            userID = client.userID
            await sync(context)
        } catch {
            errorMessage = "Could not sign in. \(error.localizedDescription)"
        }
    }

    func signOut() async {
        try? await client?.signOut()
        userID = client?.userID
    }

    func deleteAccount() async {
        guard let client, let userID else { return }
        do {
            try await client.deleteAccount()
            try? FileManager.default.removeItem(at: ledgerURL(for: userID))
            self.userID = nil
        } catch {
            errorMessage = "Could not delete the account. \(error.localizedDescription)"
        }
    }

    /// Receives first and then sends, so that a change made here wins over an
    /// older one from the server.
    func sync(_ context: ModelContext) async {
        guard let client, let userID, !isSyncing else { return }
        isSyncing = true
        defer { isSyncing = false }
        do {
            let url = ledgerURL(for: userID)
            var ledger = (try? JSONDecoder().decode(SyncLedger.self, from: Data(contentsOf: url))) ?? SyncLedger()
            let remote = try await client.changes(after: ledger.cursor)

            context.saveNow()
            let snapshot = SyncSnapshot(context: context)
            let incoming = ledger.incoming(remote.changes, local: try snapshot.current())
            try snapshot.apply(incoming)
            let local = try snapshot.current()
            // Agree on this device's encoding, which can differ from the server's.
            ledger.agree(incoming.map { SyncChange(key: $0.key, payload: local[$0.key]) })
            ledger.cursor = remote.cursor
            try save(ledger, to: url)

            let outgoing = ledger.outgoing(local)
            try await client.send(outgoing)
            ledger.agree(outgoing)
            try save(ledger, to: url)
            lastSynced = .now
            errorMessage = nil
        } catch {
            errorMessage = "Sync did not finish. \(error.localizedDescription)"
        }
    }

    /// One ledger per account, so switching accounts never mixes them up.
    private func ledgerURL(for userID: String) -> URL {
        URL.applicationSupportDirectory.appending(path: "sync-\(userID).json")
    }

    private func save(_ ledger: SyncLedger, to url: URL) throws {
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(ledger).write(to: url, options: .atomic)
    }
}
