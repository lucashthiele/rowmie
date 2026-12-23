Rowmie é um app iOS nativo (SwiftUI, iOS 18+) para treinar na remadora indoor: monta um Plano, guia cada Treino com Avisos de voz e registra o resultado no Apple Health. Este sistema descreve a interface **nativa**. As prévias em HTML aqui são só referência visual: no app tudo é SwiftUI, com componentes do sistema sempre que existirem (`NavigationStack`, `TabView`, `List(.insetGrouped)`, `Button`, `Gauge`, Swift Charts). O mapeamento token → Swift está na seção **SwiftUI**.

## Princípios

1. **Legível a 1,5 m.** Durante o Treino o iPhone fica preso na remadora. Um número herói por tela (`metricHero`), contraste máximo, nada que exija ler texto pequeno com a mão no punho.
2. **O Alvo é a referência, não o número.** Pace sozinho não diz nada; pace × Alvo diz. Todo número de esforço aparece ao lado do seu Alvo, com estado (no alvo, rápido, lento) em palavra + símbolo + cor.
3. **A forma da Sessão é a assinatura.** O Perfil da Sessão (barras com altura = intensidade, largura = duração) aparece no card de hoje, no Plano, no detalhe e no Treino. É a imagem que o usuário reconhece.
4. **Nativo antes de custom.** Use o controle do sistema e só pinte com os tokens. Nada de tab bar, navegação ou sheets reimplementados.
5. **Escuro por padrão.** O app nasce no tema escuro: treina-se cedo ou à noite, na academia, com o celular perto do rosto. Telas de planejamento são arejadas; a tela de Treino é densa e direta.

## Voz e texto

- pt-BR, segunda pessoa informal ("você"), frases curtas, sem exclamação. "Você perdeu a Sessão de terça." — não "Ops! Parece que você esqueceu...".
- Caixa de frase em títulos e botões: "Começar treino", "Mover para domingo". Caixa-alta só em `metricLabel` ("PACE /500 M").
- Use os termos do glossário exatamente, com inicial maiúscula quando nomeiam o conceito: **Plano, Sessão, Sessão de teste, Bloco, Repetição, Alvo, Pace de referência, Treino, Treino livre, Recorde pessoal, Aderência, Remadora**. Nunca "workout", "erg", "série", "PR".
- Botões começam com verbo: "Começar treino", "Pausar", "Encerrar", "Remarcar", "Pular".
- Sem emoji em lugar nenhum, inclusive em Avisos de voz e notificações.
- Avisos de voz: frase única, número antes do contexto. "Mil metros. Pace dois e seis." / "Trinta segundos para o descanso." / "Pace lento: dois e dez, alvo dois e sete."

### Números e unidades

| Grandeza | Formato | Exemplo |
|---|---|---|
| Pace | m:ss,d /500 m (décimo só ao vivo) | `2:07,3 /500 m`, `2:06 /500 m` |
| Faixa de Alvo de pace | m:ss–m:ss | `2:06–2:08` |
| Distância | m com ponto de milhar; km só em totais semanais | `7.640 m`, `38,2 km` |
| Duração | h:mm:ss ou m:ss | `44:12`, `3:00` |
| Stroke rate | inteiro + spm | `26 spm` |
| FC | inteiro + bpm, zona como Z1–Z5 | `158 bpm · Z4` |
| Energia, peso | kcal, kg | `512 kcal` |

Números que mudam ao vivo usam algarismos tabulares (`.monospacedDigit()`) para não tremer.

## Cor

- **Fundos:** tela em `bg`, conteúdo em `surface`, preenchimentos internos em `surface-2`. Cards não têm sombra nem borda: a diferença `bg`/`surface` basta. `separator` só como hairline entre células.
- **Texto:** `ink` → `ink-2` → `ink-3`, nessa ordem de importância. Os três passam 4.5:1 em `bg`, `surface` e `surface-2` nos dois temas.
- **`accent`** (laranja-pá-de-remo) é a ação principal: **no máximo um botão `accent` por tela**, mais o dia de hoje e o Bloco de trabalho. Texto sobre `accent` é `on-accent` (no tema escuro é tinta escura, não branco).
- **`lake`** é a identidade secundária: tudo que é referência e calibração — Sessão de teste, Pace de referência, gráficos de tendência.
- **Blocos:** `block-warmup`, `block-work` (= `accent`), `block-rest`, `block-cooldown`. Diferem em luminosidade e no Perfil da Sessão também em altura, então nunca dependem só do matiz.
- **Zonas de FC:** `zone-1` a `zone-5`, uma rampa fria → quente. Sempre com o rótulo Z1–Z5.
- **Estado em relação ao Alvo:** `positive` = no alvo (✓), `caution` = lento (↑), `info` = rápido demais (↓). Rápido é azul de propósito: verde/vermelho lado a lado falham para daltonismo, e "rápido demais" não é erro, é desperdício.
- **Status da Sessão:** Realizada = `positive`, Parcial = `caution`, Pulada = `ink-3` riscada, Pendente = contorno `ink-3`. Sempre com palavra ou símbolo.
- `danger` só para destrutivo (Encerrar treino, Apagar plano) e Remadora desconectada.

### Temas

**Escuro é o tema principal.** O app abre em escuro independentemente do iPhone (`.preferredColorScheme(.dark)` na raiz), e todo design novo é desenhado e revisado primeiro em escuro. O claro é secundário: existe para quem escolher em Ajustes → Aparência (Escuro, padrão · Claro · Igual ao sistema) e precisa continuar correto, mas não é a referência.

A **tela de Treino é sempre escura**, mesmo com Claro escolhido (`.preferredColorScheme(.dark)` no `fullScreenCover`): menos reflexo na academia, menos bateria em OLED, números mais legíveis à distância. Os dois temas estão definidos para todos os tokens.

## Tipografia

- Família única: **SF Pro** (do sistema). Nunca embutir fonte.
- Texto usa os estilos do Dynamic Type (`largeTitle` … `caption2`) — sempre `Font.TextStyle`, nunca tamanho fixo, para respeitar o tamanho de texto do usuário.
- Métricas usam **SF Pro Rounded** com algarismos tabulares (`metricHero`, `metricXL`, `metricLG`, `metricMD`), escaladas com `@ScaledMetric(relativeTo:)`. O arredondado separa visualmente "número medido" de "texto".
- `metricLabel` em `ink-2` acima de toda métrica; a unidade vem depois do número em `footnote` `ink-2`.
- Uma tela de aba tem um `largeTitle` (o título da navegação) e no máximo um `title2`.

## Espaço, forma e layout

- Grade de 4 pt. Margem lateral `space-4` (16), padding de card `space-4`, card de destaque `space-5`, entre seções `space-6`.
- Cantos sempre `.continuous`: chips `radius-xs`, Repetição `radius-sm`, cards `radius-md`, card de hoje e sheets `radius-lg`, botões e selos `radius-full` (Capsule).
- Botão grande tem `size-control` (54) de altura e ocupa a largura do card; alvo de toque mínimo `size-tap` (44).
- Sombra (`shadow-float`) só no que flutua: botão de Pausar e sheets.
- Movimento: animações do sistema (`.smooth`, `.snappy`). Troca de Bloco no Treino: `.contentTransition(.numericText())` nos números e um haptic `.impact(.medium)`. Respeite Reduzir Movimento.

## Navegação

`TabView` com quatro abas: **Hoje** (`figure.rowing`), **Plano** (`calendar`), **Progresso** (`chart.xyaxis.line`), **Ajustes** (`gearshape`). O Treino abre em `fullScreenCover` (sempre escuro) a partir de uma Sessão ou de "Treino livre"; ao encerrar, o cover fecha e o Resumo abre como sheet no tema escolhido em Ajustes. Detalhe da Sessão é push no `NavigationStack`. Sugestões (mover Sessão perdida, retomar Treino interrompido) são banners no topo de Hoje, nunca alertas modais.

## Iconografia

- **SF Symbols**, peso acompanhando o texto ao lado, renderização hierárquica. Nenhum ícone desenhado à mão.
- Símbolos do domínio: Remadora `figure.rowing`, FC `heart.fill`, Watch `applewatch`, conexão `antenna.radiowaves.left.and.right`, Sessão de teste `stopwatch`, Recorde pessoal `trophy`, Aviso de voz `speaker.wave.2`, Pausa automática `pause.circle`, Treino livre `infinity`, Calendário `calendar.badge.clock`, Apple Health `heart.text.square`.
- Estados: no alvo `checkmark`, lento `arrow.up`, rápido `arrow.down`, Parcial `circle.lefthalf.filled`, Pulada `minus`, Pendente `circle`.
- As prévias HTML deste sistema desenham aproximações simples desses símbolos; no app, use o SF Symbol nomeado.
- Não há logotipo: o nome "Rowmie" aparece em SF Pro Rounded Bold quando precisar aparecer. O ícone do app ainda não foi desenhado.

## Componentes

Os componentes abaixo são composições SwiftUI (cada um vira uma `View`). Cada card tem guia de uso e prévia. As **Telas (protótipo)** juntam tudo em seis telas de referência: Hoje, Plano, Sessão, Treino, Resumo e Progresso.
