import SwiftUI

/// Session Profile: width = duration, height = intensity, color = Block kind.
struct CreatePlanCatalogProfile: View {
    let blocks: [CreatePlanCatalogBlock]
    var height: CGFloat = 28

    var body: some View {
        let total = blocks.reduce(0) { $0 + $1.minutes }
        GeometryReader { geo in
            let gaps = CGFloat(max(blocks.count - 1, 0)) * 2
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(blocks.enumerated()), id: \.offset) { _, b in
                    UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 4, style: .continuous)
                        .fill(b.kind.color)
                        .frame(width: max((geo.size.width - gaps) * b.minutes / total, 2), height: height * b.kind.intensity)
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel("Session profile: \(blocks.map { "\($0.kind.name) \(RWFormat.spokenDuration($0.minutes * 60))" }.joined(separator: ", "))")
    }
}

struct CreatePlanCatalogPrimaryButton: View {
    let title: String
    var symbol: String? = nil
    var disabled = false
    var loading = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: RW.Space.s2) {
                if loading { ProgressView() } else if let symbol { Image(systemName: symbol) }
                Text(title).fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity, minHeight: RW.Size.control - 20)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.extraLarge)
        .buttonBorderShape(.capsule)
        .disabled(disabled || loading)
    }
}

struct CreatePlanCatalogSecondaryButton: View {
    let title: String
    var role: ButtonRole? = nil
    let action: () -> Void

    var body: some View {
        Button(role: role, action: action) {
            Text(title).fontWeight(.semibold).frame(maxWidth: .infinity, minHeight: RW.Size.tap)
        }
        .buttonStyle(.plain)
        .foregroundStyle(RW.Palette.ink2)
    }
}

struct CreatePlanCatalogNotice: View {
    enum Tone { case caution, info, danger }
    let tone: Tone
    let symbol: String
    let text: String

    private var color: Color { switch tone { case .caution: RW.Palette.caution; case .info: RW.Palette.info; case .danger: RW.Palette.danger } }
    private var background: Color { switch tone { case .caution: RW.Palette.cautionSoft; case .info: RW.Palette.infoSoft; case .danger: RW.Palette.dangerSoft } }

    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: symbol).foregroundStyle(color).accessibilityHidden(true)
            Text(text).font(.subheadline).foregroundStyle(RW.Palette.ink).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(RW.Space.s3)
        .background(background, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Standard header of each step.
struct CreatePlanCatalogHeader: View {
    let step: CreatePlanCatalogStep
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text("Step \((CreatePlanCatalogStep.allCases.firstIndex(of: step) ?? 0) + 1) of \(CreatePlanCatalogStep.allCases.count)")
                .metricLabel()
            Text(title).font(.title2.bold()).foregroundStyle(RW.Palette.ink)
            if let subtitle { Text(subtitle).font(.body).foregroundStyle(RW.Palette.ink2) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Step frame: scrollable content + fixed action at the bottom.
struct CreatePlanCatalogStepLayout<Content: View, Footer: View>: View {
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s6) { content }
                    .padding(.horizontal, RW.Space.s4)
                    .padding(.vertical, RW.Space.s6)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: RW.Space.s2) { footer }
                .padding(.horizontal, RW.Space.s4)
                .padding(.vertical, RW.Space.s4)
        }
        .background(RW.Palette.bg.ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
    }
}
