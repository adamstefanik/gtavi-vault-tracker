import SwiftUI
import VaultTrackerCore

/// Map tab: pan and pinch zoom, +/− buttons and the intel drawer for the selected vault.
struct MapScreen: View {
    let model: MapViewModel
    @GestureState private var pinch: CGFloat = 1
    @GestureState private var drag: CGSize = .zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        switch model.phase {
        case .loaded: map
        case .loading:
            ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity).appBackground()
        case .empty:
            ContentUnavailableView("No vaults in the catalog", systemImage: "map").appBackground()
        case .error(let message):
            ContentUnavailableView("Intel unavailable", systemImage: "exclamationmark.triangle",
                                   description: Text(message))
                .appBackground()
        }
    }

    private var map: some View {
        GeometryReader { proxy in
            let size = proxy.size
            // The whole island fits the screen at zoom 1: the image is taller than wide, so it fits the
            // height on a tall view and the width on a narrow one.
            let side = Double(min(size.height, size.width / GeoBounds.imageAspect))
            // Live camera while a gesture is in progress; committed to the model when it ends.
            let camera = model.camera
                .zoomed(by: pinch, side: side)
                .panned(dx: drag.width, dy: drag.height, side: side)

            ZStack {
                MapBackdrop(camera: camera, side: side)
                    .contentShape(.rect)
                    .onTapGesture { select(nil) }
                pins(camera: camera, side: side, size: size)
                if model.pins.isEmpty { emptyState }
            }
            .clipped()
            .gesture(panGesture(side: side))
            .simultaneousGesture(zoomGesture(side: side))
            .overlay(alignment: .bottomLeading) {
                // The drawer takes the bottom of the screen, so the buttons give way while it is open.
                if model.selectedVault == nil {
                    controls(side: side)
                        .padding(16)
                }
            }
            .overlay(alignment: .bottom) {
                if let vault = model.selectedVault {
                    IntelDrawer(vault: vault, model: model, maxHeight: size.height * 0.62) { select(nil) }
                        .padding(12)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .animation(reduceMotion ? nil : .smooth, value: model.selectedId)
            .onChange(of: model.selectedId, initial: true) { focusSelection(side: side, size: size) }
            .onChange(of: model.focusRequest) { focusSelection(side: side, size: size) }
            // The first layout pass can report a wrong size; focus again whenever the real size is known.
            .onChange(of: size) { focusSelection(side: side, size: size) }
        }
        .background(Theme.surfaceDim)
    }

    // MARK: Pins

    private func pins(camera: MapCamera, side: Double, size: CGSize) -> some View {
        let selectedId = model.selectedId
        // The selected pin is drawn last so it is never covered.
        let pins = model.pins.sorted { ($0.id == selectedId ? 1 : 0) < ($1.id == selectedId ? 1 : 0) }
        return ForEach(pins) { pin in
            let p = camera.screenPoint(for: pin.point, side: side, canvasWidth: size.width, canvasHeight: size.height)
            let position = CGPoint(x: p.x, y: p.y)
            Button { select(pin.id == selectedId ? nil : pin.id) } label: {
                MapPinView(pin: pin, isSelected: pin.id == selectedId)
            }
            .buttonStyle(.plain)
            .position(position)
            .accessibilityLabel(model.calloutText(for: pin))
            .accessibilityAddTraits(pin.id == selectedId ? .isSelected : [])

            if pin.id == selectedId {
                let text = model.calloutText(for: pin)
                // Estimated width of the monospaced text, to keep the callout on screen.
                let half = Double(text.count) * 3.4 + 12
                MapCallout(text: text)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .position(x: min(max(position.x, half + 8), size.width - half - 8), y: position.y - 34)
                    .allowsHitTesting(false)
            }
        }
    }

    /// Brings the selected pin into view. A vault opens the drawer over the lower part of the map,
    /// so its pin is kept above it.
    private func focusSelection(side: Double, size: CGSize) {
        guard side > 0, model.selectedId != nil else { return }
        let shift = model.selectedVault == nil ? 0 : size.height * 0.05
        animate { model.focusSelection(side: side, verticalShift: shift) }
    }

    private func select(_ id: String?) {
        animate { model.select(id) }
    }

    /// Smooth by default, instant when the user prefers reduced motion.
    private func animate(_ changes: () -> Void) {
        if reduceMotion { changes() } else { withAnimation(.smooth, changes) }
    }

    private var emptyState: some View {
        Text("NO TARGETS MATCH")
            .font(AppFont.mono(12, weight: .bold))
            .tracking(1.5)
            .foregroundStyle(Theme.textSecondary)
            .padding(.horizontal, 14).padding(.vertical, 8)
            .glassCard(radius: 20, padding: 0)
            .fixedSize()
    }

    // MARK: Gestures

    private func panGesture(side: Double) -> some Gesture {
        DragGesture(minimumDistance: 4)
            .updating($drag) { value, state, _ in state = value.translation }
            .onEnded { value in model.pan(dx: value.translation.width, dy: value.translation.height, side: side) }
    }

    private func zoomGesture(side: Double) -> some Gesture {
        MagnifyGesture()
            .updating($pinch) { value, state, _ in state = value.magnification }
            .onEnded { value in model.zoom(by: value.magnification, side: side) }
    }

    // MARK: Overlays

    private func controls(side: Double) -> some View {
        VStack(spacing: 8) {
            controlButton("plus", label: "Zoom in") { model.zoomIn(side: side) }
            controlButton("minus", label: "Zoom out") { model.zoomOut(side: side) }
            controlButton("arrow.up.left.and.arrow.down.right", label: "Show whole map") { model.resetView() }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private func controlButton(_ systemImage: String, label: String, isOn: Bool = false, action: @escaping () -> Void) -> some View {
        Button {
            animate { action() }
        } label: {
            Image(systemName: systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(isOn ? Theme.primaryPink : Theme.textPrimary)
                .frame(width: 44, height: 44)
                .background { RoundedRectangle(cornerRadius: Theme.Radius.small).fill(.ultraThinMaterial) }
                .background(Theme.card, in: .rect(cornerRadius: Theme.Radius.small))
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.Radius.small).strokeBorder(isOn ? Theme.primaryPink.opacity(0.6) : Theme.borderCard)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}
