import XCTest
@testable import VaultTrackerCore

@MainActor
final class AppShellViewModelTests: XCTestCase {
    func testSaveErrorIsShownUntilDismissed() {
        let persistence = MockPersistence()
        let repository = VaultRepository(persistence: persistence, bundledCatalog: { makeCatalog(["a"]) })
        repository.load()
        let shell = AppShellViewModel(repository: repository)
        XCTAssertNil(shell.saveErrorMessage)

        persistence.failsOnSave = true
        repository.toggleRobbed("a")
        XCTAssertEqual(shell.saveErrorMessage, "PROGRESS COULD NOT BE SAVED")

        shell.dismissSaveError()
        XCTAssertNil(shell.saveErrorMessage)
    }

    func testSaveErrorClearsAfterASuccessfulSave() {
        let persistence = MockPersistence()
        let repository = VaultRepository(persistence: persistence, bundledCatalog: { makeCatalog(["a"]) })
        repository.load()
        let shell = AppShellViewModel(repository: repository)
        persistence.failsOnSave = true
        repository.toggleRobbed("a")
        persistence.failsOnSave = false
        repository.toggleRobbed("a")
        XCTAssertNil(shell.saveErrorMessage)
    }

    func testShellWithoutRepositoryNeverReportsAnError() {
        let shell = AppShellViewModel()
        XCTAssertNil(shell.saveErrorMessage)
        shell.dismissSaveError()
    }

    func testTabsAreVaultsMapSettings() {
        XCTAssertEqual(AppTab.allCases, [.vaults, .map, .settings])
        XCTAssertEqual(AppTab.allCases.map(\.title), ["Vaults", "Map", "Settings"])
        XCTAssertEqual(AppTab.allCases.map(\.systemImage), ["shield", "mappin", "gearshape"])
    }

    func testStartsOnVaults() {
        let shell = AppShellViewModel()
        XCTAssertEqual(shell.selectedTab, .vaults)
    }

    func testSelectSwitchesTab() {
        let shell = AppShellViewModel()
        shell.select(.map)
        XCTAssertEqual(shell.selectedTab, .map)
    }
}
