# Rowmie — Telas da v1

Inventário das telas necessárias para cobrir o [escopo da v1](escopo-v1.md). Termos em **negrito** seguem o [GLOSSARY.md](GLOSSARY.md); componentes e tokens estão em [`design-system/`](../design-system/README.md).

**Legenda de origem**

- **Protótipo**: já existe em `design-system/prototipos/` (Hoje, Plano, Sessão, Treino, Resumo, Progresso).
- **Novo**: derivado do escopo, ainda sem protótipo.

**Prioridade**: P0 = sem isso o ciclo planejar → treinar → registrar não fecha; P1 = completa a v1; P2 = pode entrar depois sem quebrar a v1.

---

## 1. Mapa de navegação

```
Onboarding (primeira abertura)
└── RootView (TabView)
    ├── Hoje
    │   ├── Detalhe da Sessão (push) ──┬── Reagendar Sessão (sheet)
    │   │                              └── Editor de Sessão (push) ── Editor de Bloco (sheet)
    │   ├── Preparo do Treino (sheet) ── Treino (fullScreenCover, escuro) ── Resumo (sheet)
    │   └── Treino livre (sheet de configuração → Preparo)
    ├── Plano
    │   ├── Criar Plano (fluxo modal)
    │   ├── Editor do Plano (push) ── Editor de Sessão
    │   ├── Detalhe da Sessão
    │   └── Planos encerrados (push) ── Detalhe do Plano encerrado
    ├── Progresso
    │   ├── Histórico de Treinos (push) ── Detalhe do Treino (push)
    │   ├── Detalhe do Recorde pessoal (push)
    │   └── Evolução do Pace de referência (push)
    └── Ajustes
        └── Perfil · Remadora · Apple Watch · Avisos de voz · Calendário · Backup · Aparência · Pace de referência
```

Regras vindas do design system: quatro abas (Hoje, Plano, Progresso, Ajustes); Treino em `fullScreenCover` sempre escuro; Resumo como sheet no tema escolhido; detalhe da Sessão é push; sugestões são banners em Hoje, nunca alertas modais.

---

## 2. Resumo

| # | Tela | Aba / contexto | Origem | Prioridade |
|---|---|---|---|---|
| 1 | Onboarding | Primeira abertura | Novo | P0 |
| 2 | Hoje | Aba Hoje | Protótipo | P0 |
| 3 | Preparo do Treino | Sheet a partir de Hoje/Sessão | Novo | P0 |
| 4 | Treino | `fullScreenCover` | Protótipo | P0 |
| 5 | Treino interrompido (retomada) | Banner em Hoje + estado do Treino | Novo | P0 |
| 6 | Resumo do Treino | Sheet | Protótipo | P0 |
| 7 | Detalhe da Sessão | Push | Protótipo | P0 |
| 8 | Plano | Aba Plano | Protótipo | P0 |
| 9 | Criar Plano — Catálogo | Fluxo modal | Novo | P0 |
| 10 | Criar Plano — Personalizado | Fluxo modal | Novo | P1 |
| 11 | Editor de Sessão e Blocos | Push + sheet | Novo | P1 |
| 12 | Reagendar Sessão | Sheet | Novo | P0 |
| 13 | Pace de referência (atualizar) | Sheet | Novo | P0 |
| 14 | Planos encerrados | Push | Novo | P2 |
| 15 | Progresso | Aba Progresso | Protótipo | P1 |
| 16 | Histórico de Treinos | Push | Novo | P1 |
| 17 | Detalhe do Treino | Push | Novo | P1 |
| 18 | Detalhe do Recorde pessoal | Push | Novo | P2 |
| 19 | Ajustes | Aba Ajustes | Novo | P0 |
| 20 | Perfil e Zonas de FC | Push em Ajustes | Novo | P0 |
| 21 | Remadora (conexão) | Push em Ajustes | Novo | P0 |
| 22 | Calendário e horários | Push em Ajustes | Novo | P1 |
| 23 | Backup | Push em Ajustes | Novo | P1 |
| 24 | Avisos de voz | Push em Ajustes | Novo | P1 |
| 25 | App do Apple Watch (sensor) | watchOS | Novo | P0 |

---

## 3. Definição das telas

### 1. Onboarding

**Objetivo:** deixar o app pronto para o primeiro Treino: permissões, dados de FC, Remadora, login e **Plano**.

**Em revisão (LUC-150):** os passos abaixo são os do app pessoal. Já está decidido que o login é obrigatório antes do Primeiro Plano, com entrada antecipada para quem já tem conta ([ADR 0007](adr/0007-login-obrigatorio.md)), e que a unidade de peso é sugerida e editável.

**Passos (um por tela, pulável quando indicado):**

1. **Boas-vindas**: nome "Rowmie" em SF Pro Rounded Bold, uma frase do que o app faz, botão primário "Começar".
2. **Apple Health**: explica o que é lido (FC de repouso, FC máxima ou idade, peso) e gravado (treino de remo indoor). Botão "Permitir acesso". Se negado, o app segue com entrada manual no passo 3.
3. **Perfil de FC**: confirma FC de repouso e FC máxima (preenchidos do Health quando houver; senão campos manuais ou idade). Mostra as **Zonas de FC** resultantes.
4. **Remadora**: pede permissão de Bluetooth e procura a Remadora (ver tela 21). Pulável ("Conectar depois").
5. **Apple Calendar** (opcional): permissão e horário padrão dos eventos. Pulável.
6. **Pace de referência**: duas opções lado a lado — "Fazer a Sessão de teste" (padrão, `lake`) ou "Informar meu tempo de 2000 m" (entrada manual).
7. **Primeiro Plano**: leva ao fluxo Criar Plano — Catálogo (tela 9).

**Estados:** permissão negada (texto explicando o impacto e atalho para os Ajustes do iOS); sem Bluetooth.

**Observação:** o primeiro Treino só pode ser a Sessão de teste enquanto não houver **Pace de referência**.

---

### 2. Hoje — Protótipo (`prototipos/hoje.html`)

**Objetivo:** responder "o que eu faço hoje?" e iniciar o Treino em um toque.

**Conteúdo, de cima para baixo:**

- Data por extenso (`subheadline`, `ink-2`) e título grande "Hoje".
- `SuggestionBanner` (no máximo um, o mais antigo primeiro): Sessão perdida (mover/pular), **Sessão de teste** perdida (remarcar), Treino interrompido (retomar/encerrar), atualização do **Pace de referência**.
- `SessionCard` destaque da Sessão de hoje: eyebrow "Semana N de M · Fase", título, duração e distância, `SessionProfile`, `TargetChip`s, botão primário "Começar treino". Toque no card abre o Detalhe da Sessão.
- `WeekStrip` da semana com **Aderência** ("1 de 3 realizadas").
- Botão secundário "Treino livre" (`infinity`).

**Estados:**

| Estado | Comportamento |
|---|---|
| Sessão pendente hoje | Card destaque com "Começar treino" |
| Sessão de teste hoje | Selo `lake` "Sessão de teste" no lugar do eyebrow |
| Dia de descanso | Card em `ink-3` sem perfil: próxima Sessão e quando; "Treino livre" continua |
| Sessão de hoje já realizada | Card com `StatusBadge` Realizada e link para o Treino |
| Sem Plano ativo | Estado vazio com "Criar Plano" (primário) e "Treino livre" |
| Plano concluído | Resumo do Plano e "Criar novo Plano" |

---

### 3. Preparo do Treino — Novo

**Objetivo:** garantir que Remadora e FC estejam conectadas antes de começar. É a "tela de preparo" citada no `ConnectionPill`.

**Conteúdo:**

- Nome da Sessão (ou "Treino livre") e `SessionProfile`.
- Duas `ConnectionPill`: Remadora (FTMS ou PM5) e Apple Watch (FC), cada uma com estado conectado / conectando / desconectado e toque para reconectar.
- Instrução em texto da Sessão (ex.: "Remadora na resistência 6").
- Aviso quando a Remadora estiver em uso por outro app (aceita uma conexão por vez, ex.: Kinomap).
- Botão primário "Começar" (habilitado com Remadora conectada); Watch é opcional — sem ele o Treino roda sem FC e sem Alvo de zona.
- Botão secundário "Cancelar".

**Estados:** procurando Remadora; Remadora não encontrada (dica: ligar a máquina, fechar outros apps); Watch sem app aberto (pede abrir o Rowmie no relógio).

---

### 4. Treino — Protótipo (`prototipos/treino.html`)

**Objetivo:** guiar a execução com leitura a 1,5 m. Sempre escuro, denso e direto. Um número herói.

**Conteúdo:**

- Topo: `ConnectionPill` Remadora e Watch, tempo total decorrido.
- Cabeçalho do Bloco: tipo + posição na Repetição ("Trabalho · 2 de 4") e "Bloco 4 de 9".
- `SessionProfile` com Blocos concluídos a 35 % e o atual com anel.
- **Pace atual** como `metricHero` (média móvel de 3 golpes) e `PaceIndicator` com a faixa do Alvo.
- `MetricTile`s (máximo 3): Restante do Bloco (distância ou tempo), tempo do Bloco, Stroke rate com Alvo, FC com Zona (`HRZoneBar`).
- "A seguir": próximo Bloco.
- Botão "Pausar" (flutuante, único com sombra).

**Variações por tipo de Bloco:**

- Trabalho: pace × Alvo em destaque.
- Descanso: contagem regressiva grande; pace some; **Pausa automática** desativada.
- Aquecimento/Desaquecimento: Alvo costuma ser Zona de FC; `HRZoneBar` ganha destaque.
- Bloco sem Alvo de pace: esconde o `PaceIndicator`.
- **Treino livre**: sem Blocos; tempo, distância, pace, stroke rate, FC; botão "Encerrar".

**Estados e interrupções:**

| Estado | Comportamento |
|---|---|
| Pausa manual | Overlay "Pausado" com "Retomar" (primário) e "Encerrar" |
| **Pausa automática** (~5 s sem golpes fora do descanso) | Faixa "Pausa automática", retoma no próximo golpe |
| Remadora desconectada | Pausa automática, pílula `danger` "toque para reconectar", reconexão automática, distância acumulada preservada |
| Watch desconectado | FC "—", `HRZoneBar` esmaecido; Treino continua |
| Campo ausente | "—", nunca 0 |
| Encerrar | Pressão longa (1 s) e confirmação destrutiva; Blocos de trabalho feitos definem Realizada, Parcial ou Pulada |

**Saídas:** Aviso de voz em toda troca de Bloco, contagem regressiva, desvio do Alvo (após 10 s fora da faixa) e resumo periódico opcional; haptic `.impact(.medium)` na troca de Bloco. O Treino é salvo continuamente.

---

### 5. Treino interrompido (retomada) — Novo

**Objetivo:** lidar com o app fechado no meio de um Treino ("oferece retomar ou encerrar").

**Conteúdo:** não é uma tela inteira, e sim um `SuggestionBanner` em Hoje no próximo launch: "Seu Treino de sábado foi interrompido em 18:42. Retome ou encerre." Ações: "Retomar" (tonal; leva ao Preparo e, depois, ao Treino no ponto salvo) e "Encerrar" (secundário; vai ao Resumo com o que foi feito).

**Regra:** ao encerrar, o Treino salvo é gravado no Apple Health uma única vez.

---

### 6. Resumo do Treino — Protótipo (`prototipos/resumo.html`)

**Objetivo:** fechar o Treino: mostrar o que aconteceu e confirmar que foi salvo.

**Conteúdo:**

- Título "Treino concluído", `StatusBadge` da Sessão sob o título, "Salvo no Apple Health".
- Grade de `MetricTile`s: Tempo, Distância, Pace médio, FC média, Stroke rate, Energia.
- Gráfico "Pace × Alvo" por Bloco de trabalho (faixa do Alvo em `positive-soft`), com "3 de 4 tiros no alvo".
- Lista "Blocos de trabalho" com tempo, `TargetChip` de resultado (no alvo / lento / rápido) e desvio em segundos.
- Barras de tempo por **Zona de FC** (`HRZoneBar` em versão de resumo).
- Novo **Recorde pessoal**, quando houver, em destaque com `trophy`.
- Botão primário "Concluir" na barra do topo.

**Variantes:**

- **Sessão de teste**: bloco `lake` com o tempo obtido e a pergunta "Atualizar Pace de referência para 2:04,0?" (abre a tela 13). Nunca atualiza sozinho.
- **Treino livre**: sem Alvos e sem comparação; mantém métricas, gráficos e Recorde pessoal.
- **Parcial**: informa quantos Blocos de trabalho foram cumpridos.
- **Falha ao gravar no Health**: faixa de aviso com "Tentar de novo"; o Treino já está salvo localmente.

---

### 7. Detalhe da Sessão — Protótipo (`prototipos/sessao.html`)

**Objetivo:** mostrar a estrutura completa de uma **Sessão** antes (ou depois) de treinar.

**Conteúdo:**

- Data e semana, título da Sessão.
- `SessionProfile` tamanho `lg` com legenda.
- Métricas: Duração, Distância, Distância de trabalho; Pace de referência vigente.
- Lista de `BlockRow` com **Repetições** agrupadas ("4× repetir"); Alvo em absoluto.
- Instruções em texto (nível de resistência da Remadora).
- Rodapé: botão primário "Começar treino"; ações secundárias na barra: "Reagendar", "Editar", "Pular".

**Variantes por status:**

| Status | Diferença |
|---|---|
| Pendente | Ações completas |
| Realizada / Parcial | Sem "Começar"; mostra Alvos congelados do dia e link para o Detalhe do Treino |
| Pulada | Selo Pulada; permite "Reagendar" dentro da semana |
| Sessão de teste | Selo `lake`; explica que o resultado redefine o Pace de referência; só pode ser removida se já houver Pace de referência |

---

### 8. Plano — Protótipo (`prototipos/plano.html`)

**Objetivo:** ver o **Plano** ativo inteiro e navegar por semanas.

**Conteúdo:**

- Título "Plano", subtítulo com Modelo e frequência ("2000 m — melhorar o tempo · 3 dias por semana"), botão "Editar".
- Progresso: "Semana 3 de 8", data da prova; faixa de semanas numeradas coloridas por fase (Base, Construção, Recuperação, Pico, Polimento).
- Cartão `lake` do **Pace de referência** (valor, tempo de 2000 m e data), tocável para a tela 13.
- Lista agrupada por semana ("Semana 3 · Construção", "1 de 3"), com `SessionCard` linha (dia, título, `SessionProfile` pequeno, `StatusBadge`). Dia de descanso em `ink-3`.
- Toque na linha abre o Detalhe da Sessão.

**Estados:** sem Plano ativo (estado vazio com "Criar Plano" e atalho para planos encerrados); Plano de duração contínua (Resistência) sem data de prova — mostra a semana corrente e as próximas.

**Menu "Editar":** Editar Plano (tela 11), Alterar dias da semana, Encerrar Plano (destrutivo), Planos encerrados (tela 14).

---

### 9. Criar Plano — Catálogo — Novo

**Objetivo:** gerar um **Plano** a partir de um **Modelo de plano**.

**Fluxo (modal com `NavigationStack`, um passo por tela):**

1. **Escolher modelo**: lista do catálogo — Iniciante (primeiros 5000 m, 6 sem.), 2000 m (melhorar o tempo, 8 sem.), Resistência/condicionamento (contínuo). Cada item mostra duração, objetivo e uma prévia do `SessionProfile` típico. Toque abre descrição.
2. **Frequência e dias**: variações de frequência semanal do modelo (ex.: 2, 3, 4 dias) e seleção dos dias da semana.
3. **Datas**: data de início ou data da prova (conforme o modelo); o app calcula o resto e mostra a duração resultante.
4. **Pace de referência**: se ainda não houver, informa que a Plano começa com a **Sessão de teste** (obrigatória) ou permite entrada manual; se já houver, mostra o valor e permite remover a Sessão de teste inicial.
5. **Prévia**: semanas coloridas por fase, primeira semana detalhada, aviso de que criar um Plano encerra o ativo atual. Botão primário "Criar Plano".
6. **Calendário** (se ativado nos Ajustes): confirma criar eventos no calendário "Rowmie".

**Regra:** só um Plano ativo por vez; se já houver um, confirma encerrá-lo antes de criar.

---

### 10. Criar Plano — Personalizado — Novo

**Objetivo:** montar um Plano do zero, semana a semana.

**Conteúdo:** nome e objetivo; número de semanas e data de início; para cada semana, adicionar Sessões em dias da semana (modelo em branco, duplicar semana, copiar Sessão). Cada Sessão abre o Editor de Sessão (tela 11). Rodapé com "Salvar Plano" (primário). Mesma regra de Sessão de teste inicial do Catálogo.

---

### 11. Editor de Sessão e Blocos — Novo

**Objetivo:** criar ou ajustar uma **Sessão** (qualquer Plano, gerado ou personalizado).

**Conteúdo:**

- Nome, data, horário do evento (herda do padrão; ajustável por Sessão).
- `SessionProfile` ao vivo no topo, atualizado a cada edição.
- Lista editável de Blocos e Repetições (`BlockRow`): adicionar, reordenar, duplicar, excluir, agrupar em Repetição "N×".
- Campo de instrução em texto (nível de resistência).
- **Editor de Bloco** (sheet): tipo (aquecimento, trabalho, descanso, desaquecimento); duração por tempo ou distância; **Alvo** opcional — pace (mostrado em absoluto, com o relativo "ref +2 a +4 s" ao lado), **Stroke rate** ou **Zona de FC**; texto livre.
- Validação: ao menos um Bloco de trabalho; avisa quando uma Sessão realizada é editada (apenas texto é editável, Alvos ficam congelados).

---

### 12. Reagendar Sessão — Novo

**Objetivo:** mover uma **Sessão** para outro dia **sem empurrar a semana**.

**Conteúdo:** sheet com os dias livres da mesma semana (os ocupados desabilitados), horário do evento e botão primário "Mover". Opção "Pular Sessão" em `destructive` discreto. Para **Sessão de teste** perdida, só oferece remarcar (pode ser em outra semana).

**Origem:** botão tonal do banner em Hoje ("Mover para domingo"), menu do Detalhe da Sessão e linha do Plano. Ao mover, o evento no calendário é atualizado (mão única, [ADR 0002](adr/0002-calendario-mao-unica.md)).

---

### 13. Pace de referência — Novo

**Objetivo:** ver e atualizar o **Pace de referência**.

**Conteúdo (sheet, identidade `lake`):**

- Valor atual (`metricXL`), tempo dos 2000 m, data e origem (Sessão de teste ou manual).
- Mini gráfico da evolução (ver tela 15).
- Ações: "Fazer Sessão de teste" (agenda uma), "Informar tempo de 2000 m" (campo manual).
- Ao confirmar: aviso "Todas as Sessões futuras serão recalibradas" com o antes/depois do pace de uma Sessão exemplo.

**Regra:** nunca é atualizado automaticamente a partir de outros Treinos; só por Sessão de teste confirmada no Resumo ou entrada manual.

---

### 14. Planos encerrados — Novo

**Objetivo:** consultar o histórico de Planos.

**Conteúdo:** lista com nome, período, **Aderência** final e motivo (concluído ou encerrado). Detalhe somente leitura com as semanas, Sessões e status. Sem ação de reativar na v1.

---

### 15. Progresso — Protótipo (`prototipos/progresso.html`)

**Objetivo:** mostrar a evolução do atleta.

**Conteúdo:**

- Gráfico de evolução do **Pace de referência** (`lake`, eixo invertido) com variação no período ("−5,5 s em 6 semanas").
- Volume semanal em barras (km), com o total da semana passada.
- **Aderência** semanal ao Plano.
- Grade de **Recordes pessoais**: 500 m, 2000 m, 5000 m, 30 min (valor, data, selo "novo" quando recente). Toque abre o detalhe (tela 18).
- Link "Ver todos os Treinos" (tela 16).

**Estados:** sem Treinos (estado vazio explicando o que aparecerá); recorde ainda não registrado mostra "—".

---

### 16. Histórico de Treinos — Novo

**Objetivo:** listar todos os **Treinos**, inclusive **Treinos livres**.

**Conteúdo:** `List(.insetGrouped)` agrupada por mês; linha com data, nome da Sessão (ou "Treino livre" com `infinity`), distância, duração, pace médio e `StatusBadge`. Filtro por Sessão / Treino livre. Toque abre o Detalhe do Treino.

---

### 17. Detalhe do Treino — Novo

**Objetivo:** reler um Treino concluído.

**Conteúdo:** mesmas métricas do Resumo; gráficos de pace, stroke rate e FC ao longo do tempo (Swift Charts, Blocos como faixas de fundo); cada Bloco comparado ao Alvo (`TargetChip` com resultado); Zonas de FC; estado de gravação no Apple Health. Ação "Exportar" fora da v1.

---

### 18. Detalhe do Recorde pessoal — Novo

**Objetivo:** histórico de um recorde (500 m, 2000 m, 5000 m, 30 min).

**Conteúdo:** melhor marca (`metricXL`), data, Treino de origem (link) e linha do tempo com as marcas anteriores.

---

### 19. Ajustes — Novo

**Objetivo:** configuração geral, em `List(.insetGrouped)`.

| Seção | Itens |
|---|---|
| Atleta | Perfil e Zonas de FC (20), Pace de referência (13) |
| Equipamentos | Remadora (21), Apple Watch |
| Treino | Avisos de voz (24) |
| Integrações | Apple Health (status das permissões), Calendário e horários (22) |
| Dados | Backup (23), Exportar e importar |
| Aparência | Escuro (padrão) · Claro · Igual ao sistema |
| Sobre | Versão |

---

### 20. Perfil e Zonas de FC — Novo

**Conteúdo:** FC de repouso, FC máxima (ou idade) e peso, lidos do Apple Health com opção de sobrescrever manualmente; tabela das Zonas Z1–Z5 com faixas em bpm (`zone-1` a `zone-5`) calculadas a partir desses valores.

---

### 21. Remadora (conexão) — Novo

**Conteúdo:** estado da conexão (`ConnectionPill`), nome e protocolo do aparelho pareado, aviso quando o modelo não é uma **Remadora compatível**, "Procurar Remadora" / "Esquecer", campos que a máquina envia (diagnóstico para o risco de FTMS), aviso de conexão única.

**Observação:** os campos enviados variam entre fabricantes ([ADR 0005](adr/0005-suporte-ftms-e-pm5.md)), e os da Bolin, o remo de teste, estão **a confirmar** (LUC-125). Esta tela deve incluir um modo de diagnóstico simples para isso.

---

### 22. Calendário e horários — Novo

**Conteúdo:** interruptor de publicação no calendário "Rowmie"; horário padrão geral e exceção opcional por dia da semana; texto lembrando que a sincronização é só de ida (mudanças feitas no app Calendário não reagendam a Sessão); aviso de que mudar o padrão afeta só Sessões futuras não editadas à mão.

---

### 23. Backup — Novo

**Conteúdo:** pasta escolhida no app Arquivos (seleção única), data do último backup automático (a cada Treino concluído), "Fazer backup agora", "Importar backup" com confirmação (substitui os dados atuais).

**Observação:** os dados ficam na conta do atleta e voltam ao entrar de novo; o backup é uma cópia independente. O estado "sem backup configurado" aparece em Ajustes.

---

### 24. Avisos de voz — Novo

**Conteúdo:** liga/desliga geral; tipos (troca de Bloco, contagem regressiva, desvio do Alvo, resumo periódico e seu intervalo); volume em relação à música; botão "Ouvir exemplo".

---

### 25. App do Apple Watch (sensor) — Novo

**Objetivo:** apenas sensor de FC ([ADR 0001](adr/0001-watch-como-sensor-de-fc.md)). Sem Blocos, Alvos nem controles.

**Conteúdo:** uma tela com estado ("Aguardando o iPhone", "Enviando FC"), FC atual e botão "Parar" de segurança. Roda a sessão de treino ao ser acionada pelo iPhone.

---

## 4. Componentes por tela

| Tela | Componentes principais |
|---|---|
| Hoje | SuggestionBanner, SessionCard (destaque), SessionProfile, TargetChip, WeekStrip, Button |
| Preparo do Treino | ConnectionPill, SessionProfile, Button |
| Treino | SessionProfile, PaceIndicator, MetricTile, HRZoneBar, ConnectionPill, TargetChip, Button |
| Resumo | MetricTile, TargetChip, HRZoneBar, StatusBadge, Button |
| Detalhe da Sessão | SessionProfile (lg), BlockRow, StatusBadge, TargetChip, Button |
| Plano | SessionCard (linha), StatusBadge, SessionProfile (sm), WeekStrip |
| Progresso | MetricTile, Swift Charts, StatusBadge |
| Editor de Sessão | SessionProfile, BlockRow, TargetChip |

## 5. Componentes novos a desenhar

Não existem no design system hoje e as telas acima precisam deles:

- **Linha de formulário** de Ajustes (padrão do sistema: `Form`/`List`, sem componente custom).
- **Seletor de dias da semana** (7 chips alternáveis) — telas 9 e 12.
- **Card de Modelo de plano** — tela 9.
- **Faixa de fases do Plano** (já aparece em `plano.html`, falta formalizar como componente).
- **Estado vazio** padrão (ícone SF Symbol, frase curta, uma ação) — Hoje, Plano, Progresso, Histórico.
- **Entrada de pace** (campo m:ss,d) — telas 11, 13 e Onboarding.

## 6. Questões abertas

1. **Treino livre**: pede configuração prévia (aberto, por tempo, por distância) ou começa direto no Preparo? Proposta: começa direto, aberto.
2. **Remarcar Sessão de teste**: pode ir para fora da semana? O escopo diz que sempre gera sugestão de remarcar, sem limite de semana; a tela 12 assume que sim.
3. **Edição de Sessão realizada**: só texto, ou permite corrigir o status? Proposta: só texto na v1.
4. **Prioridades**: o Editor de Bloco e o Plano Personalizado (P1) podem ficar para depois do Catálogo (P0) se o prazo apertar, desde que o Editor de Sessão simples exista para ajustes pontuais.
5. **Ordem de construção sugerida**: confirmar os riscos técnicos do escopo (FTMS, PM5 e HealthKit/Watch no aparelho real) com um protótipo das telas 21, 4 e 25 antes de construir o restante.

### Telas e fluxos a especificar

Surgiram com o [novo escopo](escopo-v1.md) e serão definidos na issue de cada recurso:

| Tela ou fluxo | Issue |
|---|---|
| Passos do Onboarding | LUC-150 |
| Login (Google, Apple, código por e-mail), sair e excluir conta | LUC-138 |
| Assinatura: oferta, teste grátis e restauração | LUC-142 |
| Proposta de **Ajuste do Plano** por desempenho | LUC-137 |
| Retorno após ausência: readequar ou começar um Plano novo | LUC-137 |
| Marcar a data final como **Prova** ao criar o Plano (telas 9 e 10) | LUC-137 |
| Unidade de peso nos Ajustes (tela 19) | LUC-136 |
| Lista de remos encontrados e aviso de modelo não testado (tela 21) | LUC-130 |
