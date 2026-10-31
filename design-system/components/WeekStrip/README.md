# WeekStrip

Faixa de sete dias com a data e um marcador de Sessão por dia; hoje em círculo `accent`.

**SwiftUI:** `HStack` de 7 colunas iguais; número em `.system(.body, design: .rounded).weight(.semibold)`, hoje dentro de `Circle().fill(.accent)` com texto `on-accent`. Arrastar horizontalmente troca de semana (`TabView(.page)`).

**Você fornece:** a semana (segunda a domingo) e o status de cada Sessão.

- Marcadores: ponto cheio `positive` = Realizada, meio ponto `caution` = Parcial, anel `ink-3` = Pendente, ponto `lake` = Sessão de teste, "–" = Pulada, nada = descanso.
- Ao lado do título da seção, a Aderência da semana: "1 de 3 realizadas".
- Toque num dia rola a lista de Sessões até ele.
