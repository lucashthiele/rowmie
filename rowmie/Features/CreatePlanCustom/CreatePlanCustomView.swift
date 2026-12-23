import SwiftUI

/// Screen 10. Create Plan — Custom. Builds a Plan from scratch, week by week.
struct CreatePlanCustomView: View {
    @State private var vm: CreatePlanCustomViewModel
    @FocusState private var fieldFocused: Bool
    var onClose: () -> Void = {}
    var onFinish: () -> Void = {}
    /// Opens the Session Editor (screen 11).
    var onEditSession: (CreatePlanCustomSession) -> Void = { _ in }

    init(hasPlanActive: Bool = false, paceReferenceSeconds: Int? = nil, simulateError: Bool = false,
         onCreate: @escaping (CreatePlanCustomViewModel) -> Void = { _ in },
         onClose: @escaping () -> Void = {}, onFinish: @escaping () -> Void = {},
         onEditSession: @escaping (CreatePlanCustomSession) -> Void = { _ in }) {
        let model = CreatePlanCustomViewModel(
            hasPlanActive: hasPlanActive, paceReferenceSeconds: paceReferenceSeconds, simulateError: simulateError)
        model.onCreate = onCreate
        _vm = State(initialValue: model)
        self.onClose = onClose
        self.onFinish = onFinish
        self.onEditSession = onEditSession
    }

    fileprivate init(vm: CreatePlanCustomViewModel) { _vm = State(initialValue: vm) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: RW.Space.s6) {
                        identification
                        duration
                        weeksSection
                        testSection
                    }
                    .padding(.horizontal, RW.Space.s4)
                    .padding(.vertical, RW.Space.s6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
                footer
            }
            .background(RW.Palette.bg.ignoresSafeArea())
            .navigationTitle("Custom Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Close", action: onClose) }
            }
            .confirmationDialog("End the active Plan?", isPresented: $vm.showConfirmationEnd, titleVisibility: .visible) {
                Button("End and create Plan", role: .destructive) { save() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("There is only one active Plan at a time. The current Plan moves to Ended Plans.")
            }
        }
        .tint(RW.Palette.accent)
    }

    // MARK: Sections

    private var identification: some View {
        CreatePlanCustomSection(title: String(localized: "Name and goal")) {
            VStack(spacing: 0) {
                TextField("Plan name", text: $vm.name)
                    .focused($fieldFocused)
                    .textInputAutocapitalization(.sentences)
                    .font(.body)
                    .frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                TextField("Goal (optional)", text: $vm.goal, axis: .vertical)
                    .focused($fieldFocused)
                    .font(.body)
                    .lineLimit(1...3)
                    .frame(minHeight: RW.Size.tap)
            }
            .rwCard()
            if vm.triedSave && !vm.nameValid {
                Text("Give the Plan a name.").font(.footnote).foregroundStyle(RW.Palette.danger)
            }
        }
    }

    private var duration: some View {
        CreatePlanCustomSection(title: String(localized: "Duration")) {
            VStack(spacing: 0) {
                Stepper(value: Binding(get: { vm.weeks.count }, set: { vm.definirWeeks($0) }),
                        in: 1...CreatePlanCustomViewModel.limitWeeks) {
                    Text("\(vm.weeks.count) weeks")
                        .font(.body)
                }
                .frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                DatePicker("Start", selection: $vm.start, displayedComponents: .date)
                    .frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                HStack {
                    Text("Ends on").foregroundStyle(RW.Palette.ink2)
                    Spacer()
                    Text(RWFormat.shortDateYear(vm.end))
                        .foregroundStyle(RW.Palette.ink)
                }
                .font(.body)
                .frame(minHeight: RW.Size.tap)
                .accessibilityElement(children: .combine)
            }
            .rwCard()
        }
    }

    private var weeksSection: some View {
        CreatePlanCustomSection(title: String(localized: "Weeks")) {
            if !vm.hasSession {
                CreatePlanCustomNotice(tone: .info, symbol: "calendar.badge.plus",
                    text: String(localized: "Start by adding a Session on a weekday. Then build its Blocks in the Session Editor."))
            }
            ForEach(Array(vm.weeks.enumerated()), id: \.element.id) { i, week in
                CreatePlanCustomWeekCard(
                    number: i + 1, week: week, daysFree: vm.daysFree(week),
                    canDuplicate: vm.weeks.count < CreatePlanCustomViewModel.limitWeeks,
                    canRemove: vm.weeks.count > 1,
                    onAdd: { vm.addSession(week: week.id, day: $0) },
                    onEdit: onEditSession,
                    onCopy: { vm.copySession($0, week: week.id, forDay: $1) },
                    onDelete: { vm.deleteSession($0, week: week.id) },
                    onDuplicate: { vm.duplicateWeek(week.id) },
                    onClear: { vm.clearWeek(week.id) },
                    onRemove: { vm.removeWeek(week.id) })
            }
            if vm.triedSave && !vm.hasSession {
                Text("Add at least one Session.").font(.footnote).foregroundStyle(RW.Palette.danger)
            }
        }
    }

    private var testSection: some View {
        CreatePlanCustomSection(title: String(localized: "Reference Pace")) {
            if vm.testRequired {
                CreatePlanCustomNotice(tone: .info, symbol: "stopwatch",
                    text: String(localized: "You do not have a Reference Pace yet. The Plan starts with a required 2000 m Test Session."))
            } else {
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    Toggle(isOn: $vm.includeTest) {
                        VStack(alignment: .leading, spacing: RW.Space.s1) {
                            Text("Start with a Test Session").font(.body)
                            Text("Current Reference Pace: \(vm.paceText ?? "")")
                                .font(.subheadline).foregroundStyle(RW.Palette.ink2)
                        }
                    }
                    .frame(minHeight: RW.Size.tap)
                }
                .rwCard()
            }
        }
    }

    private var footer: some View {
        VStack(spacing: RW.Space.s3) {
            if case .error(let msg) = vm.state {
                CreatePlanCustomNotice(tone: .danger, symbol: "exclamationmark.triangle", text: msg)
            }
            if vm.hasPlanActive {
                Text("Saving a Plan ends the active one.")
                    .font(.footnote).foregroundStyle(RW.Palette.ink2)
            }
            Button {
                fieldFocused = false
                if vm.hasPlanActive && vm.canSave { vm.showConfirmationEnd = true } else { save() }
            } label: {
                HStack(spacing: RW.Space.s2) {
                    if vm.state == .saving { ProgressView() }
                    Text(vm.state == .saving ? String(localized: "Saving…") : (vm.state == .editing ? String(localized: "Save Plan") : String(localized: "Try again")))
                        .fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity, minHeight: RW.Size.control - 20)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.extraLarge)
            .buttonBorderShape(.capsule)
            .disabled(vm.state == .saving)
        }
        .padding(.horizontal, RW.Space.s4)
        .padding(.vertical, RW.Space.s4)
        .background(RW.Palette.bg)
    }

    private func save() {
        Task { await vm.save(onFinish: onFinish) }
    }
}

#Preview("Dark — empty") {
    CreatePlanCustomView().preferredColorScheme(.dark)
}

#Preview("Light — filled, active Plan") {
    CreatePlanCustomView(vm: .mock()).preferredColorScheme(.light)
}

#Preview("Dark — save error, large Dynamic Type") {
    CreatePlanCustomView(vm: {
        let v = CreatePlanCustomViewModel.mock()
        v.state = .error("Could not save the Plan. Your data is still here — try again.")
        return v
    }())
    .preferredColorScheme(.dark)
    .dynamicTypeSize(.accessibility2)
}
