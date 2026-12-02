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
