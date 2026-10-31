# BlockRow

Linha de lista com um Bloco: marca de tipo, título, Alvo e duração; Repetições agrupam suas linhas num bloco recuado.

**SwiftUI:** célula de `List(.insetGrouped)` com `HStack`: marca (`RoundedRectangle` 12 × altura-por-intensidade na cor do Bloco), `VStack` com `.headline` e `.subheadline` em `ink-2`, duração à direita. Repetição: `Section` com cabeçalho "4× repetir" e fundo `surface-2`, `radius-sm`.

**Você fornece:** tipo, duração (tempo ou distância), Alvo opcional e o texto de instrução livre (ex.: resistência da Remadora).

- Título = tipo + duração: "Trabalho · 1000 m", "Descanso · 3:00".
- Subtítulo = Alvo em absoluto; no editor, mostre também o relativo ("ref +2 a +4 s").
- Duração estimada à direita com "≈" quando o Bloco é por distância.
- A marca usa altura por intensidade, nunca uma borda colorida no card.
