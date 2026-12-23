# Rowmie

App iOS (SwiftUI) de treino para remadora, com target watchOS. Stack e estrutura
no [README](README.md); termos do domínio no [glossário](docs/GLOSSARY.md);
decisões de arquitetura em `docs/adr/`.

## Implementação

- Implemente com a skill `/mattpocock-skills:tdd`. Os pontos de teste (seams) que
  ela pede para confirmar entram no plano da issue, para eu aprovar tudo junto.
- Siga o design system em toda mudança de interface. Antes de mexer em UI, leia
  `design-system/README.md`, `design-system/swiftui.md` e o README de cada
  componente afetado em `design-system/components/`.
  - Use os tokens de `rowmie/Shared/RWTheme.swift` (`RW`) e os componentes
    existentes, sem cor, fonte ou espaçamento avulso.
  - `design-system/` é um submódulo. Se a pasta estiver vazia (worktree nova),
    rode `git submodule update --init`.
  - Se o design system não cobrir o caso, pergunte antes de criar algo novo.

## Antes de commitar

- Rode a suíte de testes completa. Só commite se ela passar sem nenhuma falha.
- Não pule, desative nem afrouxe um teste para ele passar.
- Se os testes não puderem rodar, não commite: me avise e diga o motivo.

## Ao terminar

1. Mova a issue para **In Review** no Linear.
2. Resuma o que foi feito e o resultado dos testes.
3. **Pare.** Só abra o PR quando eu disser explicitamente para abrir.
4. Quando eu disser, escreva o PR com a skill `/mattpocock-skills:pr`.
