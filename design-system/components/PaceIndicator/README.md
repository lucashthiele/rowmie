# PaceIndicator

Régua horizontal com a faixa do Alvo de pace e um marcador no pace atual, mais o estado em palavra (No alvo, Lento, Rápido demais).

**SwiftUI:** `Gauge(value:in:)` com `.gaugeStyle(.accessoryLinear)` não desenha faixa; use um `Canvas` ou `GeometryReader` com `Capsule` de trilho (`surface-2`), faixa `positive-soft` com contorno `positive` e marcador `ink` de 6 × 26 pt. Escala: Alvo ± 6 s, mais rápido à esquerda. Estado com `Label` + SF Symbol.

**Você fornece:** pace atual (média móvel de 3 golpes, para não tremer) e a faixa do Alvo.

- Estado: `positive` "No alvo" (`checkmark`), `caution` "Lento" (`arrow.up`), `info` "Rápido demais" (`arrow.down`).
- O desvio vira Aviso de voz só após 10 s fora da faixa — não a cada golpe.
- Sem Alvo de pace no Bloco: esconda o indicador, não mostre faixa vazia.
