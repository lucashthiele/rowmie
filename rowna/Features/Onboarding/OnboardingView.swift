import SwiftUI

/// Screen 1. Onboarding. `onFinish` leads to the Create Plan — Catalog flow (screen 9).
struct OnboardingView: View {
    @State private var vm = OnboardingViewModel()
    @Environment(AthleteStore.self) private var athlete: AthleteStore?
    var onFinish: () -> Void = {}

    var body: some View {
        VStack(spacing: 0) {
            if vm.step != .welcome { topBar }
            ScrollView {
                stepContent
                    .padding(.horizontal, RW.Space.s4)
                    .padding(.vertical, RW.Space.s6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .id(vm.step)
                    .transition(.opacity)
            }
            .scrollBounceBehavior(.basedOnSize)
            actions
                .padding(.horizontal, RW.Space.s4)
                .padding(.vertical, RW.Space.s4)
        }
        .background(RW.Palette.bg.ignoresSafeArea())
    }

    /// Persists what the Onboarding collected (no-op in previews, where there is no AthleteStore).
    private func finish() async {
        let minutes = Calendar.current.dateComponents([.hour, .minute], from: vm.eventTime)
        await athlete?.completeOnboarding(
            restingHR: vm.restingHR, maxHR: vm.maxHR, age: Int(vm.ageText), useAge: vm.useAge,
            fromHealth: vm.hrFromHealth, publishCalendar: vm.calendar == .granted,
            eventMinutes: (minutes.hour ?? 6) * 60 + (minutes.minute ?? 30),
            referenceTime2000: vm.referenceChoice == .manualTime ? Double(vm.manualMinutes * 60 + vm.manualSeconds) : nil)
    }

    private var topBar: some View {
        HStack(spacing: RW.Space.s3) {
            Button { vm.back() } label: {
                Image(systemName: "chevron.left")
                    .frame(width: RW.Size.tap, height: RW.Size.tap)
            }
            .foregroundStyle(RW.Palette.ink)
            .accessibilityLabel("Voltar")
            ProgressView(value: vm.progress).tint(RW.Palette.accent)
                .accessibilityLabel("Passo \(vm.step.rawValue + 1) de \(OnboardingStep.allCases.count)")
        }
        .padding(.horizontal, RW.Space.s2)
        .padding(.trailing, RW.Space.s4)
    }

    @ViewBuilder private var stepContent: some View {
        switch vm.step {
        case .welcome: OnboardingWelcomeStep()
        case .health: OnboardingHealthStep(vm: vm)
        case .hrProfile: OnboardingHRProfileStep(vm: vm)
        case .rower: OnboardingRowerStep(vm: vm)
        case .calendar: OnboardingCalendarStep(vm: vm)
        case .referencePace: OnboardingReferencePaceStep(vm: vm)
        case .firstPlan: OnboardingFirstPlanStep(vm: vm)
        }
    }

    @ViewBuilder private var actions: some View {
        VStack(spacing: RW.Space.s2) {
            switch vm.step {
            case .welcome:
                OnboardingPrimaryButton(title: "Começar") { vm.next() }
            case .health:
                if vm.health == .denied {
                    OnboardingPrimaryButton(title: "Continuar") { vm.next() }
                } else {
                    OnboardingPrimaryButton(title: "Permitir acesso", symbol: "heart.text.square") { vm.requestHealth() }
                    OnboardingSecondaryButton(title: "Agora não") { vm.denyHealth() }
                }
            case .hrProfile:
                OnboardingPrimaryButton(title: "Continuar", disabled: !vm.hrIsValid) { vm.next() }
            case .rower:
                if vm.rowerFound {
                    OnboardingPrimaryButton(title: "Continuar") { vm.next() }
                } else {
                    OnboardingPrimaryButton(title: "Procurar Remadora", symbol: "antenna.radiowaves.left.and.right",
                                            disabled: vm.isSearchingRower || !vm.bluetoothEnabled) { vm.searchRower() }
                    OnboardingSecondaryButton(title: "Conectar depois") { vm.next() }
                }
            case .calendar:
                if vm.calendar == .granted {
                    OnboardingPrimaryButton(title: "Continuar") { vm.next() }
                } else {
                    OnboardingPrimaryButton(title: "Permitir acesso", symbol: "calendar.badge.clock") {
                        vm.calendar = .granted; vm.next()
                    }
                    OnboardingSecondaryButton(title: "Pular") { vm.calendar = .denied; vm.next() }
                }
            case .referencePace:
                OnboardingPrimaryButton(title: "Continuar") { vm.next() }
            case .firstPlan:
                OnboardingPrimaryButton(title: "Criar Plano", symbol: "calendar") {
                    Task { await finish(); onFinish() }
                }
            }
        }
    }
}

#Preview("Escuro") {
    OnboardingView().preferredColorScheme(.dark)
}

#Preview("Claro") {
    OnboardingView().preferredColorScheme(.light)
}

#Preview("Dynamic Type XXL") {
    OnboardingView().preferredColorScheme(.dark).dynamicTypeSize(.accessibility2)
}
