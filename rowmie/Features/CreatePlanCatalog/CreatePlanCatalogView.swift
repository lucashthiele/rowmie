import SwiftUI

/// Screen 9. Create Plan — Catalog. Modal with `NavigationStack`, one step per screen.
struct CreatePlanCatalogView: View {
    @State private var vm: CreatePlanCatalogViewModel
    var onClose: () -> Void = {}
    var onFinish: () -> Void = {}

    init(hasPlanActive: Bool = true, paceReferenceSeconds: Int? = nil, calendarEnabled: Bool = true,
         onCreate: @escaping (CreatePlanCatalogViewModel) -> Void = { _ in },
         onClose: @escaping () -> Void = {}, onFinish: @escaping () -> Void = {}) {
        let model = CreatePlanCatalogViewModel(hasPlanActive: hasPlanActive,
                                               paceReferenceSeconds: paceReferenceSeconds,
                                               calendarEnabled: calendarEnabled)
        model.onCreate = onCreate
        _vm = State(initialValue: model)
        self.onClose = onClose
        self.onFinish = onFinish
    }

    var body: some View {
        NavigationStack(path: $vm.path) {
            CreatePlanCatalogTemplateStep(vm: vm)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Fechar", action: onClose) }
                }
                .navigationDestination(for: CreatePlanCatalogStep.self) { step in
                    switch step {
                    case .template: CreatePlanCatalogTemplateStep(vm: vm)
                    case .frequency: CreatePlanCatalogFrequencyStep(vm: vm)
                    case .dates: CreatePlanCatalogDatesStep(vm: vm)
                    case .pace: CreatePlanCatalogPaceStep(vm: vm)
                    case .previa: CreatePlanCatalogPreviaStep(vm: vm, onFinish: onFinish)
                    case .calendar: CreatePlanCatalogCalendarStep(onFinish: onFinish)
                    }
                }
        }
        .tint(RW.Palette.accent)
    }
}

#Preview("Dark — with active Plan") {
    CreatePlanCatalogView().preferredColorScheme(.dark)
}

#Preview("Light — no Reference Pace") {
    CreatePlanCatalogView(hasPlanActive: false, paceReferenceSeconds: nil).preferredColorScheme(.light)
}

#Preview("Dark — with Reference Pace") {
    CreatePlanCatalogView(hasPlanActive: false, paceReferenceSeconds: 127).preferredColorScheme(.dark)
}
