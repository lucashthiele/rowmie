import SwiftUI

/// Tela 11 — Editor de Sessão e Blocos.
struct EditorSessaoView: View {
    @State private var vm: EditorSessaoViewModel
    @State private var editMode: EditMode = .inactive
    @State private var erroDismiss = false

    init(viewModel: EditorSessaoViewModel) { _vm = State(initialValue: viewModel) }

    var body: some View {
        NavigationStack {
            Group {
                if vm.fase == .carregando {
                    ProgressView("Carregando…").frame(maxWidth: .infinity, maxHeight: .infinity)
                } else { lista }
            }
            .background(RW.Palette.bg)
            .navigationTitle("Editar Sessão").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { vm.onFechar() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { Task { await vm.salvar() } }.disabled(!vm.podeSalvar)
                }
            }
            .environment(\.editMode, $editMode)
            .sheet(item: $vm.blocoEmEdicao) { b in
                EditorSessaoBlocoSheet(bloco: b, referencia: vm.rascunho.paceReferencia,
                                       alvosCongelados: vm.rascunho.realizada,
                                       onConfirmar: vm.confirmarBloco, onCancelar: { vm.blocoEmEdicao = nil })
            }
        }
        .animation(.smooth, value: vm.rascunho.itens)
    }

    private var lista: some View {
        List {
            if vm.rascunho.realizada {
                aviso("Sessão realizada", "Só o texto pode ser editado; os Alvos ficam congelados.", "lock.fill", RW.Palette.info, RW.Palette.infoSoft)
                    .listRowInsets(.init()).listRowBackground(Color.clear)
            }
            Section("Sessão") {
                TextField("Nome da Sessão", text: $vm.rascunho.nome)
                DatePicker("Data", selection: $vm.rascunho.data, displayedComponents: .date).disabled(vm.rascunho.realizada)
                DatePicker("Horário do evento", selection: $vm.rascunho.horario, displayedComponents: .hourAndMinute)
            }
            Section("Perfil da Sessão") {
                EditorSessaoPerfil(blocos: vm.blocosExpandidos).padding(.vertical, RW.Space.s2)
            }
            Section {
                ForEach(vm.rascunho.itens) { item in linha(item) }
                    .onMove(perform: vm.mover)
                if vm.rascunho.itens.isEmpty {
                    Text("Nenhum Bloco ainda. Toque em “Adicionar Bloco”.").font(.subheadline).foregroundStyle(RW.Palette.ink2)
                }
                if !vm.rascunho.realizada {
                    Button { vm.novoBloco() } label: { Label("Adicionar Bloco", systemImage: "plus.circle.fill") }
                        .frame(minHeight: RW.Size.tap)
                }
            } header: {
                HStack {
                    Text("Blocos e Repetições")
                    Spacer()
                    if !vm.rascunho.realizada && !vm.rascunho.itens.isEmpty {
                        Button(editMode.isEditing ? "Concluir" : "Organizar") {
                            editMode = editMode.isEditing ? .inactive : .active; vm.selecao = []
                        }.font(.footnote.weight(.semibold)).textCase(nil)
                    }
                }
            } footer: {
                if vm.mostrarErroValidacao {
                    Label("Inclua ao menos um Bloco de trabalho.", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(RW.Palette.danger).font(.footnote.weight(.semibold))
                }
            }
            if editMode.isEditing && !vm.rascunho.realizada {
                Section {
                    Button("Agrupar em Repetição \"2×\"") { vm.agrupar() }.disabled(!vm.podeAgrupar)
                } footer: { Text("Marque Blocos avulsos para agrupar; depois ajuste o N.") }
            }
            Section("Instrução") {
                TextField("Resistência, observações…", text: $vm.rascunho.instrucao, axis: .vertical).lineLimit(2...6)
            }
            if vm.fase == .erroSalvar {
                aviso("Não foi possível salvar", "Confira a conexão e tente de novo. Suas edições continuam aqui.", "xmark.octagon.fill", RW.Palette.danger, RW.Palette.dangerSoft)
                    .listRowInsets(.init()).listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .safeAreaInset(edge: .bottom) {
            Button { Task { await vm.salvar() } } label: {
                Group {
                    if vm.fase == .salvando { ProgressView() } else { Text(vm.fase == .erroSalvar ? "Tentar de novo" : "Salvar Sessão") }
                }.frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.extraLarge).buttonBorderShape(.capsule)
            .disabled(!vm.podeSalvar)
            .padding(RW.Space.s4).background(.bar)
        }
    }

    @ViewBuilder private func linha(_ item: EditorSessaoItem) -> some View {
        let marcado = vm.selecao.contains(item.id)
        HStack {
            if editMode.isEditing, case .bloco = item {
                Image(systemName: marcado ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(marcado ? RW.Palette.accent : RW.Palette.ink3).accessibilityHidden(true)
            }
            switch item {
            case .bloco(let b):
                EditorSessaoBlocoLinha(bloco: b, referencia: vm.rascunho.paceReferencia)
            case .repeticao(let id, let n, let bs):
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    HStack {
                        Text("\(n)× repetir").font(.subheadline.weight(.semibold)).foregroundStyle(RW.Palette.ink2)
                        Spacer()
                        if !vm.rascunho.realizada {
                            Stepper("Repetições", value: .init(get: { n }, set: { vm.ajustarVezes(id, delta: $0 - n) }), in: 1...20)
                                .labelsHidden()
                                .accessibilityLabel("Repetições").accessibilityValue("\(n) vezes")
                        }
                    }
                    ForEach(bs) { EditorSessaoBlocoLinha(bloco: $0, referencia: vm.rascunho.paceReferencia) }
                }
                .padding(RW.Space.s2)
                .background(RW.Palette.surface2, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
            }
        }
        .contentShape(.rect)
        .onTapGesture {
            if editMode.isEditing { if case .bloco = item { if marcado { vm.selecao.remove(item.id) } else { vm.selecao.insert(item.id) } } }
            else { vm.editar(item) }
        }
        .swipeActions(edge: .trailing) {
            if !vm.rascunho.realizada {
                Button(role: .destructive) { vm.excluir(item) } label: { Label("Excluir", systemImage: "trash") }
                Button { vm.duplicar(item) } label: { Label("Duplicar", systemImage: "plus.square.on.square") }.tint(RW.Palette.info)
            }
        }
        .accessibilityAction(named: "Duplicar") { if !vm.rascunho.realizada { vm.duplicar(item) } }
        .accessibilityAction(named: "Excluir") { if !vm.rascunho.realizada { vm.excluir(item) } }
        .accessibilityAddTraits(.isButton)
    }

    private func aviso(_ titulo: String, _ texto: String, _ icone: String, _ cor: Color, _ fundo: Color) -> some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: icone).foregroundStyle(cor).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(titulo).font(.headline); Text(texto).font(.subheadline).foregroundStyle(RW.Palette.ink2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s4).background(fundo, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview("Escuro") { EditorSessaoView(viewModel: .mock).preferredColorScheme(.dark) }
#Preview("Claro") { EditorSessaoView(viewModel: .mock).preferredColorScheme(.light) }
#Preview("Realizada · AX") {
    let vm = EditorSessaoViewModel.mock; vm.rascunho.realizada = true
    return EditorSessaoView(viewModel: vm).preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
#Preview("Vazio · erro") {
    let vm = EditorSessaoViewModel(rascunho: .init(nome: "", data: .now, horario: .now, instrucao: "", itens: [], realizada: false, paceReferencia: 127.3))
    vm.tentouSalvar = true
    return EditorSessaoView(viewModel: vm).preferredColorScheme(.dark)
}
