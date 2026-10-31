import SwiftUI

@Observable
final class SessionEditorViewModel {
    var phase: SessionEditorPhase
    var draft: SessionEditorDraft
    var selection: Set<UUID> = []
    var blockInEditing: SessionEditorBlock?
    var blockIsNew = false
    var triedSave = false

    var onSave: (SessionEditorDraft) async throws -> Void = { _ in }
    var onClose: () -> Void = {}

    init(phase: SessionEditorPhase = .editing, draft: SessionEditorDraft) {
        self.phase = phase
        self.draft = draft
    }

    var blocksExpanded: [SessionEditorBlock] { draft.items.flatMap(\.expanded) }
    var hasBlockFromWork: Bool { blocksExpanded.contains { $0.kind == .work } }
    var showErrorValidation: Bool { !hasBlockFromWork && (triedSave || !draft.items.isEmpty) }
    var canSave: Bool {
        !draft.name.trimmingCharacters(in: .whitespaces).isEmpty && hasBlockFromWork && phase != .saving
    }
    var canGroup: Bool {
        !draft.done && draft.items.filter { selection.contains($0.id) }.count >= 1
            && draft.items.filter { selection.contains($0.id) }.allSatisfy { if case .block = $0 { true } else { false } }
    }

    // MARK: List editing

    func newBlock() {
        blockIsNew = true
        blockInEditing = SessionEditorBlock(kind: .work, duration: .distance(meters: 1000))
    }
    func edit(_ item: SessionEditorItem) {
        guard case .block(let b) = item else { return }
        blockIsNew = false
        blockInEditing = b
    }
    func confirmBlock(_ block: SessionEditorBlock) {
        if blockIsNew { draft.items.append(.block(block)) }
        else if let i = draft.items.firstIndex(where: { $0.id == block.id }) { draft.items[i] = .block(block) }
        blockInEditing = nil
    }
    func duplicate(_ item: SessionEditorItem) {
        guard let i = draft.items.firstIndex(where: { $0.id == item.id }) else { return }
        let copy: SessionEditorItem = switch item {
        case .block(var b): { b.id = UUID(); return .block(b) }()
        case .repeatGroup(_, let n, let blocks): .repeatGroup(id: UUID(), times: n, blocks: blocks.map { var c = $0; c.id = UUID(); return c })
        }
        draft.items.insert(copy, at: i + 1)
    }
    func delete(_ item: SessionEditorItem) {
        draft.items.removeAll { $0.id == item.id }
        selection.remove(item.id)
    }
    func move(from: IndexSet, to destination: Int) { draft.items.move(fromOffsets: from, toOffset: destination) }

    func group(times: Int = 2) {
        let chosen = draft.items.enumerated().filter { selection.contains($0.element.id) }
        guard let primeiro = chosen.first?.offset else { return }
        let blocks = chosen.flatMap { $0.element.expanded }
        draft.items.removeAll { selection.contains($0.id) }
        draft.items.insert(.repeatGroup(id: UUID(), times: times, blocks: blocks), at: min(primeiro, draft.items.count))
        selection = []
    }
    func adjustTimes(_ id: UUID, delta: Int) {
        guard let i = draft.items.firstIndex(where: { $0.id == id }),
              case .repeatGroup(let repeatId, let n, let blocks) = draft.items[i] else { return }
        let new = min(20, n + delta)
        if new < 2 { draft.items.replaceSubrange(i...i, with: blocks.map { .block($0) }) }
        else { draft.items[i] = .repeatGroup(id: repeatId, times: new, blocks: blocks) }
    }

    func save() async {
        triedSave = true
        guard canSave else { return }
        phase = .saving
        do {
            try await onSave(draft)
            phase = .editing
            onClose()
        } catch {
            phase = .errorSave
        }
    }
}

extension SessionEditorViewModel {
    static var mock: SessionEditorViewModel {
        let wu = SessionEditorBlock(kind: .warmup, duration: .time(seconds: 600))
        let wk = SessionEditorBlock(kind: .work, duration: .distance(meters: 1000), target: .pace(from: 2, to: 4))
        let rs = SessionEditorBlock(kind: .rest, duration: .time(seconds: 180))
        let cd = SessionEditorBlock(kind: .cooldown, duration: .time(seconds: 480))
        return SessionEditorViewModel(draft: SessionEditorDraft(
            name: "Intervalado 4×1000", date: .now, timeOfDay: .now, instruction: "Resistência 5 no trabalho, 3 no descanso.",
            items: [.block(wu), .repeatGroup(id: UUID(), times: 4, blocks: [wk, rs]), .block(cd)],
            done: false, paceReference: 127.3))
    }
}
