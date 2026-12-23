import SwiftUI

// MARK: 1. Choose template
struct CreatePlanCatalogTemplateStep: View {
    @Bindable var vm: CreatePlanCatalogViewModel

    var body: some View {
        CreatePlanCatalogStepLayout {
            CreatePlanCatalogHeader(step: .template, title: String(localized: "Pick a template"),
                                        subtitle: String(localized: "The Plan is built from a Plan Template in the catalog."))
            if vm.hasPlanActive {
                CreatePlanCatalogNotice(tone: .caution, symbol: "exclamationmark.triangle",
                                        text: String(localized: "You already have an active Plan. Creating a new one ends it."))
            }
            VStack(spacing: RW.Space.s3) {
                ForEach(CreatePlanCatalogTemplate.catalog) { m in
                    CreatePlanCatalogTemplateCard(template: m, selected: vm.template?.id == m.id) {
                        withAnimation(.smooth) { vm.choose(m) }
                    }
                }
            }
        } footer: {
            CreatePlanCatalogPrimaryButton(title: String(localized: "Continue"), disabled: !vm.next(from: .template)) { vm.advance(.template) }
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
                Text("Typical Session: \(template.sessionTypical)").font(.footnote).foregroundStyle(RW.Palette.ink2)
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
        .accessibilityLabel("\(template.name), \(template.goal), \(template.weeks) weeks. Typical Session: \(template.sessionTypical)")
        .accessibilityHint(selected ? String(localized: "Selected") : String(localized: "Tap to see the description and select"))
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }
}

// MARK: 2. Frequency and days
struct CreatePlanCatalogFrequencyStep: View {
    @Bindable var vm: CreatePlanCatalogViewModel

    var body: some View {
        CreatePlanCatalogStepLayout {
            CreatePlanCatalogHeader(step: .frequency, title: String(localized: "How many days a week?"),
                                        subtitle: String(localized: "Choose how often and on which days you usually row."))
            Picker("Weekly frequency", selection: Binding(get: { vm.frequency }, set: vm.changeFrequency)) {
                ForEach(vm.template?.frequencies ?? [3], id: \.self) { Text("\($0) days").tag($0) }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: RW.Space.s3) {
                Text("Weekdays").metricLabel()
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: RW.Space.s2)], spacing: RW.Space.s2) {
                    ForEach(RWFormat.weekdays, id: \.self) { d in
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
                Text(vm.daysComplete ? String(localized: "\(vm.frequency) days selected.") : String(localized: "Select \(vm.frequency) days (\(vm.days.count) of \(vm.frequency))."))
                    .font(.footnote).foregroundStyle(vm.daysComplete ? RW.Palette.ink2 : RW.Palette.caution)
            }
        } footer: {
            CreatePlanCatalogPrimaryButton(title: String(localized: "Continue"), disabled: !vm.next(from: .frequency)) { vm.advance(.frequency) }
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
            CreatePlanCatalogHeader(step: .dates, title: race ? String(localized: "When is the race?") : String(localized: "When do you start?"),
                                        subtitle: race ? String(localized: "Rowmie works out the start so you get there prepared.") : String(localized: "Rowmie works out the end from the start."))
            DatePicker(race ? String(localized: "Race date") : String(localized: "Start date"), selection: $vm.date, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .environment(\.locale, RWFormat.locale)
                .tint(RW.Palette.accent)
                .rwCard()
            if let error = vm.errorDates {
                CreatePlanCatalogNotice(tone: .danger, symbol: "exclamationmark.circle", text: error)
            } else {
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    Text("Resulting duration").metricLabel()
                    Text("\(vm.template?.weeks ?? 0) weeks").metricMD().foregroundStyle(RW.Palette.ink)
                    Text("From \(CreatePlanCatalogFormat.date(vm.start)) to \(CreatePlanCatalogFormat.date(vm.end)).")
                        .font(.subheadline).foregroundStyle(RW.Palette.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .rwCard()
                .accessibilityElement(children: .combine)
            }
        } footer: {
            CreatePlanCatalogPrimaryButton(title: String(localized: "Continue"), disabled: !vm.next(from: .dates)) { vm.advance(.dates) }
        }
        .navigationTitle(CreatePlanCatalogStep.dates.title)
    }
}

// MARK: 4. Reference Pace
struct CreatePlanCatalogPaceStep: View {
    @Bindable var vm: CreatePlanCatalogViewModel

    var body: some View {
        CreatePlanCatalogStepLayout {
            CreatePlanCatalogHeader(step: .pace, title: String(localized: "Reference Pace"),
                                        subtitle: String(localized: "Every Block’s Targets are relative to it."))
            if let pace = vm.paceReferenceSeconds {
                VStack(alignment: .leading, spacing: RW.Space.s3) {
                    Label("Current Reference Pace", systemImage: "stopwatch").metricLabel().foregroundStyle(RW.Palette.lake)
                    Text(CreatePlanCatalogFormat.pace(pace)).metricLG().foregroundStyle(RW.Palette.ink)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .rwCard()
                .accessibilityElement(children: .combine)
                Toggle(isOn: $vm.includeSessionTest) {
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        Text("Start with a Test Session").font(.body).foregroundStyle(RW.Palette.ink)
                        Text("Turn off to use the pace above from the first Session.").font(.footnote).foregroundStyle(RW.Palette.ink2)
                    }
                }
                .tint(RW.Palette.accent)
                .rwCard()
            } else {
                CreatePlanCatalogNotice(tone: .info, symbol: "stopwatch",
                                        text: String(localized: "You do not have a Reference Pace yet. The Plan starts with the Test Session, which is required."))
                Toggle(isOn: $vm.paceManual) {
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        Text("Enter the pace manually").font(.body).foregroundStyle(RW.Palette.ink)
                        Text("Skips the initial Test Session.").font(.footnote).foregroundStyle(RW.Palette.ink2)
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
            CreatePlanCatalogPrimaryButton(title: String(localized: "Continue"), disabled: !vm.next(from: .pace)) { vm.advance(.pace) }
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
                                        subtitle: String(localized: "\(m.weeks) weeks, \(vm.frequency) days a week, from \(CreatePlanCatalogFormat.date(vm.start)) to \(CreatePlanCatalogFormat.date(vm.end))."))
            CreatePlanCatalogWeeks(phases: m.phases)
            CreatePlanCatalogPrimeiraWeek(vm: vm, template: m)
            if vm.hasPlanActive {
                CreatePlanCatalogNotice(tone: .caution, symbol: "exclamationmark.triangle",
                                        text: String(localized: "Creating this Plan ends your current active Plan. Sessions already completed stay in the history."))
            }
            if case .failed(let msg) = vm.creation {
                CreatePlanCatalogNotice(tone: .danger, symbol: "xmark.octagon", text: msg)
            }
        } footer: {
            CreatePlanCatalogPrimaryButton(title: String(localized: "Create Plan"), loading: vm.creation == .creating) { vm.create(onFinish: onFinish) }
        }
        .navigationTitle(CreatePlanCatalogStep.previa.title)
        .confirmationDialog("End the active Plan?", isPresented: $vm.confirmingEnd, titleVisibility: .visible) {
            Button("End and create Plan", role: .destructive) { vm.confirmCreation(onFinish: onFinish) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Only one Plan is active at a time. The current one moves to Ended Plans.")
        }
    }
}

struct CreatePlanCatalogWeeks: View {
    let phases: [CreatePlanCatalogPhase]

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Weeks per phase").metricLabel()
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
                        Text("\(f.name) · \(n) weeks").font(.footnote).foregroundStyle(RW.Palette.ink2)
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
            Text("First week").metricLabel()
            ForEach(Array(vm.daysSorted.enumerated()), id: \.element) { i, d in
                let test = i == 0 && vm.startsWithSessionTest
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    HStack {
                        Text(RWFormat.capitalizedFirst(CreatePlanCatalogFormat.dayLongo(d))).font(.headline).foregroundStyle(RW.Palette.ink)
                        Spacer()
                        if test {
                            Label("Test Session", systemImage: "stopwatch").font(.footnote.weight(.semibold)).foregroundStyle(RW.Palette.lake)
                        }
                    }
                    if test {
                        CreatePlanCatalogProfile(blocks: [.init(kind: .warmup, minutes: 10), .init(kind: .work, minutes: 8), .init(kind: .cooldown, minutes: 5)])
                        Text("2000 m at maximum effort").font(.footnote).foregroundStyle(RW.Palette.ink2)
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
            CreatePlanCatalogHeader(step: .calendar, title: String(localized: "Plan created"),
                                        subtitle: String(localized: "Want to see your Sessions in your calendar?"))
            HStack(alignment: .top, spacing: RW.Space.s3) {
                Image(systemName: "calendar.badge.clock").font(.title2).foregroundStyle(RW.Palette.accent).accessibilityHidden(true)
                Text("Rowmie creates an event for each Session in the “Rowmie” calendar. You can delete the calendar at any time.")
                    .font(.body).foregroundStyle(RW.Palette.ink)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rwCard()
            .accessibilityElement(children: .combine)
        } footer: {
            CreatePlanCatalogPrimaryButton(title: String(localized: "Create events"), symbol: "calendar.badge.clock", action: onFinish)
            CreatePlanCatalogSecondaryButton(title: String(localized: "Not now"), action: onFinish)
        }
        .navigationTitle(CreatePlanCatalogStep.calendar.title)
        .navigationBarBackButtonHidden()
    }
}
