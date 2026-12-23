# Rowmie

App iOS de treino em remadora indoor, no estilo do Runna: planos que se adaptam ao atleta, execução guiada com métricas ao vivo e histórico de progresso, em remos FTMS e Concept2 (PM5).

> Em fase de protótipo: parte dos recursos abaixo ainda é só interface ou está planejada. Hoje os dados persistem no Firebase (Firestore + login anônimo); sem o `GoogleService-Info.plist` o app roda em modo local ([ADR 0004](docs/adr/0004-firebase-como-persistencia.md)). O login obrigatório está planejado ([ADR 0007](docs/adr/0007-login-obrigatorio.md)).

## Principais recursos (v1)

- **Planos** gerados a partir de um catálogo (5000 m, 2000 m, resistência) ou montados do zero, com periodização e semanas de recuperação.
- **Plano adaptativo**: o app propõe ajustes por desempenho e após ausências, e o atleta decide.
- **Sessões** compostas por Blocos (aquecimento, trabalho, descanso, desaquecimento) com alvos de pace, stroke rate ou zona de FC.
- **Treino ao vivo** conectado à remadora via Bluetooth (FTMS e PM5), com avisos de voz em inglês e pt-BR, pausa automática e retomada.
- **Apple Watch** como sensor de frequência cardíaca.
- **Histórico e progresso**: gráficos, aderência semanal e recordes pessoais.
- Integração com **Apple Health** e **Apple Calendar**, e backup em JSON no app Arquivos.

## Stack

- SwiftUI, iOS 18+
- Firebase: Cloud Firestore + Auth anônimo (persistência, com cache offline); fallback local em JSON
- CoreBluetooth (FTMS e PM5), HealthKit, EventKit
- Distribuição planejada pela App Store, com conta Apple paga ([ADR 0006](docs/adr/0006-conta-apple-paga.md)); até ela ser ativada, via Xcode com conta gratuita

## Estrutura

| Pasta | Conteúdo |
|---|---|
| `rowmie/` | Código-fonte do app (SwiftUI) |
| `rowmieTests/` | Testes automatizados (Swift Testing) |
| `rowmie.xcodeproj/` | Projeto Xcode |
| `design-system/` | Tokens, componentes e protótipos HTML das telas ([README](design-system/README.md)). Submódulo do repo [rowmie-design-system](https://github.com/lucashthiele/rowmie-design-system) |
| `docs/` | Escopo, telas, glossário e decisões de arquitetura |

## Documentação

- [Escopo da v1](docs/escopo-v1.md)
- [Inventário de telas](docs/telas.md)
- [Glossário](docs/GLOSSARY.md)
- ADRs: [Watch como sensor de FC](docs/adr/0001-watch-como-sensor-de-fc.md) · [Calendário de mão única](docs/adr/0002-calendario-mao-unica.md) · [Conta Apple gratuita](docs/adr/0003-conta-apple-gratuita.md) (substituída) · [Firebase como persistência](docs/adr/0004-firebase-como-persistencia.md) · [Suporte a FTMS e PM5](docs/adr/0005-suporte-ftms-e-pm5.md) · [Conta Apple paga](docs/adr/0006-conta-apple-paga.md) · [Login obrigatório](docs/adr/0007-login-obrigatorio.md)

## Como rodar

Antes de tudo, baixe o design system: `git submodule update --init`.

1. Abra `rowmie.xcodeproj` no Xcode.
2. Selecione seu iPhone como destino e configure seu Apple ID em *Signing & Capabilities*.
3. Rode o app (⌘R). Enquanto a conta paga não estiver ativa, reinstale a cada 7 dias.

## Testes

No Xcode, ⌘U com o scheme `rowmie`. No terminal, com verificação de cobertura:

```sh
rm -rf .build/tests.xcresult
xcodebuild test -project rowmie.xcodeproj -scheme rowmie \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=27.2' \
  -parallel-testing-worker-count 1 -resultBundlePath .build/tests.xcresult
scripts/check_coverage.py .build/tests.xcresult
```

A cobertura da lógica precisa ficar acima de 90%. Views, tokens de design, adaptadores do Firebase, cores, ícones e dados de exemplo ficam fora da conta; as regras estão em `scripts/check_coverage.py`. Durante os testes o app não inicia o Firebase nem a interface (`AppLaunchMode`).

A [CI](.github/workflows/ci.yml) roda a cada PR e a cada push na `main`: compila e testa o app iOS, verifica a cobertura e as traduções, e compila o app do Watch.

## Firebase

1. No [console do Firebase](https://console.firebase.google.com), crie um projeto e adicione um app iOS com o bundle id `com.lucashthiele.rowmie`.
2. Baixe o `GoogleService-Info.plist` e coloque em `rowmie/` (o arquivo é ignorado pelo git).
3. Em `firebase/`, ajuste o ID do projeto em `.firebaserc` e rode `firebase deploy --only firestore,auth`. O comando cria o banco na região `nam5` (não dá para mudar depois), publica as regras e ativa o login **Anônimo**.

Sem o plist, o app roda em modo local (arquivos JSON no aparelho). Os dados ficam em `users/{uid}/…`.

## Código e idioma

Interface e avisos de voz em inglês (principal) e pt-BR (secundário). O app segue o idioma do iPhone; nos demais idiomas, usa inglês. Código em inglês.

- **Textos:** escreva em inglês no código (`Text("Save")` ou `String(localized: "Save")`) e traduza em `rowmie/Localizable.xcstrings`, que também atende o Watch. Os termos dos dois idiomas estão no [glossário](docs/GLOSSARY.md).
- **Datas, números e semana:** use `RWFormat` (`rowmie/Shared/RWFormat.swift`), que segue a região do iPhone, inclusive o primeiro dia da semana.
- **Dados gravados:** compare tipos, nunca textos exibidos. O que o app gera é traduzido ao mostrar; o que o atleta digitou fica como está.
- **Testes:** rodam em inglês e na região EUA; `withRegion` testa outras regiões.

`scripts/check_translations.py` acusa texto sem tradução e português no código. Depois de compilar o app iOS com `-derivedDataPath .build/derived`, acrescente `--build .build/derived` para achar também textos fora do catálogo.

## Apple Watch (target watchOS)

O projeto tem um segundo target/scheme, `rowmie Watch` (bundle id `com.lucashthiele.rowmie.watchkitapp`, watchOS 27.2, app standalone), cujo ponto de entrada é `rowmie Watch/RowmieWatchApp.swift` exibindo `AppleWatchView`. Ele compila apenas `rowmie Watch/`, `AppleWatchView.swift`/`AppleWatchModels.swift` de `rowmie/Features/AppleWatch` e o catálogo de textos `rowmie/Localizable.xcstrings` (membership por arquivo em `rowmie.xcodeproj/project.xcproj`); o target iOS `rowmie` continua compilando a pasta inteira, sem alterações. Para compilar: `xcodebuild -scheme "rowmie Watch" -destination 'generic/platform=watchOS Simulator' build`; para rodar, escolha o scheme `rowmie Watch` no Xcode com um simulador de Apple Watch.
