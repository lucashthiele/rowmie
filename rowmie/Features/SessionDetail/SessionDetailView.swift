import SwiftUI

/// Screen 7 — Session Detail (pushed onto the NavigationStack).
struct SessionDetailView: View {
    var date: SessionDetailDate = .intervals
    var onStart: () -> Void = {}
    var onViewWorkout: () -> Void = {}
    var onReschedule: () -> Void = {}
    var onEdit: () -> Void = {}
    var onSkip: () -> Void = {}
    var onRemove: () -> Void = {}

    @State private var confirmRemoval = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s6) {
                header
                SessionDetailProfile(blocks: date.blocksExpanded, description: date.descriptionProfile)
                metrics
                noticeStatus
                blocks
                if let text = date.instructions {
                    Text(text)
                        .font(.callout).foregroundStyle(RW.Palette.ink2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .rwCard()
                }
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.top, RW.Space.s2)
            .padding(.bottom, RW.Space.s6)
        }
        .background(RW.Palette.bg)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarTrailing) { menuActions } }
        .safeAreaInset(edge: .bottom, spacing: 0) { footer }
        .confirmationDialog("Remover Sessão de teste?", isPresented: $confirmRemoval, titleVisibility: .visible) {
            Button("Remover", role: .destructive, action: onRemove)
            Button("Cancelar", role: .cancel) {}
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text("\(date.date) · \(date.week)")
                .font(.subheadline).foregroundStyle(RW.Palette.ink2)
            Text(date.title)
                .font(.title.bold()).foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            HStack(spacing: RW.Space.s2) {
                if date.status != .pending { badge(date.status.name, date.status.symbol, date.status.color, date.status.colorBackground, struck: date.status == .skipped) }
                if date.isTest { badge("Sessão de teste", "stopwatch", RW.Palette.lake, RW.Palette.lakeSoft) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func badge(_ text: String, _ symbol: String, _ color: Color, _ background: Color, struck: Bool = false) -> some View {
        Label(text, systemImage: symbol)
            .font(.footnote.weight(.semibold))
            .strikethrough(struck)
            .foregroundStyle(color)
            .padding(.horizontal, RW.Space.s3).padding(.vertical, RW.Space.s1)
            .background(background, in: Capsule())
    }

    // MARK: Metrics

    private var metrics: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: RW.Space.s2) { tiles }
                VStack(spacing: RW.Space.s2) { tiles }
            }
        }
    }

    @ViewBuilder private var tiles: some View {
        tile("Duração", date.duration)
        tile("Distância", date.distance)
        tile("Trabalho", date.distanceWork)
    }

    private func tile(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text(label).metricLabel()
            Text(value).metricMD().foregroundStyle(RW.Palette.ink)
                .lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard(RW.Radius.md, padding: RW.Space.s3)
        .accessibilityElement(children: .combine)
    }

    // MARK: Notices by status

    @ViewBuilder private var noticeStatus: some View {
        if date.isTest {
            notice("stopwatch", RW.Palette.lake, RW.Palette.lakeSoft,
                  "O resultado desta Sessão de teste redefine o Pace de referência" +
                  (date.paceReference.map { " (hoje \($0))." } ?? ". Ainda não há Pace de referência no Plano."))
        }
        if date.hasWorkout {
            VStack(alignment: .leading, spacing: RW.Space.s2) {
                Text("Alvos congelados do dia. Eles não mudam se o Pace de referência mudar depois.")
                    .font(.callout).foregroundStyle(RW.Palette.ink2)
                Button(action: onViewWorkout) {
                    Label("Ver Detalhe do Treino", systemImage: "chevron.right")
                        .labelStyle(.titleAndIcon).font(.body.weight(.semibold))
                }
                .frame(minHeight: RW.Size.tap, alignment: .leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rwCard()
        }
        if date.status == .skipped {
            notice("minus", RW.Palette.ink2, RW.Palette.surface2,
                  "Você pulou esta Sessão. Dá para reagendar dentro da semana.")
        }
    }

    private func notice(_ symbol: String, _ color: Color, _ background: Color, _ text: String) -> some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: symbol).foregroundStyle(color).accessibilityHidden(true)
            Text(text).font(.callout).foregroundStyle(RW.Palette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s4)
        .background(background, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    // MARK: Blocks

    private var blocks: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            HStack(alignment: .firstTextBaseline) {
                Text("Blocos").font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if let ref = date.paceReference {
                    Text("Pace de referência \(ref)")
                        .font(.footnote).foregroundStyle(date.isTest ? RW.Palette.lake : RW.Palette.ink2)
                        .multilineTextAlignment(.trailing)
                }
            }
            SessionDetailBlocksList(items: date.items)
        }
    }

    // MARK: Actions

    private var menuActions: some View {
        Menu {
            if date.status == .pending || date.status == .skipped {
                Button("Reagendar", systemImage: "calendar.badge.clock", action: onReschedule)
            }
            if date.status == .pending {
                Button("Editar", systemImage: "pencil", action: onEdit)
                Button("Pular", systemImage: "forward", action: onSkip)
            }
            if date.canRemove {
                Button("Remover", systemImage: "trash", role: .destructive) { confirmRemoval = true }
            }
        } label: {
            Image(systemName: "ellipsis").frame(minWidth: RW.Size.tap, minHeight: RW.Size.tap)
        }
        .accessibilityLabel("Ações da Sessão")
        .disabled(date.hasWorkout && !date.canRemove)
    }

    @ViewBuilder private var footer: some View {
        if date.canStart || date.status == .skipped {
            VStack(spacing: 0) {
                Button(action: date.canStart ? onStart : onReschedule) {
                    Label(date.canStart ? "Começar treino" : "Reagendar",
                          systemImage: date.canStart ? "play.fill" : "calendar.badge.clock")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.extraLarge)
                .buttonBorderShape(.capsule)
                .padding(RW.Space.s4)
            }
            .frame(maxWidth: .infinity)
            .background(RW.Palette.bg)
            .overlay(alignment: .top) { Rectangle().fill(RW.Palette.separator).frame(height: 0.5) }
        }
    }
}

// MARK: - Previews

#Preview("Pending · dark") {
    NavigationStack { SessionDetailView() }.preferredColorScheme(.dark)
}
#Preview("Pending · light") {
    NavigationStack { SessionDetailView() }.preferredColorScheme(.light)
}
#Preview("Done · dark") {
    NavigationStack { SessionDetailView(date: .done) }.preferredColorScheme(.dark)
}
#Preview("Partial · light") {
    NavigationStack { SessionDetailView(date: .partial) }.preferredColorScheme(.light)
}
#Preview("Skipped · dark") {
    NavigationStack { SessionDetailView(date: .skipped) }.preferredColorScheme(.dark)
}
#Preview("Test · dark") {
    NavigationStack { SessionDetailView(date: .test) }.preferredColorScheme(.dark)
}
#Preview("Test without reference · light") {
    NavigationStack { SessionDetailView(date: .testNoReference) }.preferredColorScheme(.light)
}
#Preview("Dynamic Type XXXL · dark") {
    NavigationStack { SessionDetailView() }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
