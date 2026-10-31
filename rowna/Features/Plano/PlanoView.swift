import SwiftUI

struct PlanoView: View {
    var state: PlanoState = PlanoMock.active
    var onEditPlan: () -> Void = {}
    var onChangeDays: () -> Void = {}
    var onEndPlan: () -> Void = {}
    var onClosedPlans: () -> Void = {}
    var onOpenReference: () -> Void = {}
    var onOpenSession: (UUID) -> Void = { _ in }
    var onCreatePlan: () -> Void = {}

    @State private var confirmEnd = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s5) {
                switch state {
                case .active(let plan): activeContent(plan)
                case .empty: emptyContent
                }
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.top, RW.Space.s2)
            .padding(.bottom, RW.Space.s6)
        }
        .background(RW.Palette.bg)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if case .active = state { editMenu }
            }
        }
        .confirmationDialog("Encerrar o Plano?", isPresented: $confirmEnd, titleVisibility: .visible) {
            Button("Encerrar Plano", role: .destructive, action: onEndPlan)
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("O Plano vai para os planos encerrados e você ficará sem Plano ativo.")
        }
    }

    private var editMenu: some View {
        Menu {
            Button("Editar Plano", systemImage: "pencil", action: onEditPlan)
            Button("Alterar dias da semana", systemImage: "calendar", action: onChangeDays)
            Button("Planos encerrados", systemImage: "archivebox", action: onClosedPlans)
            Divider()
            Button("Encerrar Plano", systemImage: "xmark.circle", role: .destructive) { confirmEnd = true }
        } label: {
            Text("Editar")
        }
        .accessibilityLabel("Editar")
        .accessibilityHint("Abre o menu do Plano")
    }

    // MARK: Plano ativo

    @ViewBuilder private func activeContent(_ plan: PlanoActive) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s1) {
            Text("Plano").font(.largeTitle.bold()).foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Text(plan.subtitle).font(.subheadline).foregroundStyle(RW.Palette.ink2)
        }

        VStack(alignment: .leading, spacing: RW.Space.s4) {
            ViewThatFits(in: .horizontal) {
                HStack { progressTitle(plan); Spacer(); progressTrailing(plan) }
                VStack(alignment: .leading, spacing: RW.Space.s1) { progressTitle(plan); progressTrailing(plan) }
            }
            if !plan.weeks.isEmpty { PlanoWeekStrip(weeks: plan.weeks) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .contain)

        PlanoReferenceCard(reference: plan.reference, action: onOpenReference)

        ForEach(plan.groups) { group in
            VStack(alignment: .leading, spacing: RW.Space.s2) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Semana \(group.number) · \(group.phase.name)")
                        .font(.headline).foregroundStyle(RW.Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: RW.Space.s2)
                    Text(group.countText).font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
                VStack(spacing: 0) {
                    ForEach(Array(group.rows.enumerated()), id: \.element.id) { i, row in
                        if i > 0 { Divider().overlay(RW.Palette.separator).padding(.leading, RW.Space.s4) }
                        PlanoSessionCardRow(row: row) { onOpenSession(row.id) }
                    }
                }
                .background(RW.Palette.surface, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
            }
        }
    }

    private func progressTitle(_ plan: PlanoActive) -> some View {
        Text(plan.progressTitle).font(.headline).foregroundStyle(RW.Palette.ink)
    }
    @ViewBuilder private func progressTrailing(_ plan: PlanoActive) -> some View {
        if let t = plan.progressTrailing {
            Text(t).font(.footnote).foregroundStyle(RW.Palette.ink2)
        } else {
            Text("Sem data de prova").font(.footnote).foregroundStyle(RW.Palette.ink2)
        }
    }

    // MARK: Sem Plano ativo

    private var emptyContent: some View {
        VStack(alignment: .leading, spacing: RW.Space.s5) {
            Text("Plano").font(.largeTitle.bold()).foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: RW.Space.s3) {
                Image(systemName: "calendar.badge.plus").font(.largeTitle)
                    .foregroundStyle(RW.Palette.ink3).accessibilityHidden(true)
                Text("Nenhum Plano ativo").font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                Text("Crie um Plano para ver suas Sessões semana a semana.")
                    .font(.subheadline).foregroundStyle(RW.Palette.ink2).multilineTextAlignment(.center)
                Button(action: onCreatePlan) { Text("Criar Plano").frame(maxWidth: .infinity) }
                    .buttonStyle(.borderedProminent).controlSize(.extraLarge).buttonBorderShape(.capsule)
                    .padding(.top, RW.Space.s2)
                Button("Planos encerrados", action: onClosedPlans)
                    .buttonStyle(.plain).font(.callout.weight(.semibold)).foregroundStyle(RW.Palette.accent)
                    .frame(minHeight: RW.Size.tap)
            }
            .frame(maxWidth: .infinity)
            .rwCard(padding: RW.Space.s6)
        }
    }
}

#Preview("Escuro") {
    NavigationStack { PlanoView() }.preferredColorScheme(.dark)
}
#Preview("Claro") {
    NavigationStack { PlanoView() }.preferredColorScheme(.light)
}
#Preview("Contínuo") {
    NavigationStack { PlanoView(state: PlanoMock.continuous) }.preferredColorScheme(.dark)
}
#Preview("Vazio") {
    NavigationStack { PlanoView(state: .empty) }.preferredColorScheme(.dark)
}
