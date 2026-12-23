import SwiftUI

struct ProfileHRZonesView: View {
    var state: ProfileHRZonesState = ProfileHRZonesMock.health
    var weightUnit: AthleteWeightUnit = .kg
    var onOpenHealthSettings: () -> Void = {}
    var onSave: (ProfileHRZonesProfile) -> Void = { _ in }

    @State private var profile: ProfileHRZonesProfile
    @State private var healthStatus: ProfileHRZonesHealthStatus
    @State private var editing: ProfileHRZonesField?
    private let original: ProfileHRZonesProfile

    init(state: ProfileHRZonesState = ProfileHRZonesMock.health,
         weightUnit: AthleteWeightUnit = .kg,
         onOpenHealthSettings: @escaping () -> Void = {},
         onSave: @escaping (ProfileHRZonesProfile) -> Void = { _ in }) {
        self.state = state
        self.weightUnit = weightUnit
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
        .navigationTitle("Profile and HR Zones")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { onSave(profile) }
                    .disabled(profile == original || profile.validationMessage != nil)
            }
        }
        .sheet(item: $editing) { field in
            ProfileHRZonesEditSheet(field: field, profile: $profile, weightUnit: weightUnit, healthAvailable: healthStatus == .authorized)
                .presentationDetents([.medium])
        }
    }

    // MARK: Banner

    private var deniedBanner: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Label("No Apple Health permission", systemImage: "heart.slash")
                .font(.headline).foregroundStyle(RW.Palette.caution)
            Text("We could not read your resting HR, max HR and weight. Enter the values manually or allow access in Settings.")
                .font(.subheadline).foregroundStyle(RW.Palette.ink2)
            Button("Open Health settings", action: onOpenHealthSettings)
                .buttonStyle(.bordered).frame(minHeight: RW.Size.tap)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .background(RW.Palette.cautionSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
    }

    // MARK: Values

    private var valuesSection: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text("Athlete").metricLabel().accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                row(.resting, value: profile.restingHR.map { "\($0) bpm" }, source: profile.restingSource)
                Divider().overlay(RW.Palette.separator)
                if profile.maxMode == .heartRate {
                    row(.max, value: profile.maxHR.map { "\($0) bpm" }, source: profile.maxSource)
                } else {
                    row(.age, value: profile.age.map { String(localized: "\($0) years") }, source: .manual,
                        footnote: profile.effectiveMaxHR.map { String(localized: "Estimated max HR: \($0) bpm") })
                }
                Divider().overlay(RW.Palette.separator)
                row(.weight, value: profile.weightKg.map(weightUnit.text(kg:)),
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
                    Text(value ?? String(localized: "Not entered"))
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
        .accessibilityValue("\(value ?? String(localized: "Not entered")), \(source.accessibilityText)")
        .accessibilityHint("Tap to edit")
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
            Text("Heart Rate Zones").metricLabel().accessibilityAddTraits(.isHeader)
            let zones = profile.zones
            if zones.isEmpty {
                Text("Your Heart Rate Zones show up here once resting HR and max HR are valid.")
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
                Text("Calculated from the HR reserve (max HR − resting HR).")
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
        .accessibilityLabel("Zone \(z.n), \(z.label)")
        .accessibilityValue("from \(z.low) to \(z.high) beats per minute")
    }
}

// MARK: - Fields and editing

enum ProfileHRZonesField: String, Identifiable {
    case resting, max, age, weight
    var id: String { rawValue }
    var title: String {
        switch self {
        case .resting: String(localized: "Resting HR")
        case .max: String(localized: "Max HR")
        case .age: String(localized: "Age")
        case .weight: String(localized: "Weight")
        }
    }
    func unit(weight: AthleteWeightUnit) -> String {
        switch self {
        case .resting, .max: "bpm"
        case .age: String(localized: "years")
        case .weight: weight.symbol
        }
    }
}

extension ProfileHRZonesSource {
    var title: String {
        switch self { case .health: String(localized: "Apple Health"); case .manual: String(localized: "Manual"); case .missing: "" }
    }
    var icon: String {
        switch self { case .health: "heart.fill"; case .manual: "pencil"; case .missing: "questionmark" }
    }
    var accessibilityText: String {
        switch self { case .health: String(localized: "from Apple Health"); case .manual: String(localized: "entered manually"); case .missing: String(localized: "no source") }
    }
}

struct ProfileHRZonesEditSheet: View {
    let field: ProfileHRZonesField
    @Binding var profile: ProfileHRZonesProfile
    let weightUnit: AthleteWeightUnit
    let healthAvailable: Bool
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var focused: Bool

    var body: some View {
        NavigationStack {
            Form {
                if field == .max || field == .age {
                    Picker("Calculate from", selection: $profile.maxMode) {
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
                        Button("Use the Apple Health value", action: restoreHealth)
                            .font(.footnote)
                    }
                }
            }
            .navigationTitle(field.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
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
    private var currentUnit: String { effectiveField.unit(weight: weightUnit) }
    private var parsed: Double? { RWFormat.parseDecimal(text) }

    private var initialText: String {
        switch effectiveField {
        case .resting: profile.restingHR.map(String.init) ?? ""
        case .max: profile.maxHR.map(String.init) ?? ""
        case .age: profile.age.map(String.init) ?? ""
        case .weight: profile.weightKg.map(weightUnit.value(kg:)) ?? ""
        }
    }

    private func commit() {
        guard let v = parsed else { return }
        switch effectiveField {
        case .resting: profile.restingHR = Int(v); profile.restingSource = .manual
        case .max: profile.maxHR = Int(v); profile.maxSource = .manual
        case .age: profile.age = Int(v)
        case .weight: profile.weightKg = weightUnit.kg(typed: text); profile.weightSource = .manual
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
