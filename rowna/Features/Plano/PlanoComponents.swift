import SwiftUI

// MARK: - Perfil da Sessão (pequeno)

struct PlanoSessionProfile: View {
    let blocks: [PlanoBlock]
    var height: CGFloat = 28

    var body: some View {
        GeometryReader { geo in
            let total = max(blocks.reduce(0) { $0 + $1.weight }, 0.001)
            let gaps = CGFloat(max(blocks.count - 1, 0)) * 2
            let unit = (geo.size.width - gaps) / total
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(blocks) { b in
                    UnevenRoundedRectangle(topLeadingRadius: 3, bottomLeadingRadius: 1,
                                           bottomTrailingRadius: 1, topTrailingRadius: 3, style: .continuous)
                        .fill(b.kind.color)
                        .frame(width: max(2, unit * b.weight), height: height * b.kind.intensity)
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

// MARK: - Selo de status

struct PlanoStatusBadge: View {
    let status: PlanoStatus
    var body: some View {
        Label(status.text, systemImage: status.symbol)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(status.fg)
            .padding(.horizontal, 10).frame(minHeight: 24)
            .background(status.bg, in: Capsule())
    }
}

// MARK: - Faixa de semanas por fase

struct PlanoWeekStrip: View {
    let weeks: [PlanoWeekChip]

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(weeks) { w in
                    VStack(spacing: 6) {
                        Color.clear.frame(height: 44)
                            .overlay(alignment: .bottom) {
                                UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 2,
                                                       bottomTrailingRadius: 2, topTrailingRadius: 4, style: .continuous)
                                    .fill(w.phase.color)
                                    .opacity(w.isPast ? 0.35 : 1)
                                    .frame(height: 44 * w.phase.intensity)
                                    .overlay {
                                        if w.isCurrent {
                                            UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 2,
                                                                   bottomTrailingRadius: 2, topTrailingRadius: 4, style: .continuous)
                                                .inset(by: -3).stroke(RW.Palette.ink, lineWidth: 2)
                                        }
                                    }
                            }
                        Text("\(w.id)").font(.caption.weight(w.isCurrent ? .bold : .regular))
                            .foregroundStyle(w.isCurrent ? RW.Palette.ink : RW.Palette.ink2)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Semana \(w.id), \(w.phase.name)\(w.isCurrent ? ", atual" : w.isPast ? ", concluída" : "")")
                }
            }
            legend
        }
    }

    private var legend: some View {
        let used = PlanoPhase.allCases.filter { p in weeks.contains { $0.phase == p } }
        return FlowLegend(phases: used)
    }
}

private struct FlowLegend: View {
    let phases: [PlanoPhase]
    var body: some View {
        // Quebra de linha natural em Dynamic Type grande.
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), alignment: .leading)], alignment: .leading, spacing: 6) {
            ForEach(phases, id: \.name) { p in
                HStack(spacing: 6) {
                    Circle().fill(p.color).frame(width: 8, height: 8)
                    Text(p.name).font(.caption).foregroundStyle(RW.Palette.ink2)
                }
            }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Cartão do Pace de referência

struct PlanoReferenceCard: View {
    let reference: PlanoReferencePace
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: RW.Space.s3) {
                VStack(alignment: .leading, spacing: RW.Space.s1) {
                    Text("Pace de referência").metricLabel()
                        .foregroundStyle(RW.Palette.lake.opacity(0.9))
                    Text(reference.pace).metricLG().foregroundStyle(RW.Palette.lake)
                        .minimumScaleFactor(0.7)
                    Text(reference.detail).font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
                    .foregroundStyle(RW.Palette.lake).accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(RW.Space.s4)
            .background(RW.Palette.lakeSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Pace de referência, \(reference.pace), \(reference.detail)")
        .accessibilityHint("Abre o Pace de referência")
    }
}

// MARK: - Linha de Sessão

struct PlanoSessionCardRow: View {
    let row: PlanoSessionRow
    let action: () -> Void

    var body: some View {
        if row.isRest { restRow } else { sessionRow }
    }

    private var dayColumn: some View {
        VStack(spacing: 0) {
            Text("\(row.dayNumber)").font(.system(.title3, design: .rounded).weight(.bold)).monospacedDigit()
            Text(row.weekday).font(.caption).textCase(.uppercase)
        }
        .frame(minWidth: 36)
    }

    private var restRow: some View {
        HStack(spacing: RW.Space.s3) {
            dayColumn.foregroundStyle(RW.Palette.ink3)
            Text("Descanso").font(.subheadline).foregroundStyle(RW.Palette.ink3)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, RW.Space.s4).padding(.vertical, RW.Space.s2)
        .frame(minHeight: RW.Size.tap)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Dia \(row.dayNumber), \(row.weekday), descanso")
    }

    private var sessionRow: some View {
        Button(action: action) {
            HStack(spacing: RW.Space.s3) {
                dayColumn.foregroundStyle(row.status == .today ? RW.Palette.accent : RW.Palette.ink)
                VStack(alignment: .leading, spacing: RW.Space.s1) {
                    Text(row.title).font(.callout.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                    Text(row.summary).font(.subheadline).foregroundStyle(RW.Palette.ink2).monospacedDigit()
                    PlanoSessionProfile(blocks: row.blocks).frame(maxWidth: 120)
                }
                Spacer(minLength: RW.Space.s2)
                PlanoStatusBadge(status: row.status)
            }
            .padding(RW.Space.s4)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Dia \(row.dayNumber), \(row.weekday), \(row.title), \(row.summary), \(row.status.text)")
        .accessibilityHint("Abre o Detalhe da Sessão")
        .accessibilityAddTraits(.isButton)
    }
}
