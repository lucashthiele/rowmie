# Apple Watch como sensor de frequência cardíaca

A remadora (Bolin HCJ-CK06) não mede frequência cardíaca, e o usuário quer FC ao vivo usando o Apple Watch que já possui. Decidimos ter um app companheiro no Watch com papel **apenas de sensor**: ele roda a sessão de treino (necessária para FC contínua) e envia a FC ao iPhone; não mostra blocos, alvos nem controles. O iPhone é a tela principal e o único conectado à remadora. No Apple Health sai um único treino de remo, com a FC do Watch e a distância/energia vindas da remadora — nunca dois treinos duplicados.

## Considered Options

- **Só iPhone, FC lida do Health depois do treino**: sem FC ao vivo.
- **Cinta cardíaca BLE**: o usuário não tem e não quer outro dispositivo.
- **Watch como segunda tela (bloco atual, alvos, vibração em troca de bloco)**: rejeitado — o usuário não olha o relógio durante o treino; complexidade sem retorno.
- **Watch independente conectado à remadora**: BLE do Watch com FTMS é frágil e duplicaria toda a lógica de treino.
