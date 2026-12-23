# Rowmie

App iOS de treino em remadora indoor, para quem rema por condicionamento e quer um plano pronto: monta planos que se adaptam ao atleta, guia e registra as sessões lendo os dados da remadora.

## Linguagem

### Planejamento

**Plano** (Plan):
O conjunto de Sessões de um atleta, distribuídas em semanas com datas, rumo a um objetivo; começa por uma Sessão de teste, obrigatória enquanto não houver Pace de referência. Só existe um Plano **ativo** por vez; os demais ficam **encerrados** no histórico.
_Evitar_: programa, ciclo, rotina

**Modelo de plano** (Plan Template):
Uma estrutura reutilizável do catálogo (quais sessões, em que semana, com quais blocos) com alvos relativos, que vira um Plano ao ser aplicada ao pace de referência, aos dias da semana e às datas do atleta.
_Evitar_: template, plano pronto, plano pré-definido

**Pace de referência** (Reference Pace):
O ritmo por 500 m que representa o nível atual do atleta, derivado do seu tempo nos 2000 m; todos os alvos de pace de um Plano são expressos em relação a ele.
_Evitar_: pace base, pace atual, nível

**Sessão** (Session):
Um treino previsto no Plano, com data, estrutura e alvos. Status: **pendente**; **realizada** (todos os Blocos de trabalho cumpridos, dentro ou fora do Alvo); **parcial** (encerrada após ao menos um Bloco de trabalho); **pulada** (nenhum Bloco de trabalho feito).
_Evitar_: treino (para o que é planejado), aula, workout

**Sessão de teste** (Test Session):
Uma Sessão de esforço máximo em distância padrão (ex.: 2000 m) cujo resultado redefine o Pace de referência.
_Evitar_: avaliação, benchmark, time trial

**Bloco** (Block):
Um trecho de uma Sessão com tipo (aquecimento, trabalho, descanso, desaquecimento), duração por tempo ou distância e alvo opcional.
_Evitar_: etapa, fase, segmento, intervalo

**Repetição** (Repeat):
Um grupo de Blocos executado N vezes seguidas, como "4× [1000 m trabalho + 2 min descanso]".
_Evitar_: série, set, loop

**Rodagem** (Steady Row):
Uma Sessão contínua, em ritmo leve e constante, medida em minutos.
_Evitar_: longo, contínuo

**Intervalos** (Intervals):
Uma Sessão formada por uma Repetição de Blocos de trabalho e descanso, como "4 × 1000 m".
_Evitar_: intervalado

**Tiro** (Interval):
Cada Bloco de trabalho feito num Treino, numerado na ordem ("Tiro 1").
_Evitar_: série, volta

**Polimento** (Taper):
A fase final do Plano, com carga reduzida antes da Prova ou do fim.
_Evitar_: descanso, redução

**Alvo** (Target):
A meta de um Bloco: pace por 500 m relativo ao Pace de referência, stroke rate, ou zona de frequência cardíaca.
_Evitar_: meta, objetivo (reservado ao Plano), zona

**Zona de FC** (Heart Rate Zone):
Uma faixa de frequência cardíaca (Z1–Z5) calculada a partir da FC de repouso e da FC máxima do atleta.
_Evitar_: zona de treino, zona de esforço

**Stroke rate** (Stroke Rate):
Golpes por minuto (spm).
_Evitar_: cadência, ritmo de remada, SPM

**Ajuste do Plano** (Plan Adjustment):
Uma mudança nas Sessões futuras proposta pelo app a partir do desempenho ou de uma ausência do atleta, que pode recusá-la. Nunca altera o Pace de referência.
_Evitar_: recalibração (reservado à mudança do Pace de referência), adaptação automática

**Prova** (Race):
Um evento em data fixa para o qual o Plano prepara o atleta; a data final do Plano não passa dela.
_Evitar_: competição, meta, data final

### Execução

**Treino** (Workout):
O que aconteceu de fato na remadora: horário real, dados medidos e frequência cardíaca; é o que vai para o Apple Health.
_Evitar_: sessão (para o que foi realizado), atividade, exercício

**Treino livre** (Free Workout):
Um Treino sem Sessão vinculada.
_Evitar_: treino avulso, remada livre

**Pausa automática** (Auto-pause):
A suspensão do Treino quando o atleta para de remar fora de um Bloco de descanso, ou quando a Remadora desconecta; retoma no próximo golpe.
_Evitar_: auto-stop, interrupção

**Aviso de voz** (Voice Cue):
Uma fala do app durante o Treino que anuncia troca de Bloco, contagem regressiva, desvio do Alvo ou resumo periódico.
_Evitar_: coaching, alerta, notificação

**Recorde pessoal** (Personal Best):
O melhor resultado do atleta em uma distância ou duração padrão (500 m, 2000 m, 5000 m, 30 min).
_Evitar_: PR, PB, melhor marca

**Aderência** (Adherence):
A proporção de Sessões de um período que foram realizadas, parciais ou puladas.
_Evitar_: consistência, compliance

### Equipamento

**Remadora** (Rower):
A máquina de remo indoor do atleta, conectada por Bluetooth, fonte dos dados de distância, golpes e ritmo.
_Evitar_: ergômetro, erg, máquina

**Remadora compatível** (Supported Rower):
Um modelo de Remadora testado e garantido pelo Rowmie. Outros modelos podem conectar, sem garantia.
_Evitar_: remadora suportada, homologada
