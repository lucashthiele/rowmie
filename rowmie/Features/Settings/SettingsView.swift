import SwiftUI

struct SettingsView: View {
    var state: SettingsState = SettingsMock.normal
    @Binding var appearance: SettingsAppearance
    @Binding var weightUnit: AthleteWeightUnit
    var onOpen: (SettingsDestination) -> Void = { _ in }
    var onReinstall: () -> Void = {}
    var onOpenSystemSettings: () -> Void = {}

    init(state: SettingsState = SettingsMock.normal,
         appearance: Binding<SettingsAppearance> = .constant(.dark),
         weightUnit: Binding<AthleteWeightUnit> = .constant(.kg),
         onOpen: @escaping (SettingsDestination) -> Void = { _ in },
         onReinstall: @escaping () -> Void = {},
         onOpenSystemSettings: @escaping () -> Void = {}) {
        self.state = state
        self._appearance = appearance
        self._weightUnit = weightUnit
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
        .navigationTitle("Settings")
    }

    // MARK: Sections

    private var noBackupBanner: some View {
        Section {
            Button { onOpen(.backup) } label: {
                Label {
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        Text("No backup set up").font(.headline)
                        Text("Deleting the app deletes all data. Choose a folder in the Files app.")
                            .font(.subheadline)
                    }
                } icon: { Image(systemName: "exclamationmark.triangle.fill") }
                .foregroundStyle(RW.Palette.caution)
            }
            .listRowBackground(RW.Palette.cautionSoft)
            .accessibilityHint("Opens Backup")
        }
    }

    private var athleteSection: some View {
        Section("Athlete") {
            row(String(localized: "Profile and HR Zones"), detail: state.restingHRSummary, symbol: "heart.fill", .profileZones)
            row(String(localized: "Reference Pace"), detail: state.referencePace, symbol: "speedometer", .referencePace)
            Picker(selection: $weightUnit) {
                ForEach(AthleteWeightUnit.allCases) { Text($0.title).tag($0) }
            } label: {
                Label("Weight unit", systemImage: "scalemass.fill")
            }
            .foregroundStyle(RW.Palette.ink)
        }
    }

    private var equipmentSection: some View {
        Section("Equipment") {
            row(String(localized: "Rower"), detail: state.rowerName ?? String(localized: "No Rower paired"), symbol: "figure.rower", .rower)
            row(String(localized: "Apple Watch"), detail: state.watchStatus.label, symbol: "applewatch", .watch)
        }
    }

    private var trainingSection: some View {
        Section("Workout") {
            row(String(localized: "Voice Cues"), detail: state.voiceCuesOn ? String(localized: "Enabled") : String(localized: "Disabled"),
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
            .accessibilityHint("Shows the permission status")
            if state.health == .denied || state.health == .partial {
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    Text("Without full access, the Workout is not saved to Apple Health and does not use HR from the Watch.")
                        .font(.footnote).foregroundStyle(RW.Palette.ink2)
                    Button("Open iOS Settings", action: onOpenSystemSettings)
                        .font(.footnote.weight(.semibold))
                        .frame(minHeight: RW.Size.tap, alignment: .leading)
                }
            }
            row(String(localized: "Calendar and times"), detail: state.calendarSummary, symbol: "calendar", .calendar)
        } header: { Text("Integrations") }
    }

    private var dataSection: some View {
        Section("Data") {
            row(String(localized: "Backup"), detail: state.backupLastDate.map { String(localized: "Last: \($0)") } ?? String(localized: "Not set up"),
                symbol: "externaldrive.fill", .backup,
                detailColor: state.backupLastDate == nil ? RW.Palette.caution : RW.Palette.ink2)
            row(String(localized: "Export and import"), detail: nil, symbol: "square.and.arrow.up", .exportImport)
        }
    }

    private var appearanceSection: some View {
        Section("Appearance") {
            Picker("Theme", selection: $appearance) {
                ForEach(SettingsAppearance.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        }
    }

    private var aboutSection: some View {
        Section {
            LabeledContent("Version", value: state.version)
            LabeledContent("Expires in", value: expiryText)
                .foregroundStyle(expiryColor)
                .accessibilityElement(children: .combine)
            Button(action: onReinstall) {
                Label("Reinstall from Xcode", systemImage: "arrow.triangle.2.circlepath")
                    .frame(minHeight: RW.Size.tap, alignment: .leading)
            }
        } header: { Text("About") } footer: {
            Text("With a free Apple account, the app expires every 7 days and must be reinstalled from Xcode.")
        }
    }

    // MARK: Helpers

    private var expiryText: String {
        switch state.daysUntilExpiry {
        case ...0: String(localized: "Expired")
        default: String(localized: "\(state.daysUntilExpiry) days")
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
