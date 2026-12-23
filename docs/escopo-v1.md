# Rowmie — Escopo da v1

App iOS de treino em remadora indoor para o público internacional, no estilo do Runna: planos que se adaptam ao atleta, em remos FTMS e Concept2 (PM5). Termos em **negrito** seguem o [GLOSSARY.md](GLOSSARY.md); decisões de arquitetura estão em [adr/](adr/).

## Público

- Atleta principal: quem rema em casa ou na academia para condicionamento, iniciante ou intermediário, e quer um plano pronto.
- O atleta competitivo de Concept2 pode usar o app, mas não define o escopo da v1. A escolha será testada nas entrevistas (LUC-140).

## Plataforma

- App nativo em SwiftUI, iOS 18+, com app companheiro no Apple Watch.
- Dados no Cloud Firestore, com uso offline ([ADR 0004](adr/0004-firebase-como-persistencia.md)).
- Distribuição pela App Store, com beta no TestFlight e conta Apple paga ([ADR 0006](adr/0006-conta-apple-paga.md)).
- Código em inglês.

## Idiomas e unidades

- Interface e **Avisos de voz** em inglês (principal) e pt-BR (secundário). O app segue o idioma do iPhone; nos demais idiomas, usa inglês.
- Unidades iguais para todos: metros, pace min:s/500 m, spm e kcal. Só o peso varia, em kg ou lb.
- A unidade de peso é sugerida no onboarding pela região do iPhone e pode ser trocada nos Ajustes.

## Conta

- Login obrigatório no fim do onboarding, antes de criar o Plano: Google, Apple ou código de 6 dígitos por e-mail ([ADR 0007](adr/0007-login-obrigatorio.md)). Quem já tem conta pode entrar logo no início.
- Planos e progresso pertencem à conta: cada atleta só acessa os próprios e os recupera em outro aparelho.
- Exclusão da conta e de todos os dados pelo app.

## Planejamento

- Um único **Plano** ativo por vez; planos encerrados ficam no histórico.
- Duas origens de Plano:
  - **Catálogo**: escolher um **Modelo de plano** e informar dias da semana e data de início ou final. O atleta pode marcar que a data final é de uma **Prova**. Modelos são arquivos de dados declarativos — adicionar um novo não exige mudar o gerador.
  - **Personalizado**: montar do zero, semana a semana; ou editar qualquer Sessão de um Plano gerado.
- Catálogo inicial: Iniciante — primeiros 5000 m (6 sem.); 2000 m — melhorar o tempo (8 sem.); Resistência/condicionamento (contínuo). Cada um com variações de frequência semanal.
- Geração por regras com periodização (base → construção → pico → polimento) e semana de recuperação a cada 3–4 semanas. Sem IA.
- **Sessão** = sequência de **Blocos** (aquecimento, trabalho, descanso, desaquecimento), por tempo ou distância, com **Repetições** e **Alvo** opcional: pace relativo ao **Pace de referência**, **Stroke rate** ou **Zona de FC**. Nível de resistência da remadora aparece só como instrução em texto.
- Alvos de pace são guardados sempre relativos ao Pace de referência (o editor mostra em absoluto). Sessões já realizadas congelam o alvo absoluto do dia.

## Pace de referência

- O Plano começa com uma **Sessão de teste** de 2000 m, obrigatória se ainda não houver Pace de referência (removível caso contrário).
- Atualizado por Sessões de teste periódicas ou por entrada manual. Nunca automaticamente a partir de outros Treinos.
- Ao mudar, todas as Sessões futuras se recalibram.

## Plano adaptativo

O app propõe um **Ajuste do Plano** em duas situações, por regras simples e sem IA. Sempre explica o que muda e por quê, e o atleta pode recusar. Os limites que disparam cada ajuste são definidos na LUC-137.

- **Desempenho**: se o atleta fica repetidamente acima ou abaixo do Alvo, o app propõe mudar os Alvos das próximas Sessões, sem tocar no Pace de referência. Se o padrão continuar, sugere antecipar uma Sessão de teste. Um novo Pace de referência zera o ajuste acumulado.
- **Ausência maior**: após vários dias sem treinar, o app pergunta como seguir:
  - **Readequar o Plano atual**: replaneja as Sessões e leva a data final para a frente. Se houver Prova, replaneja até a mesma data. O Plano contínuo não tem data final, então só as Sessões mudam.
  - **Começar um Plano novo**: o atual é encerrado.

## Agenda

- Sessão perdida isolada: ao abrir o app, sugestão de mover para um dia livre da mesma semana ou pular, sem empurrar a semana. Ausências maiores seguem o Plano adaptativo. Sessão de teste perdida sempre gera sugestão de remarcar.
- Status: realizada (todos os Blocos de trabalho cumpridos, dentro ou fora do Alvo), parcial, pulada, pendente.

## Remos suportados

- Dois protocolos: FTMS e o protocolo próprio do Concept2 PM5 ([ADR 0005](adr/0005-suporte-ftms-e-pm5.md)). PM3 e PM4 não têm Bluetooth.
- Qualquer remo FTMS pode conectar, mas só as **Remadoras compatíveis** são garantidas: o PM5 e os modelos FTMS aprovados no beta (LUC-144), em uma lista publicada.
- Em um modelo fora da lista, o app avisa que ele não foi testado. Se faltar o mínimo para medir distância e ritmo, informa que não é compatível.
- Campos que o remo não enviar (ex.: pace, potência) são calculados no app.
- O app não promete "qualquer remo com Bluetooth".

## Treino

- O iPhone conecta à **Remadora** via Bluetooth (ver Remos suportados).
- A Remadora pode aceitar só uma conexão por vez: outro app conectado (ex.: Kinomap) pode impedir a leitura.
- Tela no iPhone: Bloco atual, restante, pace atual × Alvo, stroke rate, FC, próximo Bloco.
- Avisos de voz por cima da música: troca de Bloco, contagem regressiva, desvio do Alvo, resumo periódico opcional.
- Apple Watch apenas como sensor de FC ao vivo ([ADR 0001](adr/0001-watch-como-sensor-de-fc.md)).
- **Pausa automática** após ~5 s sem golpes (exceto em descanso) e em desconexão da remadora, com reconexão automática e distância acumulada sem zerar.
- O Treino é salvo durante a execução; se o app fechar, oferece retomar ou encerrar.
- **Treino livre** possível a qualquer momento, sem afetar o Plano.

## Histórico e progresso

- Lista de Treinos com gráficos de pace, stroke rate e FC, e cada Bloco comparado ao Alvo.
- **Aderência** semanal ao Plano.
- Tendências: volume semanal, evolução do Pace de referência, **Recordes pessoais** (500 m, 2000 m, 5000 m, 30 min).

## Apple Health

- Grava: um treino de remo indoor por Treino (duração, distância, energia, FC), com Blocos como segmentos. Nunca dois registros duplicados.
- Lê: FC de repouso, FC máxima (ou idade), peso.
- Fora da v1: importar treinos de outros apps; usar sono/HRV.

## Apple Calendar

- Calendário dedicado "Rowmie"; cada Sessão vira um evento com resumo dos Blocos.
- Mão única, app → calendário ([ADR 0002](adr/0002-calendario-mao-unica.md)).
- Horário do evento vem dos Ajustes: horário padrão geral com exceção opcional por dia da semana; ajustável por Sessão. Mudar o padrão afeta só Sessões futuras não editadas à mão.

## Backup

- Backup automático em JSON no app Arquivos (pasta escolhida uma vez) a cada Treino concluído, mais exportar/importar manual nos Ajustes.

## Requisitos de lançamento

- Assinatura mensal e anual, com teste grátis. Preço e recursos gratuitos **a confirmar**, após as entrevistas (LUC-140, LUC-142).
- Login e exclusão de conta (LUC-138).
- Política de privacidade e termos em inglês e pt-BR (LUC-143).
- Checklist de segurança concluído (LUC-149).
- Beta com PM5 e remos FTMS de marcas diferentes (LUC-144).

## Riscos a eliminar primeiro

1. Confirmar que a Bolin HCJ-CK06, o remo de teste, expõe FTMS (serviço `0x1826`, característica `0x2AD1`) e quais campos envia (LUC-125).
2. Testar o adaptador em um PM5 real (LUC-129).
3. Medir a disposição a pagar, já que há boas opções gratuitas (LUC-139, LUC-140).
4. Confirmar HealthKit e app de Watch no aparelho real.

Observação: a Apple pode questionar o login obrigatório na revisão; a justificativa está na [ADR 0007](adr/0007-login-obrigatorio.md).

## Fora da v1

App de Watch como segunda tela; sincronização com o Logbook da Concept2 (depende da LUC-141); curva de força; pace em watts; geração por IA; sincronização bidirecional do calendário; múltiplos planos simultâneos; maratonas de remo e cross-training no catálogo.
