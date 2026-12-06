import Foundation
import XCTest
@testable import VaultTrackerCore

final class CatalogTests: XCTestCase {
    func testBundledCatalogDecodes() throws {
        let catalog = try BundledCatalog.load()
        XCTAssertEqual(catalog.version, 3)
        XCTAssertEqual(catalog.vaults.count, 8)
    }

    func testPacificReserveFields() throws {
        let vault = try XCTUnwrap(BundledCatalog.load().vaults.first { $0.id == "vl-094" })
        XCTAssertEqual(vault.securityTier, .high)
        XCTAssertEqual(vault.priority, .alpha)
        XCTAssertEqual(vault.heistPlan.map(\.step), [1, 2, 3, 4, 5, 6])
        XCTAssertEqual(vault.heistPlan[0].window, "14:00 - 16:00")
        XCTAssertNil(vault.heistPlan[0].tag)
        XCTAssertEqual(vault.displayCode, "#VL-094")
    }

    func testEveryVaultHasAPlanWithOneWindow() throws {
        for vault in try BundledCatalog.load().vaults {
            XCTAssertEqual(vault.heistPlan.map(\.step), [1, 2, 3, 4, 5, 6], vault.id)
            XCTAssertEqual(vault.heistPlan.compactMap(\.window).count, 1, vault.id)
        }
    }

    func testTierNumbersAndLabels() {
        XCTAssertEqual([SecurityTier.low, .med, .high].map(\.number), [1, 2, 3])
        XCTAssertEqual(SecurityTier.high.shortLabel, "TIER 3")
    }

    func testDisplayStatus() throws {
        let vault = try XCTUnwrap(BundledCatalog.load().vaults.first { $0.id == "vl-005" })
        XCTAssertEqual(vault.displayStatus(isRobbed: false), "PRIME TARGET")
        XCTAssertEqual(vault.displayStatus(isRobbed: true), "ROBBED")
    }

    func testPayoutFormats() throws {
        let vault = try XCTUnwrap(BundledCatalog.load().vaults.first { $0.id == "vl-094" })
        XCTAssertEqual(vault.payoutShort, "$250k – $450k")
        XCTAssertEqual(vault.payoutLong, "$250,000 – $450,000")
    }

    func testMalformedJSONThrows() {
        XCTAssertThrowsError(try Catalog.decode(Data("{\"version\":".utf8)))
    }

    func testCatalogWithoutVaultsIsRejected() {
        let json = Data(#"{"version":2,"updatedAt":"x","vaults":[]}"#.utf8)
        XCTAssertThrowsError(try Catalog.decode(json)) { XCTAssertEqual($0 as? CatalogError, .noVaults) }
    }

    func testDuplicateVaultIdsAreRejected() throws {
        let source = try BundledCatalog.load()
        let broken = Catalog(version: 2, updatedAt: "", vaults: source.vaults + [source.vaults[0]])
        XCTAssertThrowsError(try Catalog.decode(JSONEncoder().encode(broken))) {
            XCTAssertEqual($0 as? CatalogError, .duplicateIds)
        }
    }

    /// The app ships a copy of api/vaults.json; this fails when the two drift apart.
    func testBundledCopyMatchesAPIFile() throws {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        let api = try Data(contentsOf: root.appendingPathComponent("api/vaults.json"))
        XCTAssertEqual(try Catalog.decode(api), try BundledCatalog.load())
    }

    func testRegionsAreJustTheCityName() throws {
        for vault in try BundledCatalog.load().vaults {
            XCTAssertFalse(vault.region.contains("//"), vault.region)
        }
    }

    func testBackEntryLabelFollowsTheCatalog() throws {
        let vault = try XCTUnwrap(BundledCatalog.load().vaults.first)
        XCTAssertEqual(vault.backEntryLabel, "UNKNOWN")
    }
}
