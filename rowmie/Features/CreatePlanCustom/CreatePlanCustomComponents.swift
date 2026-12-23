import SwiftUI

/// Compact Session Profile (width = duration, height = intensity, color = kind).
struct CreatePlanCustomProfile: View {
    let blocks: [CreatePlanCustomBlock]
    var height: CGFloat = 28

    var body: some View {
        let total = max(blocks.reduce(0) { $0 + $1.minutes }, 1)
        GeometryReader { geo in
            let gaps = CGFloat(max(blocks.count - 1, 0)) * 2
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(blocks) { b in
                    UnevenRoundedRectangle(topLeadingRadius: 4, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 4, style: .continuous)
                        .fill(b.kind.color)
                        .frame(width: max((geo.size.width - gaps) * b.minutes / total, 2), height: height * b.kind.intensity)
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel("Session profile: \(blocks.map { "\($0.kind.name) \(RWFormat.spokenDuration($0.minutes * 60))" }.joined(separator: ", "))")
    }
}

struct CreatePlanCustomNotice: View {
    enum Tone { case caution, info, danger }
    let tone: Tone
    let symbol: String
    let text: String

    private var color: Color { switch tone { case .caution: RW.Palette.caution; case .info: RW.Palette.info; case .danger: RW.Palette.danger } }
    private var background: Color { switch tone { case .caution: RW.Palette.cautionSoft; case .info: RW.Palette.infoSoft; case .danger: RW.Palette.dangerSoft } }

    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: symbol).foregroundStyle(color).accessibilityHidden(true)
            Text(text).font(.subheadline).foregroundStyle(RW.Palette.ink).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(RW.Space.s3)
        .background(background, in: .rect(cornerRadius: RW.Radius.sm, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct CreatePlanCustomSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text(title).metricLabel().accessibilityAddTraits(.isHeader)
            content
        }
    }
}

/// Row of a Session within the week.
struct CreatePlanCustomSessionRow: View {
    let session: CreatePlanCustomSession
    let daysFree: [Int]
    let onEdit: () -> Void
    let onCopy: (Int) -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(spacing: RW.Space.s3) {
            Button(action: onEdit) {
                HStack(spacing: RW.Space.s3) {
                    Text(CreatePlanCustomDay.short[session.day])
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(RW.Palette.ink2)
                        .frame(minWidth: 36, alignment: .leading)
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        HStack(spacing: RW.Space.s2) {
                            Text(session.name).font(.headline).foregroundStyle(RW.Palette.ink)
                            if session.isTest {
                                Text("Test").font(.caption.weight(.semibold))
                                    .padding(.horizontal, RW.Space.s2).padding(.vertical, 2)
                                    .foregroundStyle(RW.Palette.onLake)
                                    .background(RW.Palette.lake, in: .capsule)
                            }
                        }
                        if session.blocks.isEmpty {
                            Text("No Blocks — tap to build").font(.subheadline).foregroundStyle(RW.Palette.caution)
                        } else {
                            CreatePlanCustomProfile(blocks: session.blocks, height: 24)
                            Text("\(session.durationMinutes) min").font(.subheadline).foregroundStyle(RW.Palette.ink2)
                        }
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(RW.Palette.ink3)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: RW.Size.tap)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the Session Editor")

            Menu {
                if !daysFree.isEmpty {
                    Menu("Copy to…") {
                        ForEach(daysFree, id: \.self) { d in
                            Button(CreatePlanCustomDay.longo[d]) { onCopy(d) }
                        }
                    }
                }
                Button("Delete Session", systemImage: "trash", role: .destructive, action: onDelete)
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.title3)
                    .foregroundStyle(RW.Palette.ink2)
                    .frame(width: RW.Size.tap, height: RW.Size.tap)
            }
            .accessibilityLabel("More actions for \(session.name)")
        }
    }
}

/// Card for one week.
struct CreatePlanCustomWeekCard: View {
    let number: Int
    let week: CreatePlanCustomWeek
    let daysFree: [Int]
    let canDuplicate: Bool
    let canRemove: Bool
    let onAdd: (Int) -> Void
    let onEdit: (CreatePlanCustomSession) -> Void
    let onCopy: (CreatePlanCustomSession, Int) -> Void
    let onDelete: (UUID) -> Void
    let onDuplicate: () -> Void
    let onClear: () -> Void
    let onRemove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            HStack {
                Text("Week \(number)").font(.headline).foregroundStyle(RW.Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Menu {
                    Button("Duplicate week", systemImage: "plus.square.on.square", action: onDuplicate).disabled(!canDuplicate)
                    Button("Clear week", systemImage: "eraser", action: onClear).disabled(week.sessions.isEmpty)
                    Button("Remove week", systemImage: "trash", role: .destructive, action: onRemove).disabled(!canRemove)
                } label: {
                    Image(systemName: "ellipsis.circle").font(.title3).foregroundStyle(RW.Palette.ink2)
                        .frame(width: RW.Size.tap, height: RW.Size.tap)
                }
                .accessibilityLabel("Actions for week \(number)")
            }

            if week.sessions.isEmpty {
                Text("Rest week. Add a Session on a day.")
                    .font(.subheadline).foregroundStyle(RW.Palette.ink2)
            } else {
                ForEach(week.sessions) { s in
                    CreatePlanCustomSessionRow(
                        session: s, daysFree: daysFree,
                        onEdit: { onEdit(s) },
                        onCopy: { onCopy(s, $0) },
                        onDelete: { onDelete(s.id) })
                    if s.id != week.sessions.last?.id { Divider().overlay(RW.Palette.separator) }
                }
            }

            Menu {
                ForEach(daysFree, id: \.self) { d in
                    Button(CreatePlanCustomDay.longo[d]) { onAdd(d) }
                }
            } label: {
                Label("Add Session", systemImage: "plus")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity, minHeight: RW.Size.tap)
                    .foregroundStyle(RW.Palette.accent)
                    .background(RW.Palette.accentSoft, in: .capsule)
            }
            .disabled(daysFree.isEmpty)
        }
        .rwCard()
    }
}
