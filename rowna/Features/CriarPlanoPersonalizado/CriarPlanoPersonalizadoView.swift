import SwiftUI

/// Tela 10. Criar Plano — Personalizado. Monta um Plano do zero, semana a semana.
struct CriarPlanoPersonalizadoView: View {
    @State private var vm: CriarPlanoPersonalizadoViewModel
    @FocusState private var campoFocado: Bool
    var onClose: () -> Void = {}
    var onFinish: () -> Void = {}
    /// Abre o Editor de Sessão (tela 11).
    var onEditarSessao: (CriarPlanoPersonalizadoSessao) -> Void = { _ in }

    init(temPlanoAtivo: Bool = false, paceReferenciaSegundos: Int? = nil, simularErro: Bool = false,
         onClose: @escaping () -> Void = {}, onFinish: @escaping () -> Void = {},
         onEditarSessao: @escaping (CriarPlanoPersonalizadoSessao) -> Void = { _ in }) {
        _vm = State(initialValue: CriarPlanoPersonalizadoViewModel(
            temPlanoAtivo: temPlanoAtivo, paceReferenciaSegundos: paceReferenciaSegundos, simularErro: simularErro))
        self.onClose = onClose
        self.onFinish = onFinish
        self.onEditarSessao = onEditarSessao
    }

    fileprivate init(vm: CriarPlanoPersonalizadoViewModel) { _vm = State(initialValue: vm) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: RW.Space.s6) {
                        identificacao
                        duracao
                        semanasSecao
                        testeSecao
                    }
                    .padding(.horizontal, RW.Space.s4)
                    .padding(.vertical, RW.Space.s6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
                rodape
            }
            .background(RW.Palette.bg.ignoresSafeArea())
            .navigationTitle("Plano personalizado")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Fechar", action: onClose) }
            }
            .confirmationDialog("Encerrar o Plano ativo?", isPresented: $vm.mostrarConfirmacaoEncerrar, titleVisibility: .visible) {
                Button("Encerrar e criar Plano", role: .destructive) { salvar() }
                Button("Cancelar", role: .cancel) {}
            } message: {
                Text("Só existe um Plano ativo por vez. O Plano atual vai para os Planos encerrados.")
            }
        }
        .tint(RW.Palette.accent)
    }

    // MARK: Seções

    private var identificacao: some View {
        CriarPlanoPersonalizadoSecao(titulo: "Nome e objetivo") {
            VStack(spacing: 0) {
                TextField("Nome do Plano", text: $vm.nome)
                    .focused($campoFocado)
                    .textInputAutocapitalization(.sentences)
                    .font(.body)
                    .frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                TextField("Objetivo (opcional)", text: $vm.objetivo, axis: .vertical)
                    .focused($campoFocado)
                    .font(.body)
                    .lineLimit(1...3)
                    .frame(minHeight: RW.Size.tap)
            }
            .rwCard()
            if vm.tentouSalvar && !vm.nomeValido {
                Text("Dê um nome ao Plano.").font(.footnote).foregroundStyle(RW.Palette.danger)
            }
        }
    }

    private var duracao: some View {
        CriarPlanoPersonalizadoSecao(titulo: "Duração") {
            VStack(spacing: 0) {
                Stepper(value: Binding(get: { vm.semanas.count }, set: { vm.definirSemanas($0) }),
                        in: 1...CriarPlanoPersonalizadoViewModel.limiteSemanas) {
                    Text("\(vm.semanas.count) \(vm.semanas.count == 1 ? "semana" : "semanas")")
                        .font(.body)
                }
                .frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                DatePicker("Início", selection: $vm.inicio, displayedComponents: .date)
                    .frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                HStack {
                    Text("Termina em").foregroundStyle(RW.Palette.ink2)
                    Spacer()
                    Text(vm.fim.formatted(.dateTime.day().month(.abbreviated).year()))
                        .foregroundStyle(RW.Palette.ink)
                }
                .font(.body)
                .frame(minHeight: RW.Size.tap)
                .accessibilityElement(children: .combine)
            }
            .rwCard()
        }
    }

    private var semanasSecao: some View {
        CriarPlanoPersonalizadoSecao(titulo: "Semanas") {
            if !vm.temSessao {
                CriarPlanoPersonalizadoAviso(tom: .info, symbol: "calendar.badge.plus",
                    texto: "Comece adicionando uma Sessão em um dia da semana. Depois você monta os Blocos no Editor de Sessão.")
            }
            ForEach(Array(vm.semanas.enumerated()), id: \.element.id) { i, semana in
                CriarPlanoPersonalizadoSemanaCard(
                    numero: i + 1, semana: semana, diasLivres: vm.diasLivres(semana),
                    podeDuplicar: vm.semanas.count < CriarPlanoPersonalizadoViewModel.limiteSemanas,
                    podeRemover: vm.semanas.count > 1,
                    onAdicionar: { vm.adicionarSessao(semana: semana.id, dia: $0) },
                    onEditar: onEditarSessao,
                    onCopiar: { vm.copiarSessao($0, semana: semana.id, paraDia: $1) },
                    onExcluir: { vm.excluirSessao($0, semana: semana.id) },
                    onDuplicar: { vm.duplicarSemana(semana.id) },
                    onLimpar: { vm.limparSemana(semana.id) },
                    onRemover: { vm.removerSemana(semana.id) })
            }
            if vm.tentouSalvar && !vm.temSessao {
                Text("Adicione ao menos uma Sessão.").font(.footnote).foregroundStyle(RW.Palette.danger)
            }
        }
    }

    private var testeSecao: some View {
        CriarPlanoPersonalizadoSecao(titulo: "Pace de referência") {
            if vm.testeObrigatorio {
                CriarPlanoPersonalizadoAviso(tom: .info, symbol: "stopwatch",
                    texto: "Você ainda não tem Pace de referência. O Plano começa com uma Sessão de teste de 2000 m, obrigatória.")
            } else {
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    Toggle(isOn: $vm.incluirTeste) {
                        VStack(alignment: .leading, spacing: RW.Space.s1) {
                            Text("Começar com Sessão de teste").font(.body)
                            Text("Pace de referência atual: \(vm.paceTexto ?? "")")
                                .font(.subheadline).foregroundStyle(RW.Palette.ink2)
                        }
                    }
                    .frame(minHeight: RW.Size.tap)
                }
                .rwCard()
            }
        }
    }

    private var rodape: some View {
        VStack(spacing: RW.Space.s3) {
            if case .erro(let msg) = vm.estado {
                CriarPlanoPersonalizadoAviso(tom: .danger, symbol: "exclamationmark.triangle", texto: msg)
            }
            if vm.temPlanoAtivo {
                Text("Salvar um Plano encerra o ativo atual.")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
            Button {
                campoFocado = false
                if vm.temPlanoAtivo && vm.podeSalvar { vm.mostrarConfirmacaoEncerrar = true } else { salvar() }
            } label: {
                HStack(spacing: RW.Space.s2) {
                    if vm.estado == .salvando { ProgressView() }
                    Text(vm.estado == .salvando ? "Salvando…" : (vm.estado == .editando ? "Salvar Plano" : "Tentar de novo"))
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity, minHeight: RW.Size.control - 20)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.extraLarge)
            .buttonBorderShape(.capsule)
            .disabled(vm.estado == .salvando)
        }
        .padding(.horizontal, RW.Space.s4)
        .padding(.vertical, RW.Space.s4)
        .background(RW.Palette.bg)
    }

    private func salvar() {
        Task { await vm.salvar(onFinish: onFinish) }
    }
}

#Preview("Escuro — vazio") {
    CriarPlanoPersonalizadoView().preferredColorScheme(.dark)
}

#Preview("Claro — preenchido, Plano ativo") {
    CriarPlanoPersonalizadoView(vm: .mock()).preferredColorScheme(.light)
}

#Preview("Escuro — erro ao salvar, Dynamic Type grande") {
    CriarPlanoPersonalizadoView(vm: {
        let v = CriarPlanoPersonalizadoViewModel.mock()
        v.estado = .erro("Não foi possível salvar o Plano. Seus dados continuam aqui — tente de novo.")
        return v
    }())
    .preferredColorScheme(.dark)
    .dynamicTypeSize(.accessibility2)
}
