# TargetChip

Chip que mostra um Alvo (pace, stroke rate ou Zona de FC) e, durante ou depois do Treino, se ele foi cumprido.

**SwiftUI:** `HStack` com rótulo em `ink-2` e valor em `.footnote.weight(.semibold).monospacedDigit()`, fundo `RoundedRectangle(cornerRadius: 6, style: .continuous)` em `surface-2`.

**Você fornece:** o `Target` (já convertido para absoluto a partir do Pace de referência) e, opcionalmente, o desvio medido.

- Neutro (`surface-2`) no planejamento.
- Com resultado: **no alvo** `positive` + ✓; **lento** `caution` + ↑ e o desvio ("+0,9 s"); **rápido demais** `info` + ↓. A seta segue a direção do número de pace (lento = número maior).
- Zona de FC leva o ponto da cor `zone-N` antes do rótulo.
- Faixas usam travessão sem espaço: `2:06–2:08`.
