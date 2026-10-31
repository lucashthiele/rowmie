# Button

Botão em cápsula; `primary` (laranja `accent`) marca a única ação principal da tela.

**SwiftUI:** `Button` com `.buttonStyle(.borderedProminent)` (primary), `.bordered` (secondary) ou `.bordered` + `.tint(.accent)` com fundo `accent-soft` (tonal); `.controlSize(.extraLarge)`, `.buttonBorderShape(.capsule)`. Destrutivo: `Button(role: .destructive)`.

**Você fornece:** o rótulo (verbo primeiro, caixa de frase) e, opcionalmente, um SF Symbol à esquerda.

- `primary` no máximo uma vez por tela: "Começar treino", "Salvar plano".
- `secondary` para alternativas de mesmo peso ("Treino livre"); `tonal` para a ação sugerida dentro de um banner ("Mover para domingo").
- `destructive` só para Encerrar treino e Apagar; Encerrar exige pressão longa (`onLongPressGesture(minimumDuration: 1)`) para não acabar o Treino por esbarrão.
- Grande (`size-control`, 54) em largura total no rodapé de cards e telas; compacto (`size-control-sm`, 36) dentro de banners e listas.
- Não use `accent` para "Cancelar" nem para links de navegação.
