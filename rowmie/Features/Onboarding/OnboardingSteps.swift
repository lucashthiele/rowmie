import SwiftUI

struct OnboardingWelcomeStep: View {
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            Spacer(minLength: RW.Space.s10)
            Image(systemName: "figure.rowing")
                .font(.system(size: 56))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(RW.Palette.accent)
                .accessibilityHidden(true)
            Text("Rowmie")
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            Text("Monte um Plano de remo indoor, treine guiado por voz e acompanhe a evolução do seu pace.")
                .font(.title3)
                .foregroundStyle(RW.Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct OnboardingHealthStep: View {
    var vm: OnboardingViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            OnboardingHeader(symbol: "heart.text.square", title: "Apple Health",
                             message: "O Rowmie usa o Apple Health para calcular suas Zonas de FC e registrar seus Treinos.")
            VStack(alignment: .leading, spacing: RW.Space.s4) {
                OnboardingInfoRow(symbol: "eye", title: "Lemos",
                                  detail: "FC de repouso, FC máxima ou idade, e peso.")
                Divider().overlay(RW.Palette.separator)
                OnboardingInfoRow(symbol: "square.and.pencil", title: "Gravamos",
                                  detail: "Seu Treino de remo indoor.")
            }
            .rwCard()
            if vm.health == .denied {
                OnboardingNotice(title: "Acesso negado",
                                 message: "Sem o Health, você informa FC de repouso e FC máxima à mão e seus Treinos não são gravados no app Saúde. Você pode mudar isso nos Ajustes do iOS.")
            }
        }
    }
}

struct OnboardingHRProfileStep: View {
    @Bindable var vm: OnboardingViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            OnboardingHeader(symbol: "heart.fill", title: "Perfil de FC",
                             message: vm.hrFromHealth
                                ? "Preenchemos com os dados do Apple Health. Confirme ou ajuste."
                                : "Informe sua FC de repouso e sua FC máxima, ou use sua idade.",
                             tint: RW.Palette.zone5)
            VStack(spacing: 0) {
                Stepper(value: $vm.restingHR, in: 30...120) {
                    LabeledContent("FC de repouso") {
                        Text("\(vm.restingHR) bpm").monospacedDigit()
                    }
                }
                .frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                Toggle("Calcular pela idade", isOn: $vm.useAge)
                    .frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                if vm.useAge {
                    LabeledContent("Idade") {
                        TextField("anos", text: $vm.ageText)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                    }
                    .frame(minHeight: RW.Size.tap)
                } else {
                    Stepper(value: $vm.maxHR, in: 120...230) {
                        LabeledContent("FC máxima") {
                            Text("\(vm.maxHR) bpm").monospacedDigit()
                        }
                    }
                    .frame(minHeight: RW.Size.tap)
                }
            }
            .font(.body)
            .foregroundStyle(RW.Palette.ink)
            .rwCard()

            if vm.hrIsValid {
                Text("Suas Zonas de FC").font(.title3.weight(.semibold))
                    .foregroundStyle(RW.Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                OnboardingZoneList(zones: vm.zones)
            } else {
                Label("Confira os valores: a FC máxima precisa ser maior que a de repouso.",
                      systemImage: "exclamationmark.circle")
                    .font(.subheadline).foregroundStyle(RW.Palette.danger)
            }
        }
    }
}

struct OnboardingRowerStep: View {
    var vm: OnboardingViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            OnboardingHeader(symbol: "antenna.radiowaves.left.and.right", title: "Remadora",
                             message: "O Rowmie usa o Bluetooth para ler pace, distância e stroke rate direto da sua Remadora.")
            if !vm.bluetoothEnabled {
                OnboardingNotice(title: "Bluetooth desligado",
                                 message: "Ligue o Bluetooth para procurar a Remadora. Você também pode conectar depois.")
            } else if vm.bluetooth == .denied {
                OnboardingNotice(title: "Acesso ao Bluetooth negado",
                                 message: "Sem Bluetooth, o Rowmie não lê a Remadora e o Treino não registra pace nem distância. Libere nos Ajustes do iOS.")
            } else if vm.isSearchingRower {
                HStack(spacing: RW.Space.s3) {
                    ProgressView()
                    Text("Procurando a Remadora…").font(.body).foregroundStyle(RW.Palette.ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .rwCard()
                .accessibilityElement(children: .combine)
            } else if vm.rowerFound {
                Label("Remadora encontrada", systemImage: "checkmark.circle.fill")
                    .font(.headline).foregroundStyle(RW.Palette.positive)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .rwCard()
            }
        }
    }
}

struct OnboardingCalendarStep: View {
    @Bindable var vm: OnboardingViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            OnboardingHeader(symbol: "calendar.badge.clock", title: "Apple Calendar",
                             message: "Opcional. Criamos eventos das suas Sessões no calendário, no horário que você escolher.")
            DatePicker("Horário padrão", selection: $vm.eventTime, displayedComponents: .hourAndMinute)
                .font(.body)
                .foregroundStyle(RW.Palette.ink)
                .frame(minHeight: RW.Size.tap)
                .rwCard()
            if vm.calendar == .denied {
                OnboardingNotice(title: "Acesso negado",
                                 message: "Sem o Calendário, suas Sessões não aparecem como eventos. O Plano continua funcionando normalmente.")
            }
        }
    }
}

struct OnboardingReferencePaceStep: View {
    @Bindable var vm: OnboardingViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            OnboardingHeader(symbol: "stopwatch", title: "Pace de referência",
                             message: "Todos os Alvos do seu Plano partem do Pace de referência. Escolha como defini-lo.",
                             tint: RW.Palette.lake)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: RW.Space.s3) { options }
                VStack(spacing: RW.Space.s3) { options }
            }
            if vm.referenceChoice == .manualTime {
                HStack {
                    Text("Tempo nos 2000 m").foregroundStyle(RW.Palette.ink)
                    Spacer()
                    Picker("Minutos", selection: $vm.manualMinutes) {
                        ForEach(5...15, id: \.self) { Text("\($0) min").tag($0) }
                    }
                    Picker("Segundos", selection: $vm.manualSeconds) {
                        ForEach(Array(stride(from: 0, to: 60, by: 5)), id: \.self) { Text(String(format: "%02d s", $0)).tag($0) }
                    }
                }
                .font(.body)
                .rwCard()
            }
            Text("Enquanto não houver Pace de referência, o primeiro Treino é a Sessão de teste.")
                .font(.footnote).foregroundStyle(RW.Palette.ink2)
        }
    }

    @ViewBuilder private var options: some View {
        optionCard(.testSession, symbol: "stopwatch", title: "Fazer a Sessão de teste", badge: "Padrão")
        optionCard(.manualTime, symbol: "pencil", title: "Informar meu tempo de 2000 m", badge: nil)
    }

    private func optionCard(_ choice: OnboardingReferenceChoice, symbol: String, title: String, badge: String?) -> some View {
        let selected = vm.referenceChoice == choice
        return Button { withAnimation(.snappy) { vm.referenceChoice = choice } } label: {
            VStack(alignment: .leading, spacing: RW.Space.s2) {
                HStack {
                    Image(systemName: symbol).foregroundStyle(RW.Palette.lake)
                    Spacer()
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(selected ? RW.Palette.lake : RW.Palette.ink3)
                }
                Text(title).font(.headline).foregroundStyle(RW.Palette.ink)
                    .multilineTextAlignment(.leading)
                if let badge {
                    Text(badge).font(.footnote.weight(.semibold))
                        .foregroundStyle(RW.Palette.onLake)
                        .padding(.horizontal, RW.Space.s2).padding(.vertical, RW.Space.s1)
                        .background(RW.Palette.lake, in: .capsule)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
            .rwCard()
            .overlay {
                RoundedRectangle(cornerRadius: RW.Radius.md, style: .continuous)
                    .strokeBorder(selected ? RW.Palette.lake : .clear, lineWidth: 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title + (badge.map { ", \($0)" } ?? ""))
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

struct OnboardingFirstPlanStep: View {
    var vm: OnboardingViewModel
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s6) {
            OnboardingHeader(symbol: "calendar", title: "Primeiro Plano",
                             message: "Tudo pronto. Escolha um Modelo de plano no Catálogo e distribua as Sessões nos seus dias.")
            if vm.referenceChoice == .testSession {
                Label("Seu primeiro Treino será a Sessão de teste.", systemImage: "stopwatch")
                    .font(.subheadline).foregroundStyle(RW.Palette.lake)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(RW.Space.s4)
                    .background(RW.Palette.lakeSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
            }
        }
    }
}
