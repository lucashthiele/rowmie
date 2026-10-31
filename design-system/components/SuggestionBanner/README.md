# SuggestionBanner

Banner no topo de Hoje com uma sugestão que pede decisão: mover Sessão perdida, retomar Treino interrompido, atualizar Pace de referência.

**SwiftUI:** `VStack` dentro de `.rwCard()` com ícone em círculo `caution-soft` (ou `lake-soft` para assuntos de Pace de referência), título `.callout.weight(.semibold)`, corpo `.subheadline` `ink-2` e dois botões compactos. Some com `.transition(.opacity.combined(with: .move(edge: .top)))` ao decidir.

**Você fornece:** título, uma frase de contexto e as duas ações (sugerida + alternativa).

- No máximo um banner por vez; o mais antigo primeiro.
- Ação sugerida em `tonal`, alternativa em `secondary`. Nunca `primary`: a ação principal de Hoje é começar o treino.
- Texto com o fato e a proposta: "Você perdeu a Rodagem de quinta. Domingo está livre nesta semana."
- Nunca sugira empurrar a semana; só mover dentro dela ou pular.
