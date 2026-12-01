import SwiftUI
import VaultTrackerCore

/// Minimal shell. The tab bar and top bar replace it in issue #5.
struct RootView: View {
    @State private var repository: VaultRepository
    @State private var listModel: VaultListViewModel

    init() {
        let repository = VaultRepository(persistence: PersistenceService())
        _repository = State(initialValue: repository)
        _listModel = State(initialValue: VaultListViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            VaultListView(model: listModel)
                .navigationTitle("Vaults")
                .navigationBarTitleDisplayMode(.inline)
                .navigationDestination(for: String.self) { id in
                    Text(repository.vault(id: id)?.name ?? "Unknown vault")
                }
        }
        .environment(repository)
        .preferredColorScheme(.dark)
        .task { repository.load() }
    }
}
