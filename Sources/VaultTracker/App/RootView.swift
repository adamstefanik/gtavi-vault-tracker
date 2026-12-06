import SwiftUI
import VaultTrackerCore

/// App shell: custom top bar, three tabs with their own navigation stacks and a custom tab bar.
struct RootView: View {
    @State private var repository: VaultRepository
    @State private var listModel: VaultListViewModel
    @State private var mapModel: MapViewModel
    @State private var shell: AppShellViewModel
    @State private var settingsModel: SettingsViewModel
    @State private var paths: [AppTab: [String]] = [:]
    @State private var barHeight: CGFloat = 0

    init() {
        let persistence = PersistenceService()
        let repository = VaultRepository(persistence: persistence, catalogService: CatalogService())
        let listModel = VaultListViewModel(repository: repository)
        _repository = State(initialValue: repository)
        _listModel = State(initialValue: listModel)
        _mapModel = State(initialValue: MapViewModel(repository: repository))
        _shell = State(initialValue: AppShellViewModel(repository: repository))
        _settingsModel = State(initialValue: SettingsViewModel(repository: repository))
    }

    var body: some View {
        // Not a TabView: the system tab bar (and its swipe gesture) would show up behind ours.
        // All tabs stay alive so scroll position and navigation survive tab switches.
        // The bar floats over the content. Each tab reserves its height as a bottom inset, so lists scroll
        // under the glass and the map stops above it.
        ZStack {
            page(.vaults) { tab(.vaults, showsTopBar: false) { VaultListView(model: listModel).navigationTitle("All Vaults") } }
            page(.map) { tab(.map) { MapScreen(model: mapModel).navigationTitle("Map") } }
            page(.settings) { tab(.settings) { SettingsView(model: settingsModel).navigationTitle("Settings") } }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottom) {
            VStack(spacing: 0) {
                if let message = shell.saveErrorMessage {
                    SaveErrorBanner(message: message) { shell.dismissSaveError() }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                AppTabBar(shell: shell) { paths[$0] = [] }
            }
            .animation(.smooth, value: shell.saveErrorMessage)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { barHeight = $0 }
        }
        .background { shellBackground(for: shell.selectedTab) }
        .environment(repository)
        .preferredColorScheme(.dark)
        .font(AppFont.text(.body))
        .task {
            repository.load()
            #if DEBUG
            DebugLaunchOptions.apply(shell: shell, map: mapModel)
            if let id = DebugLaunchOptions.vaultToOpen {
                shell.select(.vaults)
                paths[.vaults] = [id]
            }
            #endif
            await repository.sync()
        }
    }

    /// One tab: its own navigation stack with the top bar on the root screen. Pushed screens
    /// (vault detail) show the regular navigation bar instead. A tab that scrolls its own header
    /// away (Vaults) passes `showsTopBar: false` and draws the `TopBar` inside its scroll view.
    private func tab(_ tab: AppTab, showsTopBar: Bool = true, @ViewBuilder content: () -> some View) -> some View {
        NavigationStack(path: Binding(get: { paths[tab] ?? [] }, set: { paths[tab] = $0 })) {
            content()
                .background { shellBackground(for: tab) }
                .safeAreaInset(edge: .top, spacing: 0) {
                    if showsTopBar { TopBar() }
                }
                .safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: barHeight) }
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: String.self) { id in
                    VaultDetailView(vaultId: id, repository: repository) { vaultId in
                        // Leaves the detail, so coming back to the Vaults tab shows the list.
                        paths[tab] = []
                        mapModel.showOnMap(vaultId)
                        shell.select(.map)
                    }
                }
        }
    }

    /// Map tab uses the flat color of the map artwork; the other tabs use the blurred app background.
    @ViewBuilder
    private func shellBackground(for tab: AppTab) -> some View {
        if tab == .map { MapTabBackground() } else { AppBackground() }
    }

    /// Shows the tab only while it is selected; hidden tabs are not touchable or read by VoiceOver.
    private func page(_ tab: AppTab, @ViewBuilder content: () -> some View) -> some View {
        let isSelected = shell.selectedTab == tab
        return content()
            .opacity(isSelected ? 1 : 0)
            .allowsHitTesting(isSelected)
            .accessibilityHidden(!isSelected)
    }
}
