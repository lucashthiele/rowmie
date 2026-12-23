# Login obrigatório, com Google, Apple ou código por e-mail

Planos e progresso pertencem à conta do atleta, que só acessa os próprios dados e precisa recuperá-los ao trocar de iPhone. Decidimos exigir login no fim do onboarding, antes de criar o Plano, com três métodos: Google, Apple ou um código de 6 dígitos enviado por e-mail. Isso substitui o login anônimo e o modo só local da [ADR 0004](0004-firebase-como-persistencia.md); o Firestore continua como persistência.

## Considered Options

- **Conta anônima com login opcional**: menos atrito, mas mantém Treinos sem dono, risco de perda ao trocar de aparelho e a migração de uma conta para a outra.
- **Login na primeira tela**: mais simples, mas pede a conta antes de mostrar o valor do app.
- **Link de acesso por e-mail**: o Firebase Auth já oferece, sem servidor próprio. Falha com mais facilidade, porque o link precisa abrir no mesmo iPhone. Como o login é obrigatório, preferimos o caminho mais previsível.

## Consequences

- O código por e-mail traz o primeiro código de servidor do projeto: funções para gerar e validar o código, com validade curta e limite de tentativas, e um serviço de envio. As funções exigem o plano pago por uso do Firebase.
- O primeiro login exige internet. Depois dele, o app continua utilizável offline.
- As respostas do onboarding ficam só no aparelho até o login. Quem já tem conta pode entrar logo no início.
- Sair e entrar com outra conta não pode mostrar os dados da anterior, inclusive os guardados no aparelho.
- O app precisa oferecer a exclusão da conta e de todos os seus dados.
- A diretriz 5.1.1(v) da App Store restringe o login obrigatório em apps sem recursos ligados à conta. A justificativa é que Planos e progresso são salvos e recuperados por conta, mas a decisão na revisão é da Apple.
- O código ainda usa login anônimo e modo local até a LUC-138.
