import SwiftUI

/// The top-level view of the app, shown by the app target.
public struct VaultTrackerRootView: View {
    public init() { FontRegistry.registerAll() }

    public var body: some View {
        RootView()
    }
}
