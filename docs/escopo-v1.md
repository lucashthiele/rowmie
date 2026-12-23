# Rowmie — Escopo da v1

App iOS de uso pessoal para treinar na remadora Bolin HCJ-CK06, no estilo do Runna. Termos em **negrito** seguem o [GLOSSARY.md](GLOSSARY.md); decisões de arquitetura estão em [adr/](adr/).

## Plataforma

- App nativo em SwiftUI, iOS 18+, com app companheiro no Apple Watch.
- Dados locais em SwiftData. Sem backend, sem login, sem nuvem.
- Distribuição via Xcode com conta Apple gratuita: reinstalação a cada 7 dias ([ADR 0003](adr/0003-conta-apple-gratuita.md)).
- Interface e **Avisos de voz** em pt-BR; unidades em metros, pace min:s/500 m, spm, kcal, kg. Código em inglês.

## Planejamento

- Um único **Plano** ativo por vez; planos encerrados ficam no histórico.
- Duas origens de Plano:
  - **Catálogo**: escolher um **Modelo de plano** e informar dias da semana e data de início/prova. Modelos são arquivos de dados declarativos — adicionar um novo não exige mudar o gerador.
  - **Personalizado**: montar do zero, semana a semana; ou editar qualquer Sessão de um Plano gerado.
- Catálogo inicial: Iniciante — primeiros 5000 m (6 sem.); 2000 m — melhorar o tempo (8 sem.); Resistência/condicionamento (contínuo). Cada um com variações de frequência semanal.
- Geração por regras com periodização (base → construção → pico → polimento) e semana de recuperação a cada 3–4 semanas. Sem IA e sem ajuste automático por desempenho na v1.
- **Sessão** = sequência de **Blocos** (aquecimento, trabalho, descanso, desaquecimento), por tempo ou distância, com **Repetições** e **Alvo** opcional: pace relativo ao **Pace de referência**, **Stroke rate** ou **Zona de FC**. Nível de resistência da remadora aparece só como instrução em texto.
- Alvos de pace são guardados sempre relativos ao Pace de referência (o editor mostra em absoluto). Sessões já realizadas congelam o alvo absoluto do dia.

## Pace de referência

- O Plano começa com uma **Sessão de teste** de 2000 m, obrigatória se ainda não houver Pace de referência (removível caso contrário).
- Atualizado por Sessões de teste periódicas ou por entrada manual. Nunca automaticamente a partir de outros Treinos.
- Ao mudar, todas as Sessões futuras se recalibram.

## Agenda

- Sessão perdida: ao abrir o app, sugestão de mover para um dia livre da mesma semana ou pular. Nunca empurra a semana. Sessão de teste perdida sempre gera sugestão de remarcar.
- Status: realizada (todos os Blocos de trabalho cumpridos, dentro ou fora do Alvo), parcial, pulada, pendente.

## Treino

- O iPhone conecta à remadora via Bluetooth (provavelmente FTMS — **a confirmar** com nRF Connect, serviço `0x1826`/`0x2AD1`). Campos que a remadora não enviar (ex.: pace, potência) são calculados no app.
- A remadora aceita uma conexão por vez: Kinomap e Rowmie não leem simultaneamente.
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

## Riscos a eliminar primeiro

1. Confirmar que a HCJ-CK06 expõe FTMS e quais campos do Rower Data ela envia.
2. Confirmar HealthKit e app de Watch funcionando com conta Apple gratuita, num protótipo instalado no aparelho real.

## Fora da v1

App de Watch como segunda tela; ajuste automático do plano por desempenho; geração por IA; sincronização bidirecional do calendário; múltiplos planos simultâneos; maratonas de remo e cross-training no catálogo.
