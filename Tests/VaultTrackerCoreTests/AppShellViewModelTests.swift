import XCTest
@testable import VaultTrackerCore

@MainActor
final class AppShellViewModelTests: XCTestCase {
    private func makeShell() -> (AppShellViewModel, VaultListViewModel) {
        let repository = VaultRepository(persistence: MockPersistence())
        repository.load()
        let list = VaultListViewModel(repository: repository)
        return (AppShellViewModel(listModel: list), list)
    }

    func testSaveErrorIsShownUntilDismissed() {
        let persistence = MockPersistence()
        let repository = VaultRepository(persistence: persistence, bundledCatalog: { makeCatalog(["a"]) })
        repository.load()
        let shell = AppShellViewModel(listModel: VaultListViewModel(repository: repository), repository: repository)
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
        let shell = AppShellViewModel(listModel: VaultListViewModel(repository: repository), repository: repository)
        persistence.failsOnSave = true
        repository.toggleRobbed("a")
        persistence.failsOnSave = false
        repository.toggleRobbed("a")
        XCTAssertNil(shell.saveErrorMessage)
    }

    func testShellWithoutRepositoryNeverReportsAnError() {
        let (shell, _) = makeShell()
        XCTAssertNil(shell.saveErrorMessage)
        shell.dismissSaveError()
    }

    func testTabsAreVaultsMapSettings() {
        XCTAssertEqual(AppTab.allCases, [.vaults, .map, .settings])
        XCTAssertEqual(AppTab.allCases.map(\.title), ["Vaults", "Map", "Settings"])
        XCTAssertEqual(AppTab.allCases.map(\.systemImage), ["shield", "mappin", "gearshape"])
    }

    func testStartsOnVaultsWithoutSearch() {
        let (shell, _) = makeShell()
        XCTAssertEqual(shell.selectedTab, .vaults)
        XCTAssertFalse(shell.isSearching)
    }

    func testSelectSwitchesTab() {
        let (shell, _) = makeShell()
        shell.select(.map)
        XCTAssertEqual(shell.selectedTab, .map)
    }

    func testSearchOpensOnVaultsTab() {
        let (shell, _) = makeShell()
        shell.select(.settings)
        shell.toggleSearch()
        XCTAssertTrue(shell.isSearching)
        XCTAssertEqual(shell.selectedTab, .vaults)
    }

    func testClosingSearchClearsQuery() {
        let (shell, list) = makeShell()
        shell.toggleSearch()
        list.searchText = "pacific"
        shell.toggleSearch()
        XCTAssertFalse(shell.isSearching)
        XCTAssertEqual(list.searchText, "")
    }

    func testLeavingVaultsTabClosesSearch() {
        let (shell, list) = makeShell()
        shell.toggleSearch()
        list.searchText = "bank"
        shell.select(.map)
        XCTAssertFalse(shell.isSearching)
        XCTAssertEqual(list.searchText, "")
    }
}
