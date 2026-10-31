import SwiftUI

struct ProfileHRZonesView: View {
    var state: ProfileHRZonesState = ProfileHRZonesMock.health
    var onOpenHealthSettings: () -> Void = {}
    var onSave: (ProfileHRZonesProfile) -> Void = { _ in }

    @State private var profile: ProfileHRZonesProfile
    @State private var healthStatus: ProfileHRZonesHealthStatus
    @State private var editing: ProfileHRZonesField?
    private let original: ProfileHRZonesProfile

    init(state: ProfileHRZonesState = ProfileHRZonesMock.health,
         onOpenHealthSettings: @escaping () -> Void = {},
         onSave: @escaping (ProfileHRZonesProfile) -> Void = { _ in }) {
        self.state = state
        self.onOpenHealthSettings = onOpenHealthSettings
        self.onSave = onSave
        guard case .ready(let h, let p) = state else { fatalError() }
        _profile = State(initialValue: p)
        _healthStatus = State(initialValue: h)
        original = p
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s5) {
                if healthStatus == .denied { deniedBanner }
                valuesSection
                zonesSection
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.top, RW.Space.s2)
            .padding(.bottom, RW.Space.s6)
        }
        .background(RW.Palette.bg)
        .navigationTitle("Perfil e Zonas de FC")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Salvar") { onSave(profile) }
                    .disabled(profile == original || profile.validationMessage != nil)
            }
        }
        .sheet(item: $editing) { field in
            ProfileHRZonesEditSheet(field: field, profile: $profile, healthAvailable: healthStatus == .authorized)
                .presentationDetents([.medium])
        }
    }

    // MARK: Banner

    private var deniedBanner: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Label("Apple Health sem permissão", systemImage: "heart.slash")
                .font(.headline).foregroundStyle(RW.Palette.caution)
            Text("Não conseguimos ler sua FC de repouso, FC máxima e peso. Informe os valores manualmente ou libere o acesso nos Ajustes.")
                .font(.subheadline).foregroundStyle(RW.Palette.ink2)
            Button("Abrir Ajustes do Health", action: onOpenHealthSettings)
                .buttonStyle(.bordered).frame(minHeight: RW.Size.tap)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .background(RW.Palette.cautionSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
    }

    // MARK: Values

    private var valuesSection: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text("Atleta").metricLabel().accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                row(.resting, value: profile.restingHR.map { "\($0) bpm" }, source: profile.restingSource)
                Divider().overlay(RW.Palette.separator)
                if profile.maxMode == .heartRate {
                    row(.max, value: profile.maxHR.map { "\($0) bpm" }, source: profile.maxSource)
                } else {
                    row(.age, value: profile.age.map { "\($0) anos" }, source: .manual,
                        footnote: profile.effectiveMaxHR.map { "FC máxima estimada: \($0) bpm" })
                }
                Divider().overlay(RW.Palette.separator)
                row(.weight, value: profile.weightKg.map { String(format: "%.1f kg", $0).replacingOccurrences(of: ".", with: ",") },
                    source: profile.weightSource)
            }
            .padding(.horizontal, RW.Space.s4)
            .background(RW.Palette.surface, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
            if let msg = profile.validationMessage, healthStatus != .loading {
                Label(msg, systemImage: "exclamationmark.circle")
                    .font(.footnote).foregroundStyle(RW.Palette.danger)
                    .padding(.top, RW.Space.s1)
            }
        }
    }

    private func row(_ field: ProfileHRZonesField, value: String?, source: ProfileHRZonesSource,
                     footnote: String? = nil) -> some View {
        Button { editing = field } label: {
            HStack(spacing: RW.Space.s3) {
                VStack(alignment: .leading, spacing: RW.Space.s1) {
                    Text(field.title).font(.body).foregroundStyle(RW.Palette.ink)
                    sourceTag(source)
                    if let footnote { Text(footnote).font(.caption).foregroundStyle(RW.Palette.ink2) }
                }
                Spacer(minLength: RW.Space.s2)
                if healthStatus == .loading {
                    ProgressView()
                } else {
                    Text(value ?? "Não informado")
                        .font(.body.monospacedDigit())
                        .foregroundStyle(value == nil ? RW.Palette.ink3 : RW.Palette.ink)
                }
                Image(systemName: "chevron.right").font(.footnote.weight(.semibold))
                    .foregroundStyle(RW.Palette.ink3).accessibilityHidden(true)
            }
            .padding(.vertical, RW.Space.s3)
            .frame(minHeight: RW.Size.tap)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(field.title)
        .accessibilityValue("\(value ?? "Não informado"), \(source.accessibilityText)")
        .accessibilityHint("Toque para editar")
    }

    @ViewBuilder private func sourceTag(_ source: ProfileHRZonesSource) -> some View {
        if source != .missing {
            Label(source.title, systemImage: source.icon)
                .font(.caption).foregroundStyle(source == .health ? RW.Palette.lake : RW.Palette.ink2)
        }
    }

    // MARK: Zones

    private var zonesSection: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text("Zonas de FC").metricLabel().accessibilityAddTraits(.isHeader)
            let zones = profile.zones
            if zones.isEmpty {
                Text("As Zonas de FC aparecem aqui assim que a FC de repouso e a FC máxima estiverem válidas.")
                    .font(.subheadline).foregroundStyle(RW.Palette.ink2)
                    .frame(maxWidth: .infinity, alignment: .leading).rwCard()
            } else {
                VStack(spacing: 0) {
                    ForEach(zones) { z in
                        zoneRow(z)
                        if z.n < 5 { Divider().overlay(RW.Palette.separator) }
                    }
                }
                .padding(.horizontal, RW.Space.s4)
                .background(RW.Palette.surface, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
                Text("Calculadas pela reserva de FC (FC máxima − FC de repouso).")
                    .font(.footnote).foregroundStyle(RW.Palette.ink3)
            }
        }
    }

    private func zoneRow(_ z: ProfileHRZonesZone) -> some View {
        HStack(spacing: RW.Space.s3) {
            RoundedRectangle(cornerRadius: 3).fill(z.color).frame(width: 6, height: 32)
            VStack(alignment: .leading, spacing: 0) {
                Text("Z\(z.n)").font(.headline).foregroundStyle(RW.Palette.ink)
                Text(z.label).font(.caption).foregroundStyle(RW.Palette.ink2)
            }
            Spacer(minLength: RW.Space.s2)
            Text(z.range).font(.body.monospacedDigit()).foregroundStyle(RW.Palette.ink)
        }
        .padding(.vertical, RW.Space.s3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Zona \(z.n), \(z.label)")
        .accessibilityValue("de \(z.low) a \(z.high) batimentos por minuto")
    }
}

// MARK: - Fields and editing

enum ProfileHRZonesField: String, Identifiable {
    case resting, max, age, weight
    var id: String { rawValue }
    var title: String {
        switch self {
        case .resting: "FC de repouso"
        case .max: "FC máxima"
        case .age: "Idade"
        case .weight: "Peso"
        }
    }
    var unit: String {
        switch self {
        case .resting, .max: "bpm"
        case .age: "anos"
        case .weight: "kg"
        }
    }
}

extension ProfileHRZonesSource {
    var title: String {
        switch self { case .health: "Apple Health"; case .manual: "Manual"; case .missing: "" }
    }
    var icon: String {
        switch self { case .health: "heart.fill"; case .manual: "pencil"; case .missing: "questionmark" }
    }
    var accessibilityText: String {
        switch self { case .health: "do Apple Health"; case .manual: "informado manualmente"; case .missing: "sem origem" }
    }
}

struct ProfileHRZonesEditSheet: View {
    let field: ProfileHRZonesField
    @Binding var profile: ProfileHRZonesProfile
    let healthAvailable: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            Form {
                if field == .max || field == .age {
                    Picker("Calcular a partir de", selection: $profile.maxMode) {
                        ForEach(ProfileHRZonesMaxMode.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: profile.maxMode) { _, _ in text = "" }
                }
                Section {
                    HStack {
                        TextField(field.title, text: $text)
                            .keyboardType(field == .weight ? .decimalPad : .numberPad)
                            .focused($focused)
                            .font(.title2.monospacedDigit())
                        Text(currentUnit).foregroundStyle(RW.Palette.ink2)
                    }
                    .frame(minHeight: RW.Size.tap)
                } footer: {
                    if healthAvailable {
                        Button("Usar valor do Apple Health", action: restoreHealth)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle(field.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("OK", action: commit).disabled(parsed == nil) }
            }
            .onAppear { text = initialText; focused = true }
        }
    }

    private var effectiveField: ProfileHRZonesField {
        switch field {
        case .max, .age: profile.maxMode == .age ? .age : .max
        default: field
        }
    }
    private var currentUnit: String { effectiveField.unit }
    private var parsed: Double? { Double(text.replacingOccurrences(of: ",", with: ".")) }

    private var initialText: String {
        switch effectiveField {
        case .resting: profile.restingHR.map(String.init) ?? ""
        case .max: profile.maxHR.map(String.init) ?? ""
        case .age: profile.age.map(String.init) ?? ""
        case .weight: profile.weightKg.map { String(format: "%.1f", $0).replacingOccurrences(of: ".", with: ",") } ?? ""
        }
    }

    private func commit() {
        guard let v = parsed else { return }
        switch effectiveField {
        case .resting: profile.restingHR = Int(v); profile.restingSource = .manual
        case .max: profile.maxHR = Int(v); profile.maxSource = .manual
        case .age: profile.age = Int(v)
        case .weight: profile.weightKg = v; profile.weightSource = .manual
        }
        dismiss()
    }

    /// Mock: in the real app, re-reads the value from HealthKit.
    private func restoreHealth() {
        switch effectiveField {
        case .resting: profile.restingSource = .health
        case .max: profile.maxSource = .health
        case .weight: profile.weightSource = .health
        case .age: break
        }
        dismiss()
    }
}

// MARK: - Previews

#Preview("Dark") {
    NavigationStack { ProfileHRZonesView() }.preferredColorScheme(.dark)
}
#Preview("Light") {
    NavigationStack { ProfileHRZonesView(state: ProfileHRZonesMock.manual) }.preferredColorScheme(.light)
}
#Preview("No permission") {
    NavigationStack { ProfileHRZonesView(state: ProfileHRZonesMock.denied) }.preferredColorScheme(.dark)
}
#Preview("Loading · Dynamic Type") {
    NavigationStack { ProfileHRZonesView(state: ProfileHRZonesMock.loading) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility2)
}
