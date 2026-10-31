# ConnectionPill

Pílula com o estado de um dispositivo do Treino: a Remadora (Bluetooth FTMS) ou o Apple Watch (FC).

**SwiftUI:** `Label` em `Capsule` `surface-2`, altura 28; símbolo colorido pelo estado. Toque abre um sheet com detalhes e "Reconectar".

**Você fornece:** o dispositivo e seu estado (conectado, conectando, desconectado) e um detalhe curto.

- Conectado: símbolo `positive`, detalhe em `ink-2` ("FTMS", "158 bpm").
- Conectando: símbolo `caution`, detalhe "conectando…" — inclusive durante a reconexão automática com Pausa automática ativa.
- Desconectado: pílula inteira em `danger-soft`/`danger` com "toque para reconectar".
- Fica no topo da tela de Treino e na tela de preparo antes de "Começar". Fora disso, não aparece.
