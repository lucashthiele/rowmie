# Dois adaptadores Bluetooth: FTMS e PM5

O Rowmie atende donos de remos FTMS e de Concept2 (PM5). Decidimos ter um modelo comum de métricas, independente do protocolo, alimentado por dois adaptadores: um para o padrão FTMS e outro para o protocolo próprio do PM5. O PM5 usa **sempre** o protocolo da Concept2, mesmo que também anuncie FTMS: é o único que a Concept2 documenta ([especificação](https://cms.concept2.com/sites/default/files/2024-05/PM5_CSAFECommunicationDefinition_0.pdf)), e o PM5 é um dos remos que o app garante.

## Considered Options

- **Só FTMS, inclusive para o PM5**: há relatos de PM5 conectado por FTMS ([PeloBuddy](https://www.pelobuddy.com/third-party-rowers-ftms/)), e um leitor do site cita firmware acima de 150 como requisito. Não encontramos confirmação oficial, e o [histórico de firmware](https://www.concept2.com/support/monitors/pm5/firmware-timeline) não menciona FTMS. A garantia dependeria de algo não documentado.
- **FTMS primeiro, adaptador próprio só se o teste com um PM5 real falhar**: economizaria um adaptador, com o mesmo problema.
- **Aceitar só modelos testados**: afastaria os donos de remos mais baratos, o grupo menos atendido pelos concorrentes.

## Consequences

- O resto do app depende só do modelo comum. Campos que o remo não envia são calculados no app.
- Qualquer remo FTMS pode conectar, mas só o PM5 e os modelos da lista de compatíveis são garantidos. Fora da lista, o app avisa que o modelo não foi testado. Sem o mínimo para medir distância e ritmo, informa que o remo não é compatível.
- PM3 e PM4 ficam fora, por não terem Bluetooth.
- Ainda não está confirmado que a Bolin HCJ-CK06, o remo de teste do projeto, usa FTMS (LUC-125).
