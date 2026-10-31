# SessionCard

Card de uma Sessão: a variante destaque (hoje) traz perfil, Alvos e "Começar treino"; a variante linha lista Sessões numa semana.

**SwiftUI:** destaque = `VStack(spacing: 16)` com `.rwCard(24, padding: 20)`; linha = célula de `List` com dia (`.title3` arredondado + dia da semana em `.caption`), título, `SessionProfile(size: .sm)` e `StatusBadge` à direita. Toque abre o detalhe (push).

**Você fornece:** a `Session` (nome, data, semana/fase do Plano, Blocos, status) e a ação de começar.

- Só o card de hoje tem botão; nas linhas, o toque na célula basta.
- Eyebrow do destaque: "Semana 3 de 8 · Construção". Para Sessão de teste, troque por selo `lake` "Sessão de teste".
- Metadados: duração estimada e distância total, separados por " · ".
- Dia de descanso aparece como linha em `ink-3`, sem perfil e sem selo.
