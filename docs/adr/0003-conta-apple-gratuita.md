# Distribuição com conta Apple gratuita (Personal Team)

**Status:** substituída pela [ADR 0006](0006-conta-apple-paga.md).

O app é instalado via Xcode com uma conta Apple gratuita, sem o Apple Developer Program pago (≈ R$ 500/ano), por decisão de custo para um app de uso pessoal. Isso é uma restrição de projeto que não aparece no código: o app (iPhone e Watch) expira a cada 7 dias e precisa ser reinstalado pelo Xcode, não há TestFlight, e capacidades exclusivas do programa pago (ex.: iCloud/CloudKit, push) ficam fora de alcance.

## Consequences

- Nenhuma feature pode depender de capacidades exclusivas do programa pago; antes de adotar uma capacidade nova, conferir a tabela "Supported capabilities" da Apple.
- O suporte a HealthKit e ao app de Watch na conta gratuita precisa ser confirmado logo no início, com um protótipo instalado no aparelho real.
- Reinstalar por cima mantém os dados locais; **apagar o app apaga tudo**, pois não há backend nem iCloud.
