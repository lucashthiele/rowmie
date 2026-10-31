import SwiftUI

// MARK: Local models

struct PersonalBestDetailMark: Identifiable, Hashable {
    let id = UUID()
    let value: String        // "1:48,2" ou "7.912 m"
    let date: Date
    let sourceWorkout: String
}

enum PersonalBestDetailState {
    case withHistory(current: PersonalBestDetailMark, previous: [PersonalBestDetailMark])
    case noPrevious(current: PersonalBestDetailMark)
    case notRecorded
}

// MARK: View

struct PersonalBestDetailView: View {
    let title: String       // "2000 m"
    var state: PersonalBestDetailState
    var onOpenWorkout: (PersonalBestDetailMark) -> Void = { _ in }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s6) {
                switch state {
                case .withHistory(let current, let previous):
                    hero(current)
                    timeline(current: current, previous: previous)
                case .noPrevious(let current):
                    hero(current)
                    PersonalBestDetailNotice(icon: "clock.arrow.circlepath",
                                        text: "Ainda não há marcas anteriores. Quando você bater este Recorde pessoal, a marca atual entra na linha do tempo.")
                case .notRecorded:
                    emptyState
                }
            }
            .padding(.horizontal, RW.Space.s4)
            .padding(.vertical, RW.Space.s4)
        }
        .background(RW.Palette.bg)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func hero(_ m: PersonalBestDetailMark) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Melhor marca").metricLabel()
            Text(m.value)
                .metricXL()
                .foregroundStyle(RW.Palette.ink)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(m.date.formatted(.dateTime.day().month(.wide).year()))
                .font(.subheadline)
                .foregroundStyle(RW.Palette.ink2)
            Button { onOpenWorkout(m) } label: {
                HStack {
                    VStack(alignment: .leading, spacing: RW.Space.s1) {
                        Text("Treino de origem").font(.footnote).foregroundStyle(RW.Palette.ink2)
                        Text(m.sourceWorkout).font(.headline).foregroundStyle(RW.Palette.ink)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").foregroundStyle(RW.Palette.ink3)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: RW.Size.tap)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Abre o Treino em que o Recorde pessoal foi batido")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .rwCard()
        .accessibilityElement(children: .contain)
    }

    private func timeline(current: PersonalBestDetailMark, previous: [PersonalBestDetailMark]) -> some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) {
            Text("Linha do tempo").font(.title3.weight(.semibold)).foregroundStyle(RW.Palette.ink)
                .accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) {
                let all = [current] + previous
                ForEach(Array(all.enumerated()), id: \.element.id) { i, m in
                    PersonalBestDetailRow(mark: m, isCurrent: i == 0, isLast: i == all.count - 1) {
                        onOpenWorkout(m)
                    }
                }
            }
            .rwCard()
        }
    }

    private var emptyState: some View {
        VStack(spacing: RW.Space.s3) {
            Text("—").metricXL().foregroundStyle(RW.Palette.ink3)
                .accessibilityLabel("Sem marca registrada")
            Image(systemName: "medal").font(.largeTitle).foregroundStyle(RW.Palette.ink3)
                .accessibilityHidden(true)
            Text("Recorde ainda não registrado")
                .font(.headline).foregroundStyle(RW.Palette.ink)
            Text("Complete um Treino de \(title) e sua melhor marca aparece aqui.")
                .font(.subheadline).foregroundStyle(RW.Palette.ink2)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, RW.Space.s8)
        .accessibilityElement(children: .combine)
    }
}

// MARK: Sub-views

private struct PersonalBestDetailRow: View {
    let mark: PersonalBestDetailMark
    let isCurrent: Bool
    let isLast: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: RW.Space.s3) {
                VStack(spacing: 0) {
                    Circle()
                        .fill(isCurrent ? RW.Palette.accent : RW.Palette.ink3)
                        .frame(width: 12, height: 12)
                        .padding(.top, RW.Space.s1)
                    if !isLast {
                        Rectangle().fill(RW.Palette.separator).frame(width: 2).frame(maxHeight: .infinity)
                    }
                }
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: RW.Space.s1) {
                    HStack {
                        Text(mark.value).metricMD()
                            .foregroundStyle(isCurrent ? RW.Palette.accent : RW.Palette.ink)
                        if isCurrent {
                            Text("Atual").font(.caption.weight(.semibold))
                                .foregroundStyle(RW.Palette.onAccent)
                                .padding(.horizontal, RW.Space.s2).padding(.vertical, 2)
                                .background(RW.Palette.accent, in: .capsule)
                        }
                    }
                    Text(mark.date.formatted(.dateTime.day().month(.abbreviated).year()))
                        .font(.footnote).foregroundStyle(RW.Palette.ink2)
                    Text(mark.sourceWorkout).font(.footnote).foregroundStyle(RW.Palette.ink2)
                }
                Spacer(minLength: 0)
            }
            .padding(.bottom, isLast ? 0 : RW.Space.s4)
            .frame(minHeight: RW.Size.tap)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(isCurrent ? "Marca atual" : "Marca anterior"): \(mark.value), \(mark.date.formatted(date: .long, time: .omitted)), \(mark.sourceWorkout)")
        .accessibilityHint("Abre o Treino de origem")
    }
}

private struct PersonalBestDetailNotice: View {
    let icon: String
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: RW.Space.s3) {
            Image(systemName: icon).foregroundStyle(RW.Palette.info).accessibilityHidden(true)
            Text(text).font(.subheadline).foregroundStyle(RW.Palette.ink)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(RW.Space.s4)
        .background(RW.Palette.infoSoft, in: .rect(cornerRadius: RW.Radius.md, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

// MARK: Mock and previews

enum PersonalBestDetailMock {
    private static func d(_ days: Int) -> Date { Calendar.current.date(byAdding: .day, value: -days, to: .now)! }
    static let current = PersonalBestDetailMark(value: "7:12,4", date: d(9), sourceWorkout: "Intervalado 8×500 m")
    static let previous = [
        PersonalBestDetailMark(value: "7:21,0", date: d(75), sourceWorkout: "Teste de 2000 m"),
        PersonalBestDetailMark(value: "7:34,8", date: d(160), sourceWorkout: "Limiar 3×10 min"),
        PersonalBestDetailMark(value: "7:49,1", date: d(300), sourceWorkout: "Treino livre"),
    ]
}

#Preview("Dark") {
    NavigationStack {
        PersonalBestDetailView(title: "2000 m",
                           state: .withHistory(current: PersonalBestDetailMock.current, previous: PersonalBestDetailMock.previous))
    }.preferredColorScheme(.dark)
}

#Preview("Light") {
    NavigationStack {
        PersonalBestDetailView(title: "2000 m",
                           state: .withHistory(current: PersonalBestDetailMock.current, previous: PersonalBestDetailMock.previous))
    }.preferredColorScheme(.light)
}

#Preview("No previous") {
    NavigationStack { PersonalBestDetailView(title: "500 m", state: .noPrevious(current: PersonalBestDetailMock.current)) }
        .preferredColorScheme(.dark)
}

#Preview("Not recorded, accessibility") {
    NavigationStack { PersonalBestDetailView(title: "5000 m", state: .notRecorded) }
        .preferredColorScheme(.dark).dynamicTypeSize(.accessibility3)
}
