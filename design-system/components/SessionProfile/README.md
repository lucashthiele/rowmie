# SessionProfile

O Perfil da Sessão: uma barra por Bloco, largura = duração, altura = intensidade, cor = tipo de Bloco. É a assinatura visual do Rowmie.

**SwiftUI:** `GeometryReader` + `HStack(alignment: .bottom, spacing: 2)` de `UnevenRoundedRectangle(topLeadingRadius: 6, topTrailingRadius: 6, …)`, ou um `Chart` com `RectangleMark(xStart:xEnd:yEnd:)`. `accessibilityLabel` lista os Blocos em texto ("Aquecimento 10 min, 4 vezes 1000 m trabalho e 3 min descanso, desaquecimento 8 min").

**Você fornece:** os Blocos já expandidos (Repetições desdobradas) com tipo e duração estimada; opcionalmente o índice do Bloco atual.

- Alturas fixas por tipo: trabalho 100 %, aquecimento 45 %, desaquecimento 35 %, descanso 22 %. Não varie a altura pelo Alvo.
- Tamanhos: `sm` 28 pt (listas), padrão `size-bar` 56 pt (cards), `lg` 96 pt (detalhe da Sessão).
- No Treino: Blocos concluídos a 35 % de opacidade, Bloco atual com anel `ink`.
- A legenda só aparece no detalhe da Sessão; nos cards o perfil fala sozinho.
