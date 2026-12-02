import SwiftUI

/// Gallery of every token and component, used for visual checks against the design.
struct DesignSystemPreview: View {
    @State private var selectedFilter = "ALL"

    private let swatches: [(String, Color)] = [
        ("primaryPink", Theme.primaryPink), ("primaryHover", Theme.primaryHover), ("cyan", Theme.cyan),
        ("amber", Theme.amber), ("orange", Theme.orange), ("teal", Theme.teal),
        ("success", Theme.success), ("danger", Theme.danger), ("textGold", Theme.textGold),
        ("textSecondary", Theme.textSecondary), ("textMuted", Theme.textMuted), ("surface", Theme.surface),
        ("surfaceDim", Theme.surfaceDim), ("mapLand", Theme.mapLand), ("mapHighway", Theme.mapHighway),
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Vault Tracker VI").headingStyle(size: 28, tracking: 3, relativeTo: .largeTitle)
                Text("GTA VI // LEONIDA STATE")
                    .font(AppFont.mono(12, relativeTo: .caption))
                    .foregroundStyle(Theme.textSecondary)

                GlassCard {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Colors").headingStyle(size: 14, relativeTo: .subheadline)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 90), spacing: 8)], spacing: 8) {
                            ForEach(swatches, id: \.0) { name, color in
                                VStack(spacing: 4) {
                                    RoundedRectangle(cornerRadius: 6).fill(color).frame(height: 28)
                                        .overlay { RoundedRectangle(cornerRadius: 6).strokeBorder(Theme.borderCard) }
                                    Text(name).font(AppFont.mono(9, relativeTo: .caption2)).foregroundStyle(Theme.textSecondary)
                                }
                            }
                        }
                    }
                }

                GlassCard(active: true) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Pacific Reserve").headingStyle(size: 18)
                        Text("Vice City, Leonida").font(AppFont.display(15)).foregroundStyle(Theme.textSecondary)
                        Text("$250,000 – $450,000").font(AppFont.mono(18, weight: .bold)).foregroundStyle(Theme.textGold)
                        HStack(spacing: 6) {
                            Badge(text: "HIGH SEC", color: Theme.securityHigh)
                            Badge(text: "MED SEC", color: Theme.securityMed)
                            Badge(text: "LOW SEC", color: Theme.securityLow)
                        }
                        HStack(spacing: 6) {
                            Badge(text: "READY FOR BREACH", color: Theme.statusReady)
                            Badge(text: "ROBBED", color: Theme.statusRobbed)
                        }
                    }
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach([("ALL", 8), ("AVAILABLE", 5), ("ROBBED", 3), ("HIGH SEC", 2)], id: \.0) { title, count in
                            Pill(title: title, count: count, isSelected: selectedFilter == title) { selectedFilter = title }
                        }
                    }
                }

                GlassCard {
                    HStack(spacing: 20) {
                        ProgressRing(progress: 3.0 / 8.0) {
                            Text("3/8").font(AppFont.mono(16, weight: .bold))
                        }
                        .frame(width: 84, height: 84)
                        VStack(alignment: .leading, spacing: 12) {
                            ProgressBar(progress: 3.0 / 5.0, color: Theme.primaryPink)
                            ProgressBar(progress: 3.0 / 8.0, color: Theme.cyan)
                            ProgressBar(progress: 1, color: Theme.success)
                        }
                    }
                }

                PrimaryButton(title: "Mark as robbed", systemImage: "checkmark.shield") {}
                PrimaryButton(title: "Plan route & breach →", style: .secondary) {}
                PrimaryButton(title: "Unmark", style: .destructive) {}
            }
            .padding(16)
        }
        .background(Theme.surface)
        .preferredColorScheme(.dark)
    }
}

#Preview {
    DesignSystemPreview()
}
