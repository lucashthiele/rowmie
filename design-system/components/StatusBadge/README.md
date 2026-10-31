# StatusBadge

Selo em cápsula com o status de uma Sessão: Realizada, Parcial, Pulada, Pendente — mais Hoje e Sessão de teste.

**SwiftUI:** `Label(texto, systemImage:)` com `.font(.footnote.weight(.semibold))`, `.padding(.horizontal, 10).frame(height: 24)` e fundo `Capsule()` no `*-soft` correspondente.

**Você fornece:** o `SessionStatus` (ou `.today` / `.test`).

| Status | Cor | Símbolo |
|---|---|---|
| Realizada | `positive` em `positive-soft` | `checkmark` |
| Parcial | `caution` em `caution-soft` | `circle.lefthalf.filled` |
| Pulada | `ink-3` em `surface-2`, texto riscado | `minus` |
| Pendente | contorno `ink-3`, sem fundo | `circle` |
| Hoje | `accent` em `accent-soft` | — |
| Sessão de teste | `lake` em `lake-soft` | `stopwatch` |

- Sempre palavra + símbolo; a cor nunca está sozinha.
- Um selo por linha. Na tela de Resumo, o selo fica sob o título.
