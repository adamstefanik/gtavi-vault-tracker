import XCTest
@testable import VaultTrackerCore

final class HeistPlaybookTests: XCTestCase {
    func testSectionsAreUniqueAndHaveText() {
        let sections = HeistPlaybook.sections
        XCTAssertEqual(Set(sections.map(\.id)).count, sections.count)
        for section in sections {
            XCTAssertFalse(section.title.isEmpty)
            XCTAssertFalse(section.body.isEmpty, section.id)
        }
    }

    func testPlanAndRouteAppearOnce() {
        XCTAssertEqual(HeistPlaybook.sections.filter(\.showsPlan).count, 1)
        XCTAssertEqual(HeistPlaybook.sections.filter(\.showsRoute).count, 1)
    }

    func testSourceURL() {
        XCTAssertEqual(HeistPlaybook.sourceURL.host, "www.ign.com")
    }
}
