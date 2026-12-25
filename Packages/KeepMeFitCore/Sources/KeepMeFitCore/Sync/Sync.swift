import Foundation

/// The kinds of thing that are kept in step between devices.
public enum SyncKind: String, Codable, CaseIterable, Sendable {
    case recipe, plan, log, pantry, catalogue, extra, settings
}

public struct SyncKey: Hashable, Sendable, CustomStringConvertible {
    public var kind: SyncKind
    public var id: String

    public init(_ kind: SyncKind, _ id: String) {
        self.kind = kind
        self.id = id
    }

    public var description: String { "\(kind.rawValue)/\(id)" }
}

/// One thing to send to, or received from, the server. `payload` is JSON.
/// A `nil` payload means it was deleted.
public struct SyncChange: Equatable, Sendable {
    public var key: SyncKey
    public var payload: Data?

    public init(key: SyncKey, payload: Data?) {
        self.key = key
        self.payload = payload
    }
}

/// What this device and the server last agreed on. Comparing it with the
/// current data finds changes and deletions without tracking every write.
public struct SyncLedger: Codable, Equatable, Sendable {
    /// Fingerprint of each agreed item, by `SyncKey.description`.
    public var fingerprints: [String: String] = [:]
    /// The newest server sequence number already received.
    public var cursor: Int64 = 0

    public init() {}

    /// Local changes and deletions the server has not seen.
    public func outgoing(_ local: [SyncKey: Data]) -> [SyncChange] {
        var changes = local.compactMap { key, payload in
            fingerprints[key.description] == Self.fingerprint(payload) ? nil : SyncChange(key: key, payload: payload)
        }
        let present = Set(local.keys.map(\.description))
        for name in fingerprints.keys where !present.contains(name) {
            let parts = name.split(separator: "/", maxSplits: 1).map(String.init)
            guard parts.count == 2, let kind = SyncKind(rawValue: parts[0]) else { continue }
            changes.append(SyncChange(key: SyncKey(kind, parts[1]), payload: nil))
        }
        return changes.sorted { $0.key.description < $1.key.description }
    }

    /// The remote changes to apply here. An item edited on this device since the
    /// last sync is left alone, so it wins when it is sent. An item this device
    /// has never synced takes the server's copy.
    public func incoming(_ remote: [SyncChange], local: [SyncKey: Data]) -> [SyncChange] {
        remote.filter { change in
            guard let agreed = fingerprints[change.key.description] else {
                return change.payload != nil || local[change.key] != nil
            }
            guard let mine = local[change.key] else { return false }  // Deleted here.
            return Self.fingerprint(mine) == agreed
        }
    }

    /// Records changes that both sides now have.
    public mutating func agree(_ changes: [SyncChange]) {
        for change in changes {
            fingerprints[change.key.description] = change.payload.map(Self.fingerprint)
        }
    }

    /// FNV-1a. It only has to notice edits, and works on every platform.
    public static func fingerprint(_ data: Data) -> String {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        data.withUnsafeBytes { bytes in
            for byte in bytes {
                hash = (hash ^ UInt64(byte)) &* 0x0000_0100_0000_01b3
            }
        }
        return "\(data.count)-\(String(hash, radix: 16))"
    }
}
