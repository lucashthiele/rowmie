import SwiftUI

/// Tela 9. Criar Plano — Catálogo. Modal com `NavigationStack`, um passo por tela.
struct CriarPlanoCatalogoView: View {
    @State private var vm: CriarPlanoCatalogoViewModel
    var onClose: () -> Void = {}
    var onFinish: () -> Void = {}

    init(temPlanoAtivo: Bool = true, paceReferenciaSegundos: Int? = nil, calendarioAtivado: Bool = true,
         onClose: @escaping () -> Void = {}, onFinish: @escaping () -> Void = {}) {
        _vm = State(initialValue: CriarPlanoCatalogoViewModel(temPlanoAtivo: temPlanoAtivo,
                                                              paceReferenciaSegundos: paceReferenciaSegundos,
                                                              calendarioAtivado: calendarioAtivado))
        self.onClose = onClose
        self.onFinish = onFinish
    }

    var body: some View {
        NavigationStack(path: $vm.path) {
            CriarPlanoCatalogoModeloStep(vm: vm)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) { Button("Fechar", action: onClose) }
                }
                .navigationDestination(for: CriarPlanoCatalogoPasso.self) { passo in
                    switch passo {
                    case .modelo: CriarPlanoCatalogoModeloStep(vm: vm)
                    case .frequencia: CriarPlanoCatalogoFrequenciaStep(vm: vm)
                    case .datas: CriarPlanoCatalogoDatasStep(vm: vm)
                    case .pace: CriarPlanoCatalogoPaceStep(vm: vm)
                    case .previa: CriarPlanoCatalogoPreviaStep(vm: vm, onFinish: onFinish)
                    case .calendario: CriarPlanoCatalogoCalendarioStep(onFinish: onFinish)
                    }
                }
        }
        .tint(RW.Palette.accent)
    }
}

#Preview("Escuro — com Plano ativo") {
    CriarPlanoCatalogoView().preferredColorScheme(.dark)
}

#Preview("Claro — sem Pace de referência") {
    CriarPlanoCatalogoView(temPlanoAtivo: false, paceReferenciaSegundos: nil).preferredColorScheme(.light)
}

#Preview("Escuro — com Pace de referência") {
    CriarPlanoCatalogoView(temPlanoAtivo: false, paceReferenciaSegundos: 127).preferredColorScheme(.dark)
}
