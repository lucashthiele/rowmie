# MetricTile

Tile com uma métrica: rótulo em caixa-alta, número arredondado tabular, unidade e uma linha de contexto (Alvo ou zona).

**SwiftUI:** `VStack(alignment: .leading, spacing: 2)` com `.metricLabel()`, `HStack(alignment: .firstTextBaseline)` de número (`.metricLG()` no Treino, `.metricMD()` em cards) + unidade `.footnote` `ink-2`; `.rwCard(padding: 12)`. Números ao vivo com `.contentTransition(.numericText())`.

**Você fornece:** rótulo, valor formatado, unidade e contexto opcional (TargetChip, zona, comparação).

- Grades de 2 ou 3 colunas com `space-3` de gap. No Treino, no máximo 3 tiles abaixo do número herói.
- Formatos de número: ver "Números e unidades" no README.
- Valor ausente (Remadora não enviou o campo e o app ainda não calculou): "—", nunca 0.
