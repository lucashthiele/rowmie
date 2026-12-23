import SwiftUI

/// Screen 11 — Session and Block Editor.
struct SessionEditorView: View {
    @State private var vm: SessionEditorViewModel
    @State private var editMode: EditMode = .inactive
    @State private var errorDismiss = false

    init(viewModel: SessionEditorViewModel) { _vm = State(initialValue: viewModel) }

    var body: some View {
        NavigationStack {
            Group {
                if vm.phase == .loading {
                    ProgressView("Loading…").frame(maxWidth: .infinity, maxHeight: .infinity)
                } else { list }
            }
            .background(RW.Palette.bg)
            .navigationTitle("Edit Session").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { vm.onClose() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { Task { await vm.save() } }.disabled(!vm.canSave)
                }
            }
            .environment(\.editMode, $editMode)
            .sheet(item: $vm.blockInEditing) { b in
                SessionEditorBlockSheet(block: b, reference: vm.draft.paceReference,
                                       targetsFrozen: vm.draft.done,
                                       onConfirm: vm.confirmBlock, onCancel: { vm.blockInEditing = nil })
            }
        }
        .animation(.smooth, value: vm.draft.items)
    }

    private var list: some View {
        List {
            if vm.draft.done {
                notice(String(localized: "Session completed"), String(localized: "Only the text can be edited; the Targets are frozen."), "lock.fill", RW.Palette.info, RW.Palette.infoSoft)
                    .listRowInsets(.init()).listRowBackground(Color.clear)
            }
            Section("Session") {
                TextField("Session name", text: $vm.draft.name)
                DatePicker("Date", selection: $vm.draft.date, displayedComponents: .date).disabled(vm.draft.done)
                DatePicker("Event time", selection: $vm.draft.timeOfDay, displayedComponents: .hourAndMinute)
            }
            Section("Session profile") {
                SessionEditorProfile(blocks: vm.blocksExpanded).padding(.vertical, RW.Space.s2)
            }
            Section {
                ForEach(vm.draft.items) { item in row(item) }
                    .onMove(perform: vm.move)
                if vm.draft.items.isEmpty {
                    Text("No Blocks yet. Tap “Add Block”.").font(.subheadline).foregroundStyle(RW.Palette.ink2)
                }
                if !vm.draft.done {
                    Button { vm.newBlock() } label: { Label("Add Block", systemImage: "plus.circle.fill") }
                        .frame(minHeight: RW.Size.tap)
                }
            } header: {
                HStack {
                    Text("Blocks and Repeats")
                    Spacer()
                    if !vm.draft.done && !vm.draft.items.isEmpty {
                        Button(editMode.isEditing ? String(localized: "Done") : String(localized: "Organize")) {
                            editMode = editMode.isEditing ? .inactive : .active; vm.selection = []
                        }.font(.footnote.weight(.semibold)).textCase(nil)
                    }
                }
            } footer: {
                if vm.showErrorValidation {
                    Label("Include at least one work Block.", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(RW.Palette.danger).font(.footnote.weight(.semibold))
                }
            }
            if editMode.isEditing && !vm.draft.done {
                Section {
                    Button("Group into a “2×” Repeat") { vm.group() }.disabled(!vm.canGroup)
                } footer: { Text("Select single Blocks to group; then adjust the number.") }
            }
            Section("Instructions") {
                TextField("Resistance, notes…", text: $vm.draft.instruction, axis: .vertical).lineLimit(2...6)
            }
            if vm.phase == .errorSave {
                notice(String(localized: "Could not save"), String(localized: "Check your connection and try again. Your edits are still here."), "xmark.octagon.fill", RW.Palette.danger, RW.Palette.dangerSoft)
                    .listRowInsets(.init()).listRowBackground(Color.clear)
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .safeAreaInset(edge: .bottom) {
            Button { Task { await vm.save() } } label: {
                Group {
                    if vm.phase == .saving { ProgressView() } else { Text(vm.phase == .errorSave ? String(localized: "Try again") : String(localized: "Save Session")) }
                }.frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.extraLarge).buttonBorderShape(.capsule)
            .disabled(!vm.canSave)
            .padding(RW.Space.s4).background(.bar)
        }
    }

    @ViewBuilder private func row(_ item: SessionEditorItem) -> some View {
        let marked = vm.selection.contains(item.id)
        HStack {
            if editMode.isEditing, case .block = item {
                Image(systemName: marked ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(marked ? RW.Palette.accent : RW.Palette.ink3).accessibilityHidden(true)
            }
            switch item {
            case .block(let b):
                SessionEditorBlockRow(block: b, reference: vm.draft.paceReference)
            case .repeatGroup(let id, let n, let blocks):
                VStack(alignment: .leading, spacing: RW.Space.s2) {
                    HStack {
                        Text("Repeat \(n)×").font(.subheadline.weight(.semibold)).foregroundStyle(RW.Palette.ink2)
                        Spacer()
                        if !vm.draft.done {
                            Stepper("Repeats", value: .init(get: { n }, set: { vm.adjustTimes(id, delta: $0 - n) }), in: 1...20)
                                .labelsHidden()
                                .accessibilityLabel("Repeats").accessibilityValue("\(n) times")
                        }
                    }
                    ForEach(blocks) { SessionEditorBlockRow(block: $0, reference: vm.draft.paceReference) }
                }
                .padding(RW.Space.s2)
                .background(RW.Palette.surface2, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
            }
        }
        .contentShape(.rect)
        .onTapGesture {
            if editMode.isEditing { if case .block = item { if marked { vm.selection.remove(item.id) } else { vm.selection.insert(item.id) } } }
            else { vm.edit(item) }
        }
        .swipeActions(edge: .trailing) {
            if !vm.draft.done {
                Button(role: .destructive) { vm.delete(item) } label: { Label("Delete", systemImage: "trash") }
                Button { vm.duplicate(item) } label: { Label("Duplicate", systemImage: "plus.square.on.square") }.tint(RW.Palette.info)
            }
        }
        .accessibilityAction(named: String(localized: "Duplicate")) { if !vm.draft.done { vm.duplicate(item) } }
        .accessibilityAction(named: String(localized: "Delete")) { if !vm.draft.done { vm.delete(item) } }
        .accessibilityAddTraits(.isButton)
    }

    private func notice(_ title: String, _ text: String, _ icon: String, _ color: Color, _ background: Color) -> some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: icon).foregroundStyle(color).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline); Text(text).font(.subheadline).foregroundStyle(RW.Palette.ink2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s4).background(background, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview("Dark") { SessionEditorView(viewModel: .mock).preferredColorScheme(.dark) }
#Preview("Light") { SessionEditorView(viewModel: .mock).preferredColorScheme(.light) }
#Preview("Done · AX") {
    let vm = SessionEditorViewModel.mock; vm.draft.done = true
    return SessionEditorView(viewModel: vm).preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
#Preview("Empty · error") {
    let vm = SessionEditorViewModel(draft: .init(name: "", date: .now, timeOfDay: .now, instruction: "", items: [], done: false, paceReference: 127.3))
    vm.triedSave = true
    return SessionEditorView(viewModel: vm).preferredColorScheme(.dark)
}
