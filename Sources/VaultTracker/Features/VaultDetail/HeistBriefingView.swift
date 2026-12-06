import SwiftUI
import VaultTrackerCore

/// "Heist execution" article: one card with a title, intro, subheadings and plain paragraphs.
struct HeistBriefingView: View {
    let model: VaultDetailViewModel
    let vault: Vault

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("HEIST EXECUTION").font(AppFont.text(.caption, weight: .bold)).tracking(1.5).foregroundStyle(InterimStyle.secondary)
            Text(model.briefingTitle).font(AppFont.display(.title3)).tracking(1)
            Text(model.briefingIntro).font(AppFont.text(.subheadline)).foregroundStyle(InterimStyle.secondary)
            ForEach(model.playbookSections) { sectionView($0) }
            footer
        }
        .interimCard(border: .clear)
    }

    private func sectionView(_ section: PlaybookSection) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(section.title).font(AppFont.display(.headline)).tracking(1).padding(.top, 6)
                .accessibilityAddTraits(.isHeader)
            paragraphs(section.body)
            if section.showsPlan { plan }
            paragraphs(section.closing)
            if section.showsRoute { route }
        }
    }

    private func paragraphs(_ texts: [String]) -> some View {
        ForEach(texts, id: \.self) { Text($0).font(AppFont.text(.subheadline)).foregroundStyle(InterimStyle.secondary) }
    }

    private var plan: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PLAN FOR \(vault.name.uppercased())").font(AppFont.text(.caption, weight: .bold)).tracking(1.5).foregroundStyle(InterimStyle.secondary)
            if model.heistSteps.isEmpty {
                Text("NO PLAN SCOPED // INTEL PENDING").font(AppFont.mono(15, relativeTo: .subheadline)).foregroundStyle(InterimStyle.amber)
            }
            ForEach(model.heistSteps) { step in
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(step.step). \(step.title)").font(AppFont.text(.subheadline, weight: .bold))
                    ViewThatFits(in: .horizontal) {
                        HStack { stepBadges(step) }
                        VStack(alignment: .leading) { stepBadges(step) }
                    }
                    Text(step.description).font(AppFont.text(.subheadline)).foregroundStyle(InterimStyle.secondary)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    @ViewBuilder private func stepBadges(_ step: HeistStep) -> some View {
        if let window = step.window { InterimBadge(text: window, color: InterimStyle.amber) }
        if let estimate = step.timeEst { InterimBadge(text: estimate, color: InterimStyle.amber) }
        if let tag = step.tag { InterimBadge(text: tag, color: Theme.color(named: step.tagColor)) }
    }

    private var route: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("YOUR ROUTE").font(AppFont.text(.caption, weight: .bold)).tracking(1.5).foregroundStyle(InterimStyle.secondary)
            Text(vault.getawayStrategy).font(AppFont.text(.subheadline))
        }
        .accessibilityElement(children: .combine)
    }

    private var footer: some View {
        Link("Source: \(HeistPlaybook.sourceName)", destination: HeistPlaybook.sourceURL)
            .font(AppFont.mono(12, relativeTo: .caption))
            .padding(.top, 6)
    }
}
