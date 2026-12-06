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

/// State of the app shell: selected tab and save error banner.
@MainActor @Observable
public final class AppShellViewModel {
    public private(set) var selectedTab: AppTab = .vaults

    private let repository: VaultRepository?

    public init(repository: VaultRepository? = nil) {
        self.repository = repository
    }

    /// Set while the last write to disk failed, e.g. "PROGRESS COULD NOT BE SAVED".
    public var saveErrorMessage: String? { repository?.saveError?.uppercased().replacing(/\.$/, with: "") }

    public func dismissSaveError() { repository?.saveError = nil }

    public func select(_ tab: AppTab) {
        selectedTab = tab
    }
}
