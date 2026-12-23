# Distribuição com conta Apple paga (Apple Developer Program)

O Rowmie deixou de ser um app de uso pessoal e será vendido para o público internacional. Decidimos aderir ao Apple Developer Program, porque App Store, TestFlight, assinaturas e Sign in with Apple exigem a conta paga. Esta decisão substitui a [ADR 0003](0003-conta-apple-gratuita.md).

## Consequences

- A conta **ainda não está ativa** (LUC-123). Até lá, valem as limitações da conta gratuita: o app expira a cada 7 dias, e os recursos acima não podem ser testados de ponta a ponta.
- Recursos exclusivos do programa pago deixam de ser proibidos no projeto.
- A anuidade passa a ser um custo fixo. Se ela não for renovada, o app sai da App Store.
- O bundle ID não pode mudar depois da publicação, então a troca de nome precisa terminar antes (LUC-122).
