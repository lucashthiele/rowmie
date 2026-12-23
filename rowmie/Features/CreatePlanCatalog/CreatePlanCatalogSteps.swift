import SwiftUI

// MARK: 1. Choose template
struct CreatePlanCatalogTemplateStep: View {
    @Bindable var vm: CreatePlanCatalogViewModel

    var body: some View {
        CreatePlanCatalogStepLayout {
            CreatePlanCatalogHeader(step: .template, title: "Escolha um modelo",
                                        subtitle: "O Plano é montado a partir de um Modelo de plano do catálogo.")
            if vm.hasPlanActive {
                CreatePlanCatalogNotice(tone: .caution, symbol: "exclamationmark.triangle",
                                        text: "Você já tem um Plano ativo. Criar um novo encerra o atual.")
            }
            VStack(spacing: RW.Space.s3) {
                ForEach(CreatePlanCatalogTemplate.catalog) { m in
                    CreatePlanCatalogTemplateCard(template: m, selected: vm.template?.id == m.id) {
                        withAnimation(.smooth) { vm.choose(m) }
                    }
                }
            }
        } footer: {
            CreatePlanCatalogPrimaryButton(title: "Continuar", disabled: !vm.next(from: .template)) { vm.advance(.template) }
        }
        .navigationTitle(CreatePlanCatalogStep.template.title)
    }
}

struct CreatePlanCatalogTemplateCard: View {
    let template: CreatePlanCatalogTemplate
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: RW.Space.s3) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        Text(template.name).font(.headline).foregroundStyle(RW.Palette.ink)
                        Text(template.goal).font(.subheadline).foregroundStyle(RW.Palette.ink2)
                    }
                    Spacer(minLength: RW.Space.s2)
                    Text(template.durationText).font(.footnote.weight(.semibold)).foregroundStyle(RW.Palette.ink2)
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selected ? RW.Palette.accent : RW.Palette.ink3)
                        .accessibilityHidden(true)
                }
                CreatePlanCatalogProfile(blocks: template.profile)
                Text("Sessão típica: \(template.sessionTypical)").font(.footnote).foregroundStyle(RW.Palette.ink2)
                if selected {
                    Text(template.description).font(.subheadline).foregroundStyle(RW.Palette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rwCard(RW.Radius.md, padding: RW.Space.s4)
            .overlay {
                RoundedRectangle(cornerRadius: RW.Radius.md, style: .continuous)
                    .strokeBorder(selected ? RW.Palette.accent : .clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(template.name), \(template.goal), \(template.weeks) semanas. Sessão típica: \(template.sessionTypical)")
        .accessibilityHint(selected ? "Selecionado" : "Toque para ver a descrição e selecionar")
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

// MARK: 2. Frequency and days
struct CreatePlanCatalogFrequencyStep: View {
    @Bindable var vm: CreatePlanCatalogViewModel

    var body: some View {
        CreatePlanCatalogStepLayout {
            CreatePlanCatalogHeader(step: .frequency, title: "Quantos dias por semana?",
                                        subtitle: "Escolha a frequência e os dias em que você costuma remar.")
            Picker("Frequência semanal", selection: Binding(get: { vm.frequency }, set: vm.changeFrequency)) {
                ForEach(vm.template?.frequencies ?? [3], id: \.self) { Text("\($0) dias").tag($0) }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: RW.Space.s3) {
                Text("Dias da semana").metricLabel()
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: RW.Space.s2)], spacing: RW.Space.s2) {
                    ForEach([2, 3, 4, 5, 6, 7, 1], id: \.self) { d in
                        let on = vm.days.contains(d)
                        Button { vm.toggleDay(d) } label: {
                            Text(CreatePlanCatalogFormat.dayShort(d))
                                .font(.callout.weight(.semibold))
                                .frame(maxWidth: .infinity, minHeight: RW.Size.tap)
                                .foregroundStyle(on ? RW.Palette.onAccent : RW.Palette.ink)
                                .background(on ? RW.Palette.accent : RW.Palette.surface2, in: .capsule)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(CreatePlanCatalogFormat.dayLongo(d))
                        .accessibilityAddTraits(on ? .isSelected : [])
                    }
                }
                Text(vm.daysComplete ? "\(vm.frequency) dias selecionados." : "Selecione \(vm.frequency) dias (\(vm.days.count) de \(vm.frequency)).")
                    .font(.footnote).foregroundStyle(vm.daysComplete ? RW.Palette.ink2 : RW.Palette.caution)
            }
        } footer: {
            CreatePlanCatalogPrimaryButton(title: "Continuar", disabled: !vm.next(from: .frequency)) { vm.advance(.frequency) }
        }
        .navigationTitle(CreatePlanCatalogStep.frequency.title)
    }
}

// MARK: 3. Dates
struct CreatePlanCatalogDatesStep: View {
    @Bindable var vm: CreatePlanCatalogViewModel

    var body: some View {
        let race = vm.template?.dateKind == .race
        CreatePlanCatalogStepLayout {
            CreatePlanCatalogHeader(step: .dates, title: race ? "Quando é a prova?" : "Quando você começa?",
                                        subtitle: race ? "O Rowmie calcula o início para chegar preparado." : "O Rowmie calcula o fim a partir do início.")
            DatePicker(race ? "Data da prova" : "Data de início", selection: $vm.date, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .environment(\.locale, CreatePlanCatalogFormat.locale)
                .tint(RW.Palette.accent)
                .rwCard()
            if let error = vm.errorDates {
                CreatePlanCatalogNotice(tone: .danger, symbol: "exclamationmark.circle", text: error)
            } else {
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    Text("Duração resultante").metricLabel()
                    Text("\(vm.template?.weeks ?? 0) semanas").metricMD().foregroundStyle(RW.Palette.ink)
                    Text("De \(CreatePlanCatalogFormat.date(vm.start)) a \(CreatePlanCatalogFormat.date(vm.end)).")
                        .font(.subheadline).foregroundStyle(RW.Palette.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .rwCard()
                .accessibilityElement(children: .combine)
            }
        } footer: {
            CreatePlanCatalogPrimaryButton(title: "Continuar", disabled: !vm.next(from: .dates)) { vm.advance(.dates) }
        }
        .navigationTitle(CreatePlanCatalogStep.dates.title)
    }
}

// MARK: 4. Reference Pace
struct CreatePlanCatalogPaceStep: View {
    @Bindable var vm: CreatePlanCatalogViewModel

    var body: some View {
        CreatePlanCatalogStepLayout {
            CreatePlanCatalogHeader(step: .pace, title: "Pace de referência",
                                        subtitle: "Os Alvos de cada Bloco são relativos a ele.")
            if let pace = vm.paceReferenceSeconds {
                VStack(alignment: .leading, spacing: RW.Space.s3) {
                    Label("Pace de referência atual", systemImage: "stopwatch").metricLabel().foregroundStyle(RW.Palette.lake)
                    Text(CreatePlanCatalogFormat.pace(pace)).metricLG().foregroundStyle(RW.Palette.ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .rwCard()
                .accessibilityElement(children: .combine)
                Toggle(isOn: $vm.includeSessionTest) {
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        Text("Começar com Sessão de teste").font(.body).foregroundStyle(RW.Palette.ink)
                        Text("Desligue para usar o pace acima desde a primeira Sessão.").font(.footnote).foregroundStyle(RW.Palette.ink2)
                    }
                }
                .tint(RW.Palette.accent)
                .rwCard()
            } else {
                CreatePlanCatalogNotice(tone: .info, symbol: "stopwatch",
                                        text: "Você ainda não tem Pace de referência. O Plano começa com a Sessão de teste, que é obrigatória.")
                Toggle(isOn: $vm.paceManual) {
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        Text("Informar pace manualmente").font(.body).foregroundStyle(RW.Palette.ink)
                        Text("Dispensa a Sessão de teste inicial.").font(.footnote).foregroundStyle(RW.Palette.ink2)
                    }
                }
                .tint(RW.Palette.accent)
                .rwCard()
                if vm.paceManual {
                    Stepper(value: $vm.paceManualSeconds, in: 90...200) {
                        VStack(alignment: .leading, spacing: RW.Space.s1) {
                            Text("Pace /500 m").metricLabel()
                            Text(CreatePlanCatalogFormat.pace(vm.paceManualSeconds)).metricMD().foregroundStyle(RW.Palette.lake)
                        }
                    }
                    .accessibilityValue(CreatePlanCatalogFormat.pace(vm.paceManualSeconds))
                    .rwCard()
                }
            }
        } footer: {
            CreatePlanCatalogPrimaryButton(title: "Continuar", disabled: !vm.next(from: .pace)) { vm.advance(.pace) }
        }
        .navigationTitle(CreatePlanCatalogStep.pace.title)
    }
}

// MARK: 5. Preview
struct CreatePlanCatalogPreviaStep: View {
    @Bindable var vm: CreatePlanCatalogViewModel
    var onFinish: () -> Void

    var body: some View {
        let m = vm.template ?? CreatePlanCatalogTemplate.catalog[0]
        CreatePlanCatalogStepLayout {
            CreatePlanCatalogHeader(step: .previa, title: m.name,
                                        subtitle: "\(m.weeks) semanas, \(vm.frequency) dias por semana, de \(CreatePlanCatalogFormat.date(vm.start)) a \(CreatePlanCatalogFormat.date(vm.end)).")
            CreatePlanCatalogWeeks(phases: m.phases)
            CreatePlanCatalogPrimeiraWeek(vm: vm, template: m)
            if vm.hasPlanActive {
                CreatePlanCatalogNotice(tone: .caution, symbol: "exclamationmark.triangle",
                                        text: "Criar este Plano encerra o Plano ativo atual. As Sessões já realizadas continuam no histórico.")
            }
            if case .failed(let msg) = vm.creation {
                CreatePlanCatalogNotice(tone: .danger, symbol: "xmark.octagon", text: msg)
            }
        } footer: {
            CreatePlanCatalogPrimaryButton(title: "Criar Plano", loading: vm.creation == .creating) { vm.create(onFinish: onFinish) }
        }
        .navigationTitle(CreatePlanCatalogStep.previa.title)
        .confirmationDialog("Encerrar o Plano ativo?", isPresented: $vm.confirmingEnd, titleVisibility: .visible) {
            Button("Encerrar e criar Plano", role: .destructive) { vm.confirmCreation(onFinish: onFinish) }
            Button("Cancelar", role: .cancel) {}
        } message: {
            Text("Só um Plano fica ativo por vez. O atual vai para os Planos encerrados.")
        }
    }
}

struct CreatePlanCatalogWeeks: View {
    let phases: [CreatePlanCatalogPhase]

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Semanas por fase").metricLabel()
            HStack(spacing: 3) {
                ForEach(Array(phases.enumerated()), id: \.offset) { i, f in
                    VStack(spacing: RW.Space.s1) {
                        RoundedRectangle(cornerRadius: RW.Radius.xs, style: .continuous).fill(f.color).frame(height: 28)
                        Text("\(i + 1)").font(.caption2).monospacedDigit().foregroundStyle(RW.Palette.ink2)
                    }
                }
            }
            .accessibilityHidden(true)
            let usadas = CreatePlanCatalogPhase.allCases.filter { phases.contains($0) }
            VStack(alignment: .leading, spacing: RW.Space.s1) {
                ForEach(usadas, id: \.self) { f in
                    let n = phases.filter { $0 == f }.count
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

struct CreatePlanCatalogPrimeiraWeek: View {
    let vm: CreatePlanCatalogViewModel
    let template: CreatePlanCatalogTemplate

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Primeira semana").metricLabel()
            ForEach(Array(vm.daysSorted.enumerated()), id: \.element) { i, d in
                let test = i == 0 && vm.startsWithSessionTest
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    HStack {
                        Text(CreatePlanCatalogFormat.dayLongo(d).capitalized).font(.headline).foregroundStyle(RW.Palette.ink)
                        Spacer()
                        if test {
                            Label("Sessão de teste", systemImage: "stopwatch").font(.footnote.weight(.semibold)).foregroundStyle(RW.Palette.lake)
                        }
                    }
                    if test {
                        CreatePlanCatalogProfile(blocks: [.init(kind: .warmup, minutes: 10), .init(kind: .work, minutes: 8), .init(kind: .cooldown, minutes: 5)])
                        Text("2000 m em esforço máximo").font(.footnote).foregroundStyle(RW.Palette.ink2)
                    } else {
                        CreatePlanCatalogProfile(blocks: template.profile)
                        Text(template.sessionTypical).font(.footnote).foregroundStyle(RW.Palette.ink2)
                    }
                }
                .accessibilityElement(children: .combine)
                if i < vm.daysSorted.count - 1 { Divider().overlay(RW.Palette.separator) }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
    }
}

// MARK: 6. Calendar
struct CreatePlanCatalogCalendarStep: View {
    var onFinish: () -> Void

    var body: some View {
        CreatePlanCatalogStepLayout {
            CreatePlanCatalogHeader(step: .calendar, title: "Plano criado",
                                        subtitle: "Quer ver as Sessões no seu calendário?")
            HStack(alignment: .top, spacing: RW.Space.s3) {
                Image(systemName: "calendar.badge.clock").font(.title2).foregroundStyle(RW.Palette.accent).accessibilityHidden(true)
                Text("O Rowmie cria um evento para cada Sessão no calendário \"Rowmie\". Você pode apagar o calendário a qualquer momento.")
                    .font(.body).foregroundStyle(RW.Palette.ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rwCard()
            .accessibilityElement(children: .combine)
        } footer: {
            CreatePlanCatalogPrimaryButton(title: "Criar eventos", symbol: "calendar.badge.clock", action: onFinish)
            CreatePlanCatalogSecondaryButton(title: "Agora não", action: onFinish)
        }
        .navigationTitle(CreatePlanCatalogStep.calendar.title)
        .navigationBarBackButtonHidden()
    }
}
