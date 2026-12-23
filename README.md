# Rowmie

App iOS de uso pessoal para treinar na remadora **Bolin HCJ-CK06**, no estilo do Runna: planos de treino por semana, execução guiada com métricas ao vivo e histórico de progresso.

> Projeto pessoal, em fase de protótipo. Os dados persistem no Firebase (Firestore + login anônimo); sem o `GoogleService-Info.plist` o app roda em modo local ([ADR 0004](docs/adr/0004-firebase-como-persistencia.md)).

## Principais recursos (v1)

- **Planos** gerados a partir de um catálogo (5000 m, 2000 m, resistência) ou montados do zero, com periodização e semanas de recuperação.
- **Sessões** compostas por Blocos (aquecimento, trabalho, descanso, desaquecimento) com alvos de pace, stroke rate ou zona de FC.
- **Treino ao vivo** conectado à remadora via Bluetooth (FTMS), com avisos de voz em pt-BR, pausa automática e retomada.
- **Apple Watch** como sensor de frequência cardíaca.
- **Histórico e progresso**: gráficos, aderência semanal e recordes pessoais.
- Integração com **Apple Health** e **Apple Calendar**, e backup em JSON no app Arquivos.

## Stack

- SwiftUI, iOS 18+
- Firebase: Cloud Firestore + Auth anônimo (persistência, com cache offline); fallback local em JSON
- CoreBluetooth (FTMS), HealthKit, EventKit
- Distribuição via Xcode com conta Apple gratuita (reinstalação a cada 7 dias)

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
- ADRs: [Watch como sensor de FC](docs/adr/0001-watch-como-sensor-de-fc.md) · [Calendário de mão única](docs/adr/0002-calendario-mao-unica.md) · [Conta Apple gratuita](docs/adr/0003-conta-apple-gratuita.md)

## Como rodar

Antes de tudo, baixe o design system: `git submodule update --init`.

1. Abra `rowmie.xcodeproj` no Xcode.
2. Selecione seu iPhone como destino e configure seu Apple ID em *Signing & Capabilities*.
3. Rode o app (⌘R). Com conta gratuita, reinstale a cada 7 dias.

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

A [CI](.github/workflows/ci.yml) roda a cada PR e a cada push na `main`: compila e testa o app iOS, verifica a cobertura e compila o app do Watch.

## Firebase

1. No [console do Firebase](https://console.firebase.google.com), crie um projeto e adicione um app iOS com o bundle id `com.lucashthiele.rowna`.
2. Baixe o `GoogleService-Info.plist` e coloque em `rowmie/` (o arquivo é ignorado pelo git).
3. *Authentication → Sign-in method*: ative **Anônimo**.
4. *Firestore Database*: crie o banco (modo produção) e publique `firebase/firestore.rules`.

Sem o plist, o app roda em modo local (arquivos JSON no aparelho). Os dados ficam em `users/{uid}/…`.

## Código e idioma

Interface e avisos de voz em pt-BR; código em inglês.

## Apple Watch (target watchOS)

O projeto tem um segundo target/scheme, `rowmie Watch` (bundle id `com.lucashthiele.rowna.watchkitapp`, watchOS 27.2, app standalone), cujo ponto de entrada é `rowmie Watch/RowmieWatchApp.swift` exibindo `AppleWatchView`. Ele compila apenas `rowmie Watch/` e `AppleWatchView.swift`/`AppleWatchModels.swift` de `rowmie/Features/AppleWatch` (membership por arquivo em `rowmie.xcodeproj/project.xcproj`); o target iOS `rowmie` continua compilando a pasta inteira, sem alterações. Para compilar: `xcodebuild -scheme "rowmie Watch" -destination 'generic/platform=watchOS Simulator' build`; para rodar, escolha o scheme `rowmie Watch` no Xcode com um simulador de Apple Watch.
