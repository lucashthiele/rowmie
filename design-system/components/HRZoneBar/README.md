# HRZoneBar

Cinco segmentos Z1–Z5 com a zona atual em altura e cor plenas; as demais ficam baixas e esmaecidas.

**SwiftUI:** `HStack(alignment: .bottom, spacing: 3)` de `RoundedRectangle(cornerRadius: 3)` em `zone-1`…`zone-5`, ativo com 22 pt de altura e opacidade 1, demais 8 pt a 30 %. `accessibilityValue("Zona 4, 158 batimentos")`.

**Você fornece:** FC atual (do Apple Watch) e os limites das zonas, calculados de FC de repouso e FC máxima (Apple Health).

- Rótulos Z1–Z5 abaixo, o ativo em `ink`.
- Sem FC (Watch desconectado): segmentos todos baixos e o tile mostra "—".
- No Resumo, a mesma faixa vira barras de tempo em cada zona.
