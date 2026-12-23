import SwiftUI

/// Plan Editor (push from the Plan menu). Edits name/goal, weeks and Sessions of the active Plan.
struct PlanEditorView: View {
    @State private var vm: PlanEditorViewModel
    @FocusState private var focused: Bool
    var onEditSession: (PlanEditorSession) -> Void = { _ in }
    var onSaved: () -> Void = {}

    init(viewModel: PlanEditorViewModel? = nil,
         onEditSession: @escaping (PlanEditorSession) -> Void = { _ in },
         onSaved: @escaping () -> Void = {}) {
        _vm = State(initialValue: viewModel ?? .mock)
        self.onEditSession = onEditSession
        self.onSaved = onSaved
    }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: RW.Space.s5) {
                    if vm.hasDoneSessions {
                        PlanEditorNotice(symbol: "lock.fill", tone: RW.Palette.info, background: RW.Palette.infoSoft,
                            text: String(localized: "This Plan has completed Sessions. Their Targets are frozen and only the text can be edited."))
                    }
                    identification
                    ForEach(Array(vm.weeks.enumerated()), id: \.element.id) { i, week in
                        weekCard(number: i + 1, week: week)
                    }
                    Button { vm.addWeek() } label: {
                        Label("Add week", systemImage: "plus")
                            .frame(maxWidth: .infinity, minHeight: RW.Size.tap)
                    }
                    .buttonStyle(.bordered)
                    .disabled(vm.weeks.count >= PlanEditorViewModel.weeksLimit)
                }
                .padding(.horizontal, RW.Space.s4)
                .padding(.vertical, RW.Space.s4)
            }
            .scrollDismissesKeyboard(.interactively)
            footer
        }
        .background(RW.Palette.bg.ignoresSafeArea())
        .navigationTitle("Edit Plan")
        .navigationBarTitleDisplayMode(.inline)
        .tint(RW.Palette.accent)
        .onAppear { vm.onSaved = onSaved }
    }

    // MARK: Sections

    private var identification: some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            Text("Name and goal").metricLabel()
            VStack(spacing: 0) {
                TextField("Plan name", text: $vm.name)
                    .focused($focused).frame(minHeight: RW.Size.tap)
                Divider().overlay(RW.Palette.separator)
                TextField("Goal (optional)", text: $vm.goal, axis: .vertical)
                    .focused($focused).lineLimit(1...3).frame(minHeight: RW.Size.tap)
            }
            .rwCard()
            if vm.triedSave && !vm.nameValid {
                Text("Give the Plan a name.").font(.footnote).foregroundStyle(RW.Palette.danger)
            }
        }
    }

    private func weekCard(number: Int, week: PlanEditorWeek) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s2) {
            HStack {
                Text("Week \(number)").font(.headline).foregroundStyle(RW.Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Menu {
                    Button("Duplicate week", systemImage: "plus.square.on.square") { vm.duplicate(week: week.id) }
                        .disabled(vm.weeks.count >= PlanEditorViewModel.weeksLimit)
                    Button("Remove week", systemImage: "trash", role: .destructive) { vm.remove(week: week.id) }
                        .disabled(vm.weeks.count <= 1 || vm.isLocked(week: week))
                } label: {
                    Image(systemName: "ellipsis.circle").font(.title3)
                        .frame(minWidth: RW.Size.tap, minHeight: RW.Size.tap)
                }
                .accessibilityLabel("Options for week \(number)")
            }
            VStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { day in dayRow(week: week, day: day) }
            }
            .background(RW.Palette.surface, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        }
    }

    private func dayRow(week: PlanEditorWeek, day: Int) -> some View {
        let sessions = week.sessions.filter { $0.day == day }
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(PlanEditorDay.names[day]).font(.subheadline.weight(.semibold))
                    .foregroundStyle(RW.Palette.ink2)
                Spacer()
                Button { vm.addSession(week: week.id, day: day) } label: {
                    Image(systemName: "plus").frame(minWidth: RW.Size.tap, minHeight: RW.Size.tap)
                }
                .accessibilityLabel("Add a Session on \(PlanEditorDay.names[day])")
            }
            .padding(.leading, RW.Space.s4)
            ForEach(sessions) { s in
                PlanEditorSessionRow(
                    session: s,
                    onOpen: { onEditSession(s) },
                    onCopy: { vm.copy(session: s, week: week.id, toDay: (day + 1) % 7) },
                    onRemove: { vm.remove(session: s.id, week: week.id) })
            }
            if day < 6 { Divider().overlay(RW.Palette.separator).padding(.leading, RW.Space.s4) }
        }
    }

    // MARK: Footer

    private var footer: some View {
        VStack(spacing: RW.Space.s2) {
            if vm.saveState == .error {
                PlanEditorNotice(symbol: "exclamationmark.triangle.fill", tone: RW.Palette.danger,
                                 background: RW.Palette.dangerSoft,
                                 text: String(localized: "Could not save the Plan. Your changes are still here; try again."))
            }
            Button {
                focused = false
                Task { await vm.save() }
            } label: {
                HStack(spacing: RW.Space.s2) {
                    if vm.saveState == .saving { ProgressView().tint(RW.Palette.onAccent) }
                    Text(vm.saveState == .saving ? String(localized: "Saving…") : vm.saveState == .error ? String(localized: "Try again") : String(localized: "Save Plan"))
                        .font(.headline)
                }
                .frame(maxWidth: .infinity, minHeight: RW.Size.control)
                .foregroundStyle(RW.Palette.onAccent)
                .background(RW.Palette.accent, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
            }
            .disabled(!vm.canSave)
            .opacity(vm.canSave ? 1 : 0.6)
        }
        .padding(.horizontal, RW.Space.s4)
        .padding(.vertical, RW.Space.s3)
        .background(RW.Palette.bg)
    }
}

private struct PlanEditorNotice: View {
    let symbol: String
    let tone: Color
    let background: Color
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: symbol).foregroundStyle(tone).accessibilityHidden(true)
            Text(text).font(.footnote).foregroundStyle(RW.Palette.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(RW.Space.s3)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

private struct PlanEditorSessionRow: View {
    let session: PlanEditorSession
    let onOpen: () -> Void
    let onCopy: () -> Void
    let onRemove: () -> Void

    var body: some View {
        HStack(spacing: RW.Space.s2) {
            Button(action: onOpen) {
                HStack {
                    Text(session.name).font(.body).foregroundStyle(RW.Palette.ink)
                    Spacer(minLength: RW.Space.s2)
                    if session.done {
                        Label("Completed", systemImage: "checkmark.circle.fill")
                            .font(.footnote).foregroundStyle(RW.Palette.positive)
                    }
                    Image(systemName: "chevron.right").font(.footnote).foregroundStyle(RW.Palette.ink3)
                }
                .frame(minHeight: RW.Size.tap)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            Menu {
                Button("Copy to the next day", systemImage: "doc.on.doc", action: onCopy)
                Button("Remove Session", systemImage: "trash", role: .destructive, action: onRemove)
                    .disabled(session.done)
            } label: {
                Image(systemName: "ellipsis").frame(minWidth: RW.Size.tap, minHeight: RW.Size.tap)
            }
            .accessibilityLabel("Options for \(session.name)")
        }
        .padding(.leading, RW.Space.s4)
    }
}

#Preview("Dark") {
    NavigationStack { PlanEditorView() }.preferredColorScheme(.dark)
}
#Preview("Light, completed Sessions") {
    NavigationStack { PlanEditorView(viewModel: .mockWithDone) }.preferredColorScheme(.light)
}
#Preview("Dynamic Type XXXL") {
    NavigationStack { PlanEditorView(viewModel: .mockWithDone) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
#Preview("Saving") {
    NavigationStack { PlanEditorView(viewModel: PlanEditorViewModel(
        name: "Plan", goal: "", weeks: [PlanEditorWeek()], saveState: .saving)) }
        .preferredColorScheme(.dark)
}
#Preview("Erro") {
    NavigationStack { PlanEditorView(viewModel: PlanEditorViewModel(
        name: "Plan", goal: "", weeks: [PlanEditorWeek()], saveState: .error)) }
        .preferredColorScheme(.dark)
}
