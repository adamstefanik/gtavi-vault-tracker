import Observation

public enum AppTab: String, CaseIterable, Identifiable, Sendable {
    case vaults, map, settings

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .vaults: "Vaults"
        case .map: "Map"
        case .settings: "Settings"
        }
    }

    /// SF Symbol name.
    public var systemImage: String {
        switch self {
        case .vaults: "shield"
        case .map: "mappin"
        case .settings: "gearshape"
        }
    }
}

/// State of the app shell: selected tab and the top bar search.
@MainActor @Observable
public final class AppShellViewModel {
    public private(set) var selectedTab: AppTab = .vaults
    public private(set) var isSearching = false

    private let listModel: VaultListViewModel
    private let repository: VaultRepository?

    public init(listModel: VaultListViewModel, repository: VaultRepository? = nil) {
        self.listModel = listModel
        self.repository = repository
    }

    /// Set while the last write to disk failed, e.g. "PROGRESS COULD NOT BE SAVED".
    public var saveErrorMessage: String? { repository?.saveError?.uppercased().replacing(/\.$/, with: "") }

    public func dismissSaveError() { repository?.saveError = nil }

    public func select(_ tab: AppTab) {
        selectedTab = tab
        // Search filters the vault list, so it only makes sense on that tab.
        if tab != .vaults { closeSearch() }
    }

    /// Opens the search field on the Vaults tab, or closes it and clears the query.
    public func toggleSearch() {
        if isSearching {
            closeSearch()
        } else {
            selectedTab = .vaults
            isSearching = true
        }
    }

    public func closeSearch() {
        isSearching = false
        listModel.searchText = ""
    }
}
