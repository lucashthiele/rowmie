import SwiftUI

/// Screen 10. Create Plan — Custom. Builds a Plan from scratch, week by week.
struct CreatePlanCustomView: View {
    @State private var vm: CreatePlanCustomViewModel
    @FocusState private var fieldFocused: Bool
    var onClose: () -> Void = {}
    var onFinish: () -> Void = {}
    /// Opens the Session Editor (screen 11).
    var onEditSession: (CreatePlanCustomSession) -> Void = { _ in }

    init(hasPlanActive: Bool = false, paceReferenceSeconds: Int? = nil, simulateError: Bool = false,
         onCreate: @escaping (CreatePlanCustomViewModel) -> Void = { _ in },
         onClose: @escaping () -> Void = {}, onFinish: @escaping () -> Void = {},
         onEditSession: @escaping (CreatePlanCustomSession) -> Void = { _ in }) {
        let model = CreatePlanCustomViewModel(
            hasPlanActive: hasPlanActive, paceReferenceSeconds: paceReferenceSeconds, simulateError: simulateError)
        model.onCreate = onCreate
        _vm = State(initialValue: model)
        self.onClose = onClose
        self.onFinish = onFinish
        self.onEditSession = onEditSession
    }

    fileprivate init(vm: CreatePlanCustomViewModel) { _vm = State(initialValue: vm) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: RW.Space.s6) {
                        identification
                        duration
                        weeksSection
                        testSection
                    }
                    .padding(.horizontal, RW.Space.s4)
                    .padding(.vertical, RW.Space.s6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
                footer
            }
            .background(RW.Palette.bg.ignoresSafeArea())
            .navigationTitle("Plano personalizado")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Fechar", action: onClose) }
            }
            .confirmationDialog("Encerrar o Plano ativo?", isPresented: $vm.showConfirmationEnd, titleVisibility: .visible) {
                Button("Encerrar e criar Plano", role: .destructive) { save() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Só existe um Plano ativo por vez. O Plano atual vai para os Planos encerrados.")
            }
        }
        .tint(RW.Palette.accent)
    }

    // MARK: Sections

    private var identification: some View {
        CreatePlanCustomSection(title: "Nome e objetivo") {
            VStack(spacing: 0) {
                TextField("Nome do Plano", text: $vm.name)
                    .focused($fieldFocused)
                    .textInputAutocapitalization(.sentences)
                    .font(.body)
                    .frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                TextField("Objetivo (opcional)", text: $vm.goal, axis: .vertical)
                    .focused($fieldFocused)
                    .font(.body)
                    .lineLimit(1...3)
                    .frame(minHeight: RW.Size.tap)
            }
            .rwCard()
            if vm.triedSave && !vm.nameValid {
                Text("Dê um nome ao Plano.").font(.footnote).foregroundStyle(RW.Palette.danger)
            }
        }
    }

    private var duration: some View {
        CreatePlanCustomSection(title: "Duração") {
            VStack(spacing: 0) {
                Stepper(value: Binding(get: { vm.weeks.count }, set: { vm.definirWeeks($0) }),
                        in: 1...CreatePlanCustomViewModel.limitWeeks) {
                    Text("\(vm.weeks.count) \(vm.weeks.count == 1 ? "semana" : "semanas")")
                        .font(.body)
                }
                .frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                DatePicker("Início", selection: $vm.start, displayedComponents: .date)
                    .frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                HStack {
                    Text("Termina em").foregroundStyle(RW.Palette.ink2)
                    Spacer()
                    Text(vm.end.formatted(.dateTime.day().month(.abbreviated).year()))
                        .foregroundStyle(RW.Palette.ink)
                }
                .font(.body)
                .frame(minHeight: RW.Size.tap)
                .accessibilityElement(children: .combine)
            }
            .rwCard()
        }
    }

    private var weeksSection: some View {
        CreatePlanCustomSection(title: "Semanas") {
            if !vm.hasSession {
                CreatePlanCustomNotice(tone: .info, symbol: "calendar.badge.plus",
                    text: "Comece adicionando uma Sessão em um dia da semana. Depois você monta os Blocos no Editor de Sessão.")
            }
            ForEach(Array(vm.weeks.enumerated()), id: \.element.id) { i, week in
                CreatePlanCustomWeekCard(
                    number: i + 1, week: week, daysFree: vm.daysFree(week),
                    canDuplicate: vm.weeks.count < CreatePlanCustomViewModel.limitWeeks,
                    canRemove: vm.weeks.count > 1,
                    onAdd: { vm.addSession(week: week.id, day: $0) },
                    onEdit: onEditSession,
                    onCopy: { vm.copySession($0, week: week.id, forDay: $1) },
                    onDelete: { vm.deleteSession($0, week: week.id) },
                    onDuplicate: { vm.duplicateWeek(week.id) },
                    onClear: { vm.clearWeek(week.id) },
                    onRemove: { vm.removeWeek(week.id) })
            }
            if vm.triedSave && !vm.hasSession {
                Text("Adicione ao menos uma Sessão.").font(.footnote).foregroundStyle(RW.Palette.danger)
            }
        }
    }

    private var testSection: some View {
        CreatePlanCustomSection(title: "Pace de referência") {
            if vm.testRequired {
                CreatePlanCustomNotice(tone: .info, symbol: "stopwatch",
                    text: "Você ainda não tem Pace de referência. O Plano começa com uma Sessão de teste de 2000 m, obrigatória.")
            } else {
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    Toggle(isOn: $vm.includeTest) {
                        VStack(alignment: .leading, spacing: RW.Space.s1) {
                            Text("Começar com Sessão de teste").font(.body)
                            Text("Pace de referência atual: \(vm.paceText ?? "")")
                                .font(.subheadline).foregroundStyle(RW.Palette.ink2)
                        }
                    }
                    .frame(minHeight: RW.Size.tap)
                }
                .rwCard()
            }
        }
    }

    private var footer: some View {
        VStack(spacing: RW.Space.s3) {
            if case .error(let msg) = vm.state {
                CreatePlanCustomNotice(tone: .danger, symbol: "exclamationmark.triangle", text: msg)
            }
            if vm.hasPlanActive {
                Text("Salvar um Plano encerra o ativo atual.")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
            Button {
                fieldFocused = false
                if vm.hasPlanActive && vm.canSave { vm.showConfirmationEnd = true } else { save() }
            } label: {
                HStack(spacing: RW.Space.s2) {
                    if vm.state == .saving { ProgressView() }
                    Text(vm.state == .saving ? "Salvando…" : (vm.state == .editing ? "Salvar Plano" : "Tentar de novo"))
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity, minHeight: RW.Size.control - 20)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.extraLarge)
            .buttonBorderShape(.capsule)
            .disabled(vm.state == .saving)
        }
        .padding(.horizontal, RW.Space.s4)
        .padding(.vertical, RW.Space.s4)
        .background(RW.Palette.bg)
    }

    private func save() {
        Task { await vm.save(onFinish: onFinish) }
    }
}

#Preview("Dark — empty") {
    CreatePlanCustomView().preferredColorScheme(.dark)
}

#Preview("Light — filled, active Plan") {
    CreatePlanCustomView(vm: .mock()).preferredColorScheme(.light)
}

#Preview("Dark — save error, large Dynamic Type") {
    CreatePlanCustomView(vm: {
        let v = CreatePlanCustomViewModel.mock()
        v.state = .error("Não foi possível salvar o Plano. Seus dados continuam aqui — tente de novo.")
        return v
    }())
    .preferredColorScheme(.dark)
    .dynamicTypeSize(.accessibility2)
}
