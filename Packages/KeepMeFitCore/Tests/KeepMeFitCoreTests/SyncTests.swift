import Foundation
import Testing
@testable import KeepMeFitCore

struct SyncTests {
    private let soup = SyncKey(.recipe, "soup")
    private let dal = SyncKey(.recipe, "dal")

    private func data(_ text: String) -> Data { Data(text.utf8) }

    @Test func sendsNewChangedAndDeletedItems() {
        var ledger = SyncLedger()
        ledger.agree([SyncChange(key: soup, payload: data("1")), SyncChange(key: dal, payload: data("1"))])
        let rice = SyncKey(.pantry, "rice/basmati")

        let changes = ledger.outgoing([soup: data("2"), rice: data("new")])
        #expect(changes == [
            SyncChange(key: rice, payload: data("new")),
            SyncChange(key: dal, payload: nil),
            SyncChange(key: soup, payload: data("2"))
        ])
    }

    @Test func sendsNothingOnceAgreed() {
        var ledger = SyncLedger()
        let local = [soup: data("1")]
        ledger.agree(ledger.outgoing(local))
        #expect(ledger.outgoing(local).isEmpty)
    }

    @Test func deletionsWithSlashesInTheIdKeepTheirKey() {
        var ledger = SyncLedger()
        let key = SyncKey(.pantry, "rice/basmati")
        ledger.agree([SyncChange(key: key, payload: data("1"))])
        #expect(ledger.outgoing([:]) == [SyncChange(key: key, payload: nil)])
        ledger.agree([SyncChange(key: key, payload: nil)])
        #expect(ledger.outgoing([:]).isEmpty)
    }

    @Test func localEditsAndDeletionsWinOverRemote() {
        var ledger = SyncLedger()
        ledger.agree([SyncChange(key: soup, payload: data("1")), SyncChange(key: dal, payload: data("1"))])
        let remote = [SyncChange(key: soup, payload: data("theirs")), SyncChange(key: dal, payload: data("theirs"))]

        // Soup was edited here and dal deleted here.
        #expect(ledger.incoming(remote, local: [soup: data("mine")]).isEmpty)
    }

    @Test func untouchedItemsTakeRemoteChanges() {
        var ledger = SyncLedger()
        ledger.agree([SyncChange(key: soup, payload: data("1"))])
        let remote = [SyncChange(key: soup, payload: nil)]
        #expect(ledger.incoming(remote, local: [soup: data("1")]) == remote)
    }

    @Test func aFreshDeviceTakesTheServerCopy() {
        let remote = [SyncChange(key: soup, payload: data("theirs")), SyncChange(key: dal, payload: nil)]
        // A default value made on this device must not overwrite the server's.
        #expect(SyncLedger().incoming(remote, local: [soup: data("default")]) == [remote[0]])
    }
}
