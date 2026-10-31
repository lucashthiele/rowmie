# Rowna

App iOS de uso pessoal para treinar na remadora **Bolin HCJ-CK06**, no estilo do Runna: planos de treino por semana, execução guiada com métricas ao vivo e histórico de progresso.

> Projeto pessoal, em fase de planejamento/protótipo. A v1 não tem backend, login nem nuvem.

## Principais recursos (v1)

- **Planos** gerados a partir de um catálogo (5000 m, 2000 m, resistência) ou montados do zero, com periodização e semanas de recuperação.
- **Sessões** compostas por Blocos (aquecimento, trabalho, descanso, desaquecimento) com alvos de pace, stroke rate ou zona de FC.
- **Treino ao vivo** conectado à remadora via Bluetooth (FTMS), com avisos de voz em pt-BR, pausa automática e retomada.
- **Apple Watch** como sensor de frequência cardíaca.
- **Histórico e progresso**: gráficos, aderência semanal e recordes pessoais.
- Integração com **Apple Health** e **Apple Calendar**, e backup em JSON no app Arquivos.

## Stack

- SwiftUI, iOS 18+
- SwiftData (armazenamento local)
- CoreBluetooth (FTMS), HealthKit, EventKit
- Distribuição via Xcode com conta Apple gratuita (reinstalação a cada 7 dias)

## Estrutura

| Pasta | Conteúdo |
|---|---|
| `rowna/` | Código-fonte do app (SwiftUI) |
| `rowna.xcodeproj/` | Projeto Xcode |
| `design-system/` | Tokens, componentes e protótipos HTML das telas ([README](design-system/README.md)) |
| `docs/` | Escopo, telas, glossário e decisões de arquitetura |

## Documentação

- [Escopo da v1](docs/escopo-v1.md)
- [Inventário de telas](docs/telas.md)
- [Glossário](docs/GLOSSARY.md)
- ADRs: [Watch como sensor de FC](docs/adr/0001-watch-como-sensor-de-fc.md) · [Calendário de mão única](docs/adr/0002-calendario-mao-unica.md) · [Conta Apple gratuita](docs/adr/0003-conta-apple-gratuita.md)

## Como rodar

1. Abra `rowna.xcodeproj` no Xcode.
2. Selecione seu iPhone como destino e configure seu Apple ID em *Signing & Capabilities*.
3. Rode o app (⌘R). Com conta gratuita, reinstale a cada 7 dias.

## Código e idioma

Interface e avisos de voz em pt-BR; código em inglês.

## Apple Watch (target watchOS)

O projeto tem um segundo target/scheme, `rowna Watch` (bundle id `com.lucashthiele.rowna.watchkitapp`, watchOS 27.2, app standalone), cujo ponto de entrada é `rowna Watch/RownaWatchApp.swift` exibindo `AppleWatchView`. Ele compila apenas `rowna Watch/` e `AppleWatchView.swift`/`AppleWatchModels.swift` de `rowna/Features/AppleWatch` (membership por arquivo em `rowna.xcodeproj/project.xcproj`); o target iOS `rowna` continua compilando a pasta inteira, sem alterações. Para compilar: `xcodebuild -scheme "rowna Watch" -destination 'generic/platform=watchOS Simulator' build`; para rodar, escolha o scheme `rowna Watch` no Xcode com um simulador de Apple Watch.
