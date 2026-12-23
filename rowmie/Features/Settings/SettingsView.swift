import SwiftUI

struct SettingsView: View {
    var state: SettingsState = SettingsMock.normal
    @Binding var appearance: SettingsAppearance
    var onOpen: (SettingsDestination) -> Void = { _ in }
    var onReinstall: () -> Void = {}
    var onOpenSystemSettings: () -> Void = {}

    init(state: SettingsState = SettingsMock.normal,
         appearance: Binding<SettingsAppearance> = .constant(.dark),
         onOpen: @escaping (SettingsDestination) -> Void = { _ in },
         onReinstall: @escaping () -> Void = {},
         onOpenSystemSettings: @escaping () -> Void = {}) {
        self.state = state
        self._appearance = appearance
        self.onOpen = onOpen
        self.onReinstall = onReinstall
        self.onOpenSystemSettings = onOpenSystemSettings
    }

    var body: some View {
        List {
            if state.backupLastDate == nil { noBackupBanner }
            athleteSection
            equipmentSection
            trainingSection
            integrationsSection
            dataSection
            appearanceSection
            aboutSection
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(RW.Palette.bg)
        .navigationTitle("Ajustes")
    }

    // MARK: Sections

    private var noBackupBanner: some View {
        Section {
            Button { onOpen(.backup) } label: {
                Label {
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        Text("Sem backup configurado").font(.headline)
                        Text("Apagar o app apaga todos os dados. Escolha uma pasta no app Arquivos.")
                            .font(.subheadline)
                    }
                } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                .foregroundStyle(RW.Palette.caution)
            }
            .listRowBackground(RW.Palette.cautionSoft)
            .accessibilityHint("Abre o Backup")
        }
    }

    private var athleteSection: some View {
        Section("Atleta") {
            row("Perfil e Zonas de FC", detail: state.restingHRSummary, symbol: "heart.fill", .profileZones)
            row("Pace de referência", detail: state.referencePace, symbol: "speedometer", .referencePace)
        }
    }

    private var equipmentSection: some View {
        Section("Equipamentos") {
            row("Remadora", detail: state.rowerName ?? "Não pareada", symbol: "figure.rower", .rower)
            row("Apple Watch", detail: state.watchStatus.label, symbol: "applewatch", .watch)
        }
    }

    private var trainingSection: some View {
        Section("Treino") {
            row("Avisos de voz", detail: state.voiceCuesOn ? "Ligados" : "Desligados",
                symbol: "speaker.wave.2.fill", .voiceCues)
        }
    }

    private var integrationsSection: some View {
        Section {
            Button { onOpen(.healthPermissions) } label: {
                HStack {
                    Label("Apple Health", systemImage: "heart.text.square.fill")
                    Spacer(minLength: RW.Space.s2)
                    Label(state.health.label, systemImage: state.health.symbol)
                        .labelStyle(.titleAndIcon)
                        .font(.subheadline)
                        .foregroundStyle(healthColor)
                    chevron
                }
            }
            .foregroundStyle(RW.Palette.ink)
            .accessibilityElement(children: .combine)
            .accessibilityHint("Mostra o status das permissões")
            if state.health == .denied || state.health == .partial {
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    Text("Sem acesso completo, o Treino não é salvo no Apple Health nem usa a FC do Watch.")
                        .font(.footnote).foregroundStyle(RW.Palette.ink2)
                    Button("Abrir Ajustes do iOS", action: onOpenSystemSettings)
                        .font(.footnote.weight(.semibold))
                        .frame(minHeight: RW.Size.tap, alignment: .leading)
                }
            }
            row("Calendário e horários", detail: state.calendarSummary, symbol: "calendar", .calendar)
        } header: { Text("Integrações") }
    }

    private var dataSection: some View {
        Section("Dados") {
            row("Backup", detail: state.backupLastDate.map { "Último: \($0)" } ?? "Não configurado",
                symbol: "externaldrive.fill", .backup,
                detailColor: state.backupLastDate == nil ? RW.Palette.caution : RW.Palette.ink2)
            row("Exportar e importar", detail: nil, symbol: "square.and.arrow.up", .exportImport)
        }
    }

    private var appearanceSection: some View {
        Section("Aparência") {
            Picker("Tema", selection: $appearance) {
                ForEach(SettingsAppearance.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        }
    }

    private var aboutSection: some View {
        Section {
            LabeledContent("Versão", value: state.version)
            LabeledContent("Expira em", value: expiryText)
                .foregroundStyle(expiryColor)
                .accessibilityElement(children: .combine)
            Button(action: onReinstall) {
                Label("Reinstalar pelo Xcode", systemImage: "arrow.triangle.2.circlepath")
                    .frame(minHeight: RW.Size.tap, alignment: .leading)
            }
        } header: { Text("Sobre") } footer: {
            Text("Com conta Apple gratuita, o app expira a cada 7 dias e precisa ser reinstalado pelo Xcode.")
        }
    }

    // MARK: Helpers

    private var expiryText: String {
        switch state.daysUntilExpiry {
        case ...0: "Expirado"
        case 1: "1 dia"
        default: "\(state.daysUntilExpiry) dias"
        }
    }

    private var expiryColor: Color {
        state.daysUntilExpiry <= 2 ? RW.Palette.danger : RW.Palette.ink
    }

    private var healthColor: Color {
        switch state.health {
        case .authorized: RW.Palette.positive
        case .partial: RW.Palette.caution
        case .denied: RW.Palette.danger
        case .notDetermined: RW.Palette.ink2
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
            .foregroundStyle(RW.Palette.ink3).accessibilityHidden(true)
    }

    private func row(_ title: String, detail: String?, symbol: String, _ dest: SettingsDestination,
                     detailColor: Color = RW.Palette.ink2) -> some View {
        Button { onOpen(dest) } label: {
            HStack(spacing: RW.Space.s2) {
                Label(title, systemImage: symbol)
                Spacer(minLength: RW.Space.s2)
                if let detail {
                    Text(detail).font(.subheadline).foregroundStyle(detailColor)
                        .multilineTextAlignment(.trailing)
                }
                chevron
            }
            .frame(minHeight: RW.Size.tap)
        }
        .foregroundStyle(RW.Palette.ink)
        .accessibilityElement(children: .combine)
    }
}

private struct SettingsPreviewHost: View {
    var state: SettingsState
    @State var appearance: SettingsAppearance = .dark
    var body: some View {
        NavigationStack { SettingsView(state: state, appearance: $appearance) }
    }
}

#Preview("Dark") { SettingsPreviewHost(state: SettingsMock.normal).preferredColorScheme(.dark) }
#Preview("Light") { SettingsPreviewHost(state: SettingsMock.normal).preferredColorScheme(.light) }
#Preview("No backup, expiring") {
    SettingsPreviewHost(state: SettingsMock.empty).preferredColorScheme(.dark)
}
#Preview("Health denied, 1 day") {
    SettingsPreviewHost(state: SettingsMock.expiring).preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility3)
}
