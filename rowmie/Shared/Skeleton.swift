import SwiftUI

/// Animated placeholder shimmer; static when Reduce Motion is on.
private struct SkeletonShimmer: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay {
                if !reduceMotion {
                    GeometryReader { geo in
                        LinearGradient(colors: [.clear, RW.Palette.ink.opacity(0.08), .clear],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: geo.size.width * 0.6)
                            .offset(x: phase * geo.size.width * 1.6)
                    }
                    .allowsHitTesting(false)
                }
            }
            .clipped()
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: 1.3).repeatForever(autoreverses: false)) { phase = 1 }
            }
    }
}

extension View {
    /// Marks a skeleton screen as one accessible "loading" element.
    func skeletonAccessibility() -> some View {
        self.accessibilityElement(children: .ignore).accessibilityLabel("Carregando")
    }
}

/// Rounded placeholder block (surface-2 fill + shimmer).
struct SkeletonBlock: View {
    var width: CGFloat? = nil
    var height: CGFloat = 16
    var radius: CGFloat = RW.Radius.xs

    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(RW.Palette.surface2)
            .frame(width: width, height: height)
            .frame(maxWidth: width == nil ? .infinity : nil, alignment: .leading)
            .modifier(SkeletonShimmer())
            .accessibilityHidden(true)
    }
}

/// Card-shaped placeholder.
struct SkeletonCard<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: RW.Space.s3) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .rwCard()
    }
}

// MARK: - Per-tab skeletons (keep the real title so the layout does not jump)

struct TodaySkeleton: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s5) {
                VStack(alignment: .leading, spacing: RW.Space.s1) {
                    SkeletonBlock(width: 140, height: 14)
                    Text("Hoje").font(.largeTitle.bold()).foregroundStyle(RW.Palette.ink)
                }
                SkeletonCard {
                    SkeletonBlock(width: 120, height: 12)
                    SkeletonBlock(width: 200, height: 24)
                    SkeletonBlock(width: 150, height: 14)
                    SkeletonBlock(height: 56, radius: RW.Radius.sm)
                    SkeletonBlock(height: RW.Size.control, radius: RW.Size.control / 2)
                }
                SkeletonCard {
                    SkeletonBlock(width: 160, height: 14)
                    HStack(spacing: RW.Space.s2) {
                        ForEach(0..<7, id: \.self) { _ in SkeletonBlock(height: 44, radius: RW.Radius.sm) }
                    }
                }
            }
            .padding(.horizontal, RW.Space.s4).padding(.top, RW.Space.s2)
        }
        .background(RW.Palette.bg)
        .skeletonAccessibility()
    }
}

struct PlanSkeleton: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s5) {
                VStack(alignment: .leading, spacing: RW.Space.s1) {
                    Text("Plano").font(.largeTitle.bold()).foregroundStyle(RW.Palette.ink)
                    SkeletonBlock(width: 260, height: 14)
                }
                SkeletonCard {
                    SkeletonBlock(width: 140, height: 18)
                    SkeletonBlock(height: 32, radius: RW.Radius.sm)
                }
                SkeletonCard { SkeletonBlock(width: 110, height: 12); SkeletonBlock(width: 170, height: 22) }
                ForEach(0..<2, id: \.self) { _ in
                    VStack(alignment: .leading, spacing: RW.Space.s2) {
                        SkeletonBlock(width: 180, height: 18)
                        SkeletonCard {
                            ForEach(0..<3, id: \.self) { _ in SkeletonBlock(height: 40, radius: RW.Radius.sm) }
                        }
                    }
                }
            }
            .padding(.horizontal, RW.Space.s4).padding(.top, RW.Space.s2)
        }
        .background(RW.Palette.bg)
        .skeletonAccessibility()
    }
}

struct ProgressSkeleton: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: RW.Space.s4) {
                SkeletonCard { SkeletonBlock(width: 150, height: 14); SkeletonBlock(height: 140, radius: RW.Radius.sm) }
                SkeletonCard { SkeletonBlock(width: 130, height: 14); SkeletonBlock(height: 90, radius: RW.Radius.sm) }
                SkeletonCard { SkeletonBlock(width: 120, height: 14); SkeletonBlock(height: 60, radius: RW.Radius.sm) }
            }
            .padding(.horizontal, RW.Space.s4).padding(.vertical, RW.Space.s4)
        }
        .background(RW.Palette.bg)
        .navigationTitle("Progresso")
        .skeletonAccessibility()
    }
}

struct SettingsSkeleton: View {
    var body: some View {
        List {
            ForEach(0..<3, id: \.self) { _ in
                Section {
                    ForEach(0..<3, id: \.self) { _ in SkeletonBlock(height: 18) }
                }
            }
        }
        .scrollDisabled(true)
        .navigationTitle("Ajustes")
        .skeletonAccessibility()
    }
}

#Preview("Today") { TodaySkeleton().preferredColorScheme(.dark) }
#Preview("Plan · light") { PlanSkeleton().preferredColorScheme(.light) }
#Preview("Progress") { NavigationStack { ProgressSkeleton() }.preferredColorScheme(.dark) }
#Preview("Settings") { NavigationStack { SettingsSkeleton() }.preferredColorScheme(.dark) }
