import SwiftUI

// MARK: 1. Escolher modelo
struct CriarPlanoCatalogoModeloStep: View {
    @Bindable var vm: CriarPlanoCatalogoViewModel

    var body: some View {
        CriarPlanoCatalogoPassoLayout {
            CriarPlanoCatalogoCabecalho(passo: .modelo, titulo: "Escolha um modelo",
                                        subtitulo: "O Plano é montado a partir de um Modelo de plano do catálogo.")
            if vm.temPlanoAtivo {
                CriarPlanoCatalogoAviso(tom: .caution, symbol: "exclamationmark.triangle",
                                        texto: "Você já tem um Plano ativo. Criar um novo encerra o atual.")
            }
            VStack(spacing: RW.Space.s3) {
                ForEach(CriarPlanoCatalogoModelo.catalogo) { m in
                    CriarPlanoCatalogoModeloCard(modelo: m, selecionado: vm.modelo?.id == m.id) {
                        withAnimation(.smooth) { vm.escolher(m) }
                    }
                }
            }
        } footer: {
            CriarPlanoCatalogoPrimaryButton(title: "Continuar", disabled: !vm.proximo(de: .modelo)) { vm.avancar(.modelo) }
        }
        .navigationTitle(CriarPlanoCatalogoPasso.modelo.titulo)
    }
}

struct CriarPlanoCatalogoModeloCard: View {
    let modelo: CriarPlanoCatalogoModelo
    let selecionado: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: RW.Space.s3) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        Text(modelo.nome).font(.headline).foregroundStyle(RW.Palette.ink)
                        Text(modelo.objetivo).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                    }
                    Spacer(minLength: RW.Space.s2)
                    Text(modelo.duracaoTexto).font(.footnote.weight(.semibold)).foregroundStyle(RW.Palette.ink2)
                    Image(systemName: selecionado ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selecionado ? RW.Palette.accent : RW.Palette.ink3)
                        .accessibilityHidden(true)
                }
                CriarPlanoCatalogoPerfil(blocos: modelo.perfil)
                Text("Sessão típica: \(modelo.sessaoTipica)").font(.footnote).foregroundStyle(RW.Palette.ink2)
                if selecionado {
                    Text(modelo.descricao).font(.subheadline).foregroundStyle(RW.Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rwCard(RW.Radius.md, padding: RW.Space.s4)
            .overlay {
                RoundedRectangle(cornerRadius: RW.Radius.md, style: .continuous)
                    .strokeBorder(selecionado ? RW.Palette.accent : .clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(modelo.nome), \(modelo.objetivo), \(modelo.semanas) semanas. Sessão típica: \(modelo.sessaoTipica)")
        .accessibilityHint(selecionado ? "Selecionado" : "Toque para ver a descrição e selecionar")
        .accessibilityAddTraits(selecionado ? [.isSelected] : [])
    }
}

// MARK: 2. Frequência e dias
struct CriarPlanoCatalogoFrequenciaStep: View {
    @Bindable var vm: CriarPlanoCatalogoViewModel

    var body: some View {
        CriarPlanoCatalogoPassoLayout {
            CriarPlanoCatalogoCabecalho(passo: .frequencia, titulo: "Quantos dias por semana?",
                                        subtitulo: "Escolha a frequência e os dias em que você costuma remar.")
            Picker("Frequência semanal", selection: Binding(get: { vm.frequencia }, set: vm.mudarFrequencia)) {
                ForEach(vm.modelo?.frequencias ?? [3], id: \.self) { Text("\($0) dias").tag($0) }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: RW.Space.s3) {
                Text("Dias da semana").metricLabel()
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: RW.Space.s2)], spacing: RW.Space.s2) {
                    ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { d in
                        let on = vm.dias.contains(d)
                        Button { vm.alternarDia(d) } label: {
                            Text(CriarPlanoCatalogoFormat.diaCurto(d))
                                .font(.callout.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: RW.Size.tap)
                                .foregroundStyle(on ? RW.Palette.onAccent : RW.Palette.ink)
                                .background(on ? RW.Palette.accent : RW.Palette.surface2, in: .capsule)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(CriarPlanoCatalogoFormat.diaLongo(d))
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                Text(vm.diasCompletos ? "\(vm.frequencia) dias selecionados." : "Selecione \(vm.frequencia) dias (\(vm.dias.count) de \(vm.frequencia)).")
                    .font(.footnote).foregroundStyle(vm.diasCompletos ? RW.Palette.ink2 : RW.Palette.caution)
            }
        } footer: {
            CriarPlanoCatalogoPrimaryButton(title: "Continuar", disabled: !vm.proximo(de: .frequencia)) { vm.avancar(.frequencia) }
        }
        .navigationTitle(CriarPlanoCatalogoPasso.frequencia.titulo)
    }
}

// MARK: 3. Datas
struct CriarPlanoCatalogoDatasStep: View {
    @Bindable var vm: CriarPlanoCatalogoViewModel

    var body: some View {
        let prova = vm.modelo?.dataTipo == .prova
        CriarPlanoCatalogoPassoLayout {
            CriarPlanoCatalogoCabecalho(passo: .datas, titulo: prova ? "Quando é a prova?" : "Quando você começa?",
                                        subtitulo: prova ? "O Rowna calcula o início para chegar preparado." : "O Rowna calcula o fim a partir do início.")
            DatePicker(prova ? "Data da prova" : "Data de início", selection: $vm.data, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .environment(\.locale, CriarPlanoCatalogoFormat.locale)
                .tint(RW.Palette.accent)
                .rwCard()
            if let erro = vm.erroDatas {
                CriarPlanoCatalogoAviso(tom: .danger, symbol: "exclamationmark.circle", texto: erro)
            } else {
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    Text("Duração resultante").metricLabel()
                    Text("\(vm.modelo?.semanas ?? 0) semanas").metricMD().foregroundStyle(RW.Palette.ink)
                    Text("De \(CriarPlanoCatalogoFormat.data(vm.inicio)) a \(CriarPlanoCatalogoFormat.data(vm.fim)).")
                        .font(.subheadline).foregroundStyle(RW.Palette.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .rwCard()
                .accessibilityElement(children: .combine)
            }
        } footer: {
            CriarPlanoCatalogoPrimaryButton(title: "Continuar", disabled: !vm.proximo(de: .datas)) { vm.avancar(.datas) }
        }
        .navigationTitle(CriarPlanoCatalogoPasso.datas.titulo)
    }
}

// MARK: 4. Pace de referência
struct CriarPlanoCatalogoPaceStep: View {
    @Bindable var vm: CriarPlanoCatalogoViewModel

    var body: some View {
        CriarPlanoCatalogoPassoLayout {
            CriarPlanoCatalogoCabecalho(passo: .pace, titulo: "Pace de referência",
                                        subtitulo: "Os Alvos de cada Bloco são relativos a ele.")
            if let pace = vm.paceReferenciaSegundos {
                VStack(alignment: .leading, spacing: RW.Space.s3) {
                    Label("Pace de referência atual", systemImage: "stopwatch").metricLabel().foregroundStyle(RW.Palette.lake)
                    Text(CriarPlanoCatalogoFormat.pace(pace)).metricLG().foregroundStyle(RW.Palette.ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .rwCard()
                .accessibilityElement(children: .combine)
                Toggle(isOn: $vm.incluirSessaoTeste) {
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        Text("Começar com Sessão de teste").font(.body).foregroundStyle(RW.Palette.ink)
                        Text("Desligue para usar o pace acima desde a primeira Sessão.").font(.footnote).foregroundStyle(RW.Palette.ink2)
                    }
                }
                .tint(RW.Palette.accent)
                .rwCard()
            } else {
                CriarPlanoCatalogoAviso(tom: .info, symbol: "stopwatch",
                                        texto: "Você ainda não tem Pace de referência. O Plano começa com a Sessão de teste, que é obrigatória.")
                Toggle(isOn: $vm.paceManual) {
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        Text("Informar pace manualmente").font(.body).foregroundStyle(RW.Palette.ink)
                        Text("Dispensa a Sessão de teste inicial.").font(.footnote).foregroundStyle(RW.Palette.ink2)
                    }
                }
                .tint(RW.Palette.accent)
                .rwCard()
                if vm.paceManual {
                    Stepper(value: $vm.paceManualSegundos, in: 90...200) {
                        VStack(alignment: .leading, spacing: RW.Space.s1) {
                            Text("Pace /500 m").metricLabel()
                            Text(CriarPlanoCatalogoFormat.pace(vm.paceManualSegundos)).metricMD().foregroundStyle(RW.Palette.lake)
                        }
                    }
                    .accessibilityValue(CriarPlanoCatalogoFormat.pace(vm.paceManualSegundos))
                    .rwCard()
                }
            }
        } footer: {
            CriarPlanoCatalogoPrimaryButton(title: "Continuar", disabled: !vm.proximo(de: .pace)) { vm.avancar(.pace) }
        }
        .navigationTitle(CriarPlanoCatalogoPasso.pace.titulo)
    }
}

// MARK: 5. Prévia
struct CriarPlanoCatalogoPreviaStep: View {
    @Bindable var vm: CriarPlanoCatalogoViewModel
    var onFinish: () -> Void

    var body: some View {
        let m = vm.modelo ?? CriarPlanoCatalogoModelo.catalogo[0]
        CriarPlanoCatalogoPassoLayout {
            CriarPlanoCatalogoCabecalho(passo: .previa, titulo: m.nome,
                                        subtitulo: "\(m.semanas) semanas, \(vm.frequencia) dias por semana, de \(CriarPlanoCatalogoFormat.data(vm.inicio)) a \(CriarPlanoCatalogoFormat.data(vm.fim)).")
            CriarPlanoCatalogoSemanas(fases: m.fases)
            CriarPlanoCatalogoPrimeiraSemana(vm: vm, modelo: m)
            if vm.temPlanoAtivo {
                CriarPlanoCatalogoAviso(tom: .caution, symbol: "exclamationmark.triangle",
                                        texto: "Criar este Plano encerra o Plano ativo atual. As Sessões já realizadas continuam no histórico.")
            }
            if case .falhou(let msg) = vm.criacao {
                CriarPlanoCatalogoAviso(tom: .danger, symbol: "xmark.octagon", texto: msg)
            }
        } footer: {
            CriarPlanoCatalogoPrimaryButton(title: "Criar Plano", loading: vm.criacao == .criando) { vm.criar(onFinish: onFinish) }
        }
        .navigationTitle(CriarPlanoCatalogoPasso.previa.titulo)
        .confirmationDialog("Encerrar o Plano ativo?", isPresented: $vm.confirmandoEncerrar, titleVisibility: .visible) {
            Button("Encerrar e criar Plano", role: .destructive) { vm.confirmarCriacao(onFinish: onFinish) }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Só um Plano fica ativo por vez. O atual vai para os Planos encerrados.")
        }
    }
}

struct CriarPlanoCatalogoSemanas: View {
    let fases: [CriarPlanoCatalogoFase]

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Semanas por fase").metricLabel()
            HStack(spacing: 3) {
                ForEach(Array(fases.enumerated()), id: \.offset) { i, f in
                    VStack(spacing: RW.Space.s1) {
                        RoundedRectangle(cornerRadius: RW.Radius.xs, style: .continuous).fill(f.color).frame(height: 28)
                        Text("\(i + 1)").font(.caption2).monospacedDigit().foregroundStyle(RW.Palette.ink2)
                    }
                }
            }
            .accessibilityHidden(true)
            let usadas = CriarPlanoCatalogoFase.allCases.filter { fases.contains($0) }
            VStack(alignment: .leading, spacing: RW.Space.s1) {
                ForEach(usadas, id: \.self) { f in
                    let n = fases.filter { $0 == f }.count
                    HStack(spacing: RW.Space.s2) {
                        Circle().fill(f.color).frame(width: 10, height: 10).accessibilityHidden(true)
                        Text("\(f.rawValue) · \(n) \(n == 1 ? "semana" : "semanas")").font(.footnote).foregroundStyle(RW.Palette.ink2)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .combine)
    }
}

struct CriarPlanoCatalogoPrimeiraSemana: View {
    let vm: CriarPlanoCatalogoViewModel
    let modelo: CriarPlanoCatalogoModelo

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Primeira semana").metricLabel()
            ForEach(Array(vm.diasOrdenados.enumerated()), id: \.element) { i, d in
                let teste = i == 0 && vm.comecaComSessaoTeste
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    HStack {
                        Text(CriarPlanoCatalogoFormat.diaLongo(d).capitalized).font(.headline).foregroundStyle(RW.Palette.ink)
                        Spacer()
                        if teste {
                            Label("Sessão de teste", systemImage: "stopwatch").font(.footnote.weight(.semibold)).foregroundStyle(RW.Palette.lake)
                        }
                    }
                    if teste {
                        CriarPlanoCatalogoPerfil(blocos: [.init(tipo: .warmup, minutos: 10), .init(tipo: .work, minutos: 8), .init(tipo: .cooldown, minutos: 5)])
                        Text("2000 m em esforço máximo").font(.footnote).foregroundStyle(RW.Palette.ink2)
                    } else {
                        CriarPlanoCatalogoPerfil(blocos: modelo.perfil)
                        Text(modelo.sessaoTipica).font(.footnote).foregroundStyle(RW.Palette.ink2)
                    }
                }
                .accessibilityElement(children: .combine)
                if i < vm.diasOrdenados.count - 1 { Divider().overlay(RW.Palette.separator) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
    }
}

// MARK: 6. Calendário
struct CriarPlanoCatalogoCalendarioStep: View {
    var onFinish: () -> Void

    var body: some View {
        CriarPlanoCatalogoPassoLayout {
            CriarPlanoCatalogoCabecalho(passo: .calendario, titulo: "Plano criado",
                                        subtitulo: "Quer ver as Sessões no seu calendário?")
            HStack(alignment: .top, spacing: RW.Space.s3) {
                Image(systemName: "calendar.badge.clock").font(.title2).foregroundStyle(RW.Palette.accent).accessibilityHidden(true)
                Text("O Rowna cria um evento para cada Sessão no calendário \"Rowna\". Você pode apagar o calendário a qualquer momento.")
                    .font(.body).foregroundStyle(RW.Palette.ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rwCard()
            .accessibilityElement(children: .combine)
        } footer: {
            CriarPlanoCatalogoPrimaryButton(title: "Criar eventos", symbol: "calendar.badge.clock", action: onFinish)
            CriarPlanoCatalogoSecondaryButton(title: "Agora não", action: onFinish)
        }
        .navigationTitle(CriarPlanoCatalogoPasso.calendario.titulo)
        .navigationBarBackButtonHidden()
    }
}
