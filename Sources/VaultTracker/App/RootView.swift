import SwiftUI
import VaultTrackerCore

/// App shell: custom top bar, three tabs with their own navigation stacks and a custom tab bar.
struct RootView: View {
    @State private var repository: VaultRepository
    @State private var listModel: VaultListViewModel
    @State private var mapModel: MapViewModel
    @State private var shell: AppShellViewModel
    @State private var gps: LocationBadgeViewModel
    @State private var reminders: ReminderCenter
    @State private var settingsModel: SettingsViewModel
    @State private var paths: [AppTab: [String]] = [:]
    @Environment(\.scenePhase) private var scenePhase

    init() {
        let persistence = PersistenceService()
        let repository = VaultRepository(persistence: persistence, catalogService: CatalogService())
        let listModel = VaultListViewModel(repository: repository)
        let location = LocationService()
        let reminders = ReminderCenter(notifications: NotificationService(), repository: repository, persistence: persistence)
        _repository = State(initialValue: repository)
        _listModel = State(initialValue: listModel)
        _mapModel = State(initialValue: MapViewModel(repository: repository))
        _shell = State(initialValue: AppShellViewModel(listModel: listModel, repository: repository))
        _gps = State(initialValue: LocationBadgeViewModel(service: location))
        _reminders = State(initialValue: reminders)
        _settingsModel = State(initialValue: SettingsViewModel(repository: repository, reminders: reminders, location: location))
    }

    var body: some View {
        TabView(selection: Binding(get: { shell.selectedTab }, set: { shell.select($0) })) {
            tab(.vaults) { VaultListView(model: listModel).navigationTitle("All Vaults") }
            tab(.map) { MapScreen(model: mapModel).navigationTitle("Map") }
            tab(.settings) { SettingsView(model: settingsModel).navigationTitle("Settings") }
        }
        .toolbar(.hidden, for: .tabBar)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 0) {
                if let message = shell.saveErrorMessage {
                    SaveErrorBanner(message: message) { shell.dismissSaveError() }
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                AppTabBar(selection: shell.selectedTab) { shell.select($0) }
            }
            .animation(.smooth, value: shell.saveErrorMessage)
        }
        .environment(repository)
        .preferredColorScheme(.dark)
        .task {
            repository.load()
            #if DEBUG
            DebugLaunchOptions.apply(shell: shell, map: mapModel)
            if let id = DebugLaunchOptions.vaultToOpen {
                shell.select(.vaults)
                paths[.vaults] = [id]
            }
            #endif
            await settingsModel.refresh()
            await reminders.syncSchedule()
            await repository.sync()
            // The sync may have changed a heist window.
            await reminders.syncSchedule()
        }
        .task { await gps.refresh() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task {
                await gps.refresh()
                // Permissions may have changed in the system settings.
                await settingsModel.refresh()
                await reminders.syncSchedule()
            }
        }
    }

    /// One tab: its own navigation stack with the top bar on the root screen. Pushed screens
    /// (vault detail) show the regular navigation bar instead.
    private func tab(_ tab: AppTab, @ViewBuilder content: () -> some View) -> some View {
        NavigationStack(path: Binding(get: { paths[tab] ?? [] }, set: { paths[tab] = $0 })) {
            content()
                .safeAreaInset(edge: .top, spacing: 0) {
                    TopBar(shell: shell, searchText: Bindable(listModel).searchText) { GPSBadge(model: gps) }
                }
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: String.self) { id in
                    VaultDetailView(vaultId: id, repository: repository, reminders: reminders)
                        .toolbarBackground(.hidden, for: .navigationBar)
                }
        }
        .tag(tab)
    }
}
