import SwiftUI
import VaultTrackerCore

/// App shell: custom top bar, three tabs with their own navigation stacks and a custom tab bar.
struct RootView: View {
    @State private var repository: VaultRepository
    @State private var listModel: VaultListViewModel
    @State private var mapModel: MapViewModel
    @State private var shell: AppShellViewModel
    @State private var gps = LocationBadgeViewModel(service: LocationService())
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let repository = VaultRepository(persistence: PersistenceService(), catalogService: CatalogService())
        let listModel = VaultListViewModel(repository: repository)
        _repository = State(initialValue: repository)
        _listModel = State(initialValue: listModel)
        _mapModel = State(initialValue: MapViewModel(repository: repository))
        _shell = State(initialValue: AppShellViewModel(listModel: listModel))
    }

    var body: some View {
        TabView(selection: Binding(get: { shell.selectedTab }, set: { shell.select($0) })) {
            tab(.vaults) { VaultListView(model: listModel).navigationTitle("All Vaults") }
            tab(.map) { MapScreen(model: mapModel).navigationTitle("Map") }
            tab(.settings) { PlaceholderScreen(title: "SETTINGS", systemImage: AppTab.settings.systemImage) }
        }
        .toolbar(.hidden, for: .tabBar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            AppTabBar(selection: shell.selectedTab) { shell.select($0) }
        }
        .environment(repository)
        .preferredColorScheme(.dark)
        .task {
            repository.load()
            #if DEBUG
            DebugLaunchOptions.apply(shell: shell, map: mapModel)
            #endif
            await repository.sync()
        }
        .task { await gps.refresh() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await gps.refresh() } }
        }
    }

    /// One tab: its own navigation stack with the top bar on the root screen. Pushed screens
    /// (vault detail) show the regular navigation bar instead.
    private func tab(_ tab: AppTab, @ViewBuilder content: () -> some View) -> some View {
        NavigationStack {
            content()
                .safeAreaInset(edge: .top, spacing: 0) {
                    TopBar(shell: shell, searchText: Bindable(listModel).searchText) { GPSBadge(model: gps) }
                }
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: String.self) { id in
                    VaultDetailView(vaultId: id, repository: repository)
                        .toolbarBackground(.hidden, for: .navigationBar)
                }
        }
        .tag(tab)
    }
}
