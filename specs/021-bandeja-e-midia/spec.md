# Feature Specification: Bandeja e mídia na barra do topo

**Feature Branch**: `021-bandeja-e-midia` (sai da `main`, commit b6e101b)

**Created**: 01.12.2026

**Status**: Rascunho revisado pelo coordenador (01.12), aguardando a aprovação do dono. Pela regra "release
primeiro" (01.11), esta spec pode ser aprovada antes da 0.1.0, mas o código só começa depois dela.

**Input**: plano dado ao dono em 01.12: depois da 0.1.0, a primeira feature é "bandeja + mídia na barra".
O roteiro da migração (03.11) já apontava a falta: "Sem bandeja: os ícones de apps como o Discord somem" e
"Música (SUPER+Q) … Sem substituto". As ideias CS-13 (bandeja), CS-16 (tocando agora) e CS-24 (painel de
mídia), da pesquisa de concorrentes de 03.11, são o ponto de partida.

## Contexto

**O que já existe.** A barra (`shell/hud/Hud.qml`) tem, da esquerda pra direita: as abas das áreas, o título
da janela no centro, e à direita CPU, RAM, VOL e BAT, o selo UPDATE, o contador LOG, a data e a hora. Tudo é
medido em px de jogo vezes `s` (a regra do tamanho de jogo: a aba de 47 px do jogo cabe nos 33 px da barra de
68, então `s` ≈ 0,70 em 100%). Linhas finas usam `Tokens.vline` (sempre um número inteiro de pixels físicos).
Quando tudo não cabe na largura, a barra encolhe inteira (`widthFit`), como último recurso.

**O espaço que sobra.** Medido no `hud dump` (1080 e hidpi, 5 áreas): as abas acabam em x ≈ 390 e as
leituras começam em x ≈ 1216 sem bateria (≈ 1050 com bateria). Hoje esse vão é todo do título.

| Tela (lógica) | Vão entre abas e leituras, com BAT | Observação |
|---|---|---|
| 1920×1080, escala 1 | ≈ 620 px | O caso apertado |
| 2560×1600 em 1,25 (notebook do dono) = 2048 lógicos | ≈ 750 px | Perfil `hidpi` do lab |
| 2560×1440, escala 1 | ≈ 1260 px | Folgado |

Uma bandeja de 5 ícones fica perto de 140 px e a mídia compacta perto de 250 px, em 100%. Cabe nas três
telas, desde que o título ceda espaço primeiro.

**O que o Quickshell 0.3.2 oferece** (lido nos `.qmltypes` do host, sem rodar nada):

- `Quickshell.Services.SystemTray`: `SystemTray.items`, e por item `id`, `title`, `status` (Passive, Active,
  NeedsAttention), `category`, `icon`, `tooltipTitle`, `tooltipDescription`, `hasMenu`, `menu`, `onlyMenu`;
  as ações `activate()`, `secondaryActivate()`, `scroll(delta, horizontal)` e `display(janela, x, y)` (o
  menu nativo do Qt). O menu do app chega como dados por `QsMenuOpener` (`text`, `icon`, `isSeparator`,
  `enabled`, `buttonType`, `checkState`, `hasChildren`, `triggered()`), o que permite desenhar o menu no
  estilo do jogo. Se nenhum outro programa for o "vigia" da bandeja (StatusNotifierWatcher), o Quickshell
  assume esse papel.
- `Quickshell.Services.Mpris`: `Mpris.players`, e por player `identity`, `desktopEntry`, `trackTitle`,
  `trackArtist`, `trackAlbum`, `trackArtUrl`, `playbackState` (Stopped, Playing, Paused), `isPlaying`,
  `position`, `length`, `canTogglePlaying`, `canGoNext`, `canGoPrevious`, `canSeek`, `canRaise`; as ações
  `togglePlaying()`, `next()`, `previous()`, `seek()`, `raise()`. O `position` não se atualiza sozinho: quem
  mostra o progresso precisa pedir a leitura de tempos em tempos.

**O jogo.** NieR:Automata não tem bandeja nem player. A proposta encaixa as duas coisas na linguagem da
barra: tinta sobre o papel, pouca cor, quadrados do jogo, texto que rola (013). Nada vem do jogo (nem
ícone, nem som, nem fonte).

**Referências de comportamento** (só ideia, sem código nem asset): Waybar (módulos `tray` e `mpris`: clique
esquerdo ativa, direito abre o menu, do meio é a ação secundária; lista de players ignorados), Caelestia
(ícones escondidos), Noctalia (bandeja que recolhe numa gaveta, ícones tingidos como opção), DankMaterialShell
(mídia na barra com painel) e o Serpantinum (`popouts/TrayBase.qml`, `media/MusicPopup.qml`). Os travamentos
de bandeja no DMS (#726) e no Caelestia (#918) vieram de menus D-Bus que demoram ou não respondem: aqui isso
vira requisito (FR-008).

## Princípios

- **II (sistema visual).** Bandeja e mídia só leem o que os apps publicam no D-Bus e mandam os comandos
  que eles oferecem. Nada é instalado, nenhum arquivo do sistema ou config pessoal é editado. As teclas de
  mídia continuam na config da pessoa.
- **Adaptador.** Nada desta spec chama `hyprctl` nem fala com o compositor direto. Se um dia precisar (ex.:
  focar a janela de um player), passa pela fachada `Compositor`.
- **Fixtures.** Os dois serviços aceitam fixture (domínios `tray` e `media`), pra os screenshots saírem
  determinísticos.
- **IV (evidência).** Tudo se prova no lab, com um app de bandeja de teste e um player falso (ver "Como o lab
  simula").

## User Scenarios & Testing *(mandatory)*

### Como o lab simula

Nenhum app real é preciso pra provar a spec. Dois programas de teste, só do lab (`lab/guest/`, no repo
privado), rodam dentro da VM. Não viram dependência do produto.

- **`sni-test`** (python3 no D-Bus da sessão): publica um ou mais itens de bandeja. Parâmetros: nome do
  ícone do tema, ícone em pixmap, ícone quebrado; status (passive, active, attention); menu (nenhum, curto,
  longo com 40 linhas, com submenu, com caixas de marcar, que demora N s, que nunca responde); `onlyMenu`;
  quantos itens; sair depois de N s. Cada clique recebido (Activate, SecondaryActivate, Scroll, a linha do
  menu escolhida) vai pra um log. O log é a evidência de que o clique chegou no app.
- **`mpris-fake`** (python3): publica um ou mais players `org.mpris.MediaPlayer2.yorhafake.*`, com título,
  artista, capa (arquivo local), duração e o que ele aceita (`CanGoNext` etc.). Recebe PlayPause, Next,
  Previous e Seek, muda o próprio estado e anota no log. O `playerctl`, instalado só na imagem do lab,
  confere o estado de fora (`playerctl -p yorhafake status`), como um "comando que responde".
- **Smoke opcional com app real:** `mpv` com o plugin MPRIS tocando um som gerado, na saída nula que a 019
  já usa. Só pra ver que nada muda com um player de verdade.

Toda rodada abre com `lab/perf begin` e fecha com `lab/perf end --result …`, nos perfis 1080 e hidpi. As
evidências saem de uma `lab/check-021` nova, no padrão das outras (PASS/FAIL, pasta com `summary.txt`).

### User Story 1 - Ver e usar um ícone da bandeja (Priority: P1)

Com o Discord ou a Steam abertos em segundo plano, o ícone deles aparece na barra, à direita, antes das
leituras. Clique esquerdo abre o app. Clique direito abre o menu do app, desenhado como a janela de escolha
do jogo (a `ChoicePopup` da 013), logo abaixo do ícone.

**Why this priority**: Sem bandeja, quem fecha a janela do Discord ou da Steam perde o app de vista. Era a
maior falta da migração do Serpantinum.

**Independent Test**: Com só esta história pronta, o `sni-test` com um menu curto mostra o ícone, o clique
chega no log dele e a linha escolhida no menu também.

**Acceptance Scenarios**:

1. **Given** o shell no ar, **When** o `sni-test` sobe um item ativo, **Then** o ícone aparece na barra em
   até 1 s. **Evidência:** `hud dump` (a lista `tray`, com a caixa do ícone) e screenshot nos dois perfis.
2. **Given** o ícone na barra, **When** clico com o esquerdo, **Then** o `sni-test` anota `Activate`.
   **Evidência:** o log do `sni-test`.
3. **Given** o ícone, **When** clico com o direito, **Then** o menu do app abre abaixo do ícone, no estilo
   do jogo, com as linhas, os separadores e as caixas de marcar que o app mandou. **Evidência:** screenshot
   e `hud dump` (menu aberto, linhas).
4. **Given** o menu aberto, **When** escolho uma linha (clique ou ↑↓ e Enter), **Then** o app recebe a
   escolha e o menu fecha. Esc ou clique fora fecha sem escolher. **Evidência:** log do `sni-test`.
5. **Given** o ícone, **When** clico com o botão do meio, **Then** o app recebe `SecondaryActivate`; **When**
   giro a roda em cima, **Then** recebe `Scroll`. **Evidência:** log do `sni-test`.
6. **Given** o ícone, **When** paro o mouse em cima, **Then** depois de meio segundo aparece uma dica com o
   nome do app e o texto que ele mandou. **Evidência:** screenshot.
7. **Given** o item que só tem menu (`onlyMenu`), **When** clico com o esquerdo, **Then** abre o menu.
   **Evidência:** screenshot.

---

### User Story 2 - Ver o que toca e dar play/pause (Priority: P1)

Tocando música no Spotify ou num vídeo do navegador, a barra mostra um bloco curto à esquerda da bandeja:
um botão ▶/❚❚ desenhado em tinta e "Artista — Faixa" no texto que rola quando não cabe. Clique no botão
pausa e retoma.

**Why this priority**: É o uso mais comum da mídia: saber o que toca e pausar sem procurar a janela.

**Independent Test**: Com o `mpris-fake` tocando, o bloco mostra título e artista, e o clique muda o estado
que o `playerctl` lê.

**Acceptance Scenarios**:

1. **Given** nenhum player, **When** o `mpris-fake` sobe tocando, **Then** o bloco aparece em até 1 s, com
   ❚❚ e "Artista — Faixa". **Evidência:** `hud dump` (o campo `media`) e screenshot.
2. **Given** o bloco tocando, **When** clico no botão, **Then** em até 300 ms o player fica pausado e o
   botão vira ▶. **Evidência:** `playerctl -p yorhafake status` = `Paused` e `hud dump`.
3. **Given** um título maior que o bloco, **When** ele aparece, **Then** rola como o texto da 013; com
   Reduce motion, é cortado com reticências. **Evidência:** dois screenshots com intervalo, e um com Reduce
   motion.
4. **Given** a faixa muda no player, **When** o player avisa, **Then** o bloco troca o texto em até 1 s.
   **Evidência:** `hud dump` antes e depois.
5. **Given** o player fecha, **When** some do D-Bus, **Then** o bloco some e o título da janela volta a
   ocupar o centro inteiro. **Evidência:** `hud dump`.

---

### User Story 3 - Painel de mídia (Priority: P2)

Clique no texto do bloco abre um painel pequeno abaixo dele, no estilo dos cartões do jogo: a capa (em tinta,
como os ícones de APPS, ou nas cores originais, por opção), título, artista e álbum, o progresso num `Meter`
com o tempo, e os botões anterior, play/pause e próxima. Com mais de um player, uma linha de escolha
(`◂ Spotify ▸`) troca qual o bloco mostra.

**Why this priority**: Pular faixa e ver a capa é bom, mas o essencial já está na US2.

**Independent Test**: Com dois `mpris-fake`, o painel mostra a capa e o progresso de um, troca pro outro, e
próxima/anterior chegam no log.

**Acceptance Scenarios**:

1. **Given** o bloco, **When** clico no texto, **Then** o painel abre colado embaixo dele e cabe na tela.
   **Evidência:** screenshot nos dois perfis.
2. **Given** o painel, **When** clico em próxima ou anterior, **Then** o player recebe Next ou Previous.
   Um botão que o player não aceita fica apagado. **Evidência:** log do `mpris-fake`, screenshot.
3. **Given** a faixa tocando, **When** o painel está aberto, **Then** o progresso anda a cada segundo; com
   o painel fechado, nenhum relógio da mídia roda. **Evidência:** `hud dump` duas vezes com 2 s (a posição
   muda); com o painel fechado, o `hud dump` mostra o relógio da posição parado, e o CPU fica no limite da
   SC-005. (O Quickshell calcula a posição na leitura, sem perguntar ao player a cada vez, então o log do
   `mpris-fake` não serve de prova aqui.)
4. **Given** dois players, **When** troco na linha de escolha, **Then** o bloco e o painel passam a mostrar
   o escolhido, e a escolha vale enquanto ele existir. **Evidência:** `hud dump`.
5. **Given** um player que aceita `Seek`, **When** clico no `Meter`, **Then** a música pula pra aquele
   ponto. **Evidência:** log do `mpris-fake` (Seek ou SetPosition).
6. **Given** o painel, **When** clico no nome do player e ele aceita `Raise`, **Then** a janela dele vem pra
   frente, pelo próprio player (sem `hyprctl`). **Evidência:** log do `mpris-fake` (Raise).

---

### User Story 4 - Muitos ícones e ícones escondidos (Priority: P2)

Quem tem muitos apps na bandeja vê os primeiros e um quadrado `+N` no fim. O `+N` abre uma lista no estilo
do jogo com os outros (ícone e nome); dali, Enter ativa e o botão direito abre o menu do app. Um app que a
pessoa não quer ver pode ser escondido em SYSTEM.

**Why this priority**: Sem isso, 10 ícones empurram o título e, no limite, encolhem a barra inteira.

**Independent Test**: Com o `sni-test` subindo 12 itens em 1920×1080, a barra mostra os que cabem e o
`+N`; nada se sobrepõe e o `widthFit` continua 1.

**Acceptance Scenarios**:

1. **Given** 12 itens, **When** a barra desenha, **Then** mostra no máximo o limite (FR-011) e o `+N` com o
   resto. **Evidência:** `hud dump` (caixas sem sobreposição, `widthFit` = 1) nos dois perfis.
2. **Given** o `+N`, **When** clico, **Then** abre a lista; ela cabe na área e rola por linha inteira,
   também pela roda. **Evidência:** screenshot e `hud dump` no fim da lista.
3. **Given** SYSTEM › Top bar › Hidden icons, **When** escondo um app, **Then** ele sai da barra na hora e
   continua escondido depois de reiniciar o shell. **Evidência:** `hud dump` antes, depois e após o restart.

---

### User Story 5 - Ajustes da bandeja e da mídia (Priority: P3)

Em SYSTEM, uma categoria nova, Top bar (como a Pause menu já existe pro menu de pausa), junta tudo da barra:
a altura e o contraste (que saem de Appearance), mostrar a bandeja, o estilo dos ícones, onde fica a mídia,
o estilo da capa e os ícones escondidos. Cada alternativa de desenho é uma opção trocada na hora, com a
recomendada como padrão (regra do projeto).

**Why this priority**: Os padrões já servem; as opções são pra quem quer outra coisa.

**Independent Test**: Cada opção muda a barra na hora (screenshot antes e depois) e volta ao padrão com
`settings reset`.

**Acceptance Scenarios**:

1. **Given** Tray icons em Ink, **When** troco pra Original color, **Then** os ícones ficam nas cores do app,
   sem reiniciar. **Evidência:** dois screenshots e a fração de pixels coloridos (`color_share`).
2. **Given** Now playing em Right, **When** troco pra Center, **Then** o bloco vai pro centro e o título da
   janela some enquanto houver mídia; em Off, o bloco some. **Evidência:** `hud dump`.
3. **Given** Tray em Off, **When** um app sobe item, **Then** nada aparece na barra. **Evidência:** `hud dump`.

---

### Edge Cases

- **Nenhum item na bandeja:** a bandeja não ocupa espaço nenhum (nem margem).
- **Nenhum player, ou todos parados (Stopped):** o bloco de mídia some. Pausado continua visível, com ▶.
- **Vários players:** o bloco mostra o que está tocando; se mais de um toca, o que começou por último; se
  nenhum toca, o último pausado. A escolha feita no painel (US3) manda enquanto aquele player existir.
- **Navegador tocando:** vale o que o navegador publicar (um player só, ou um por aba); a regra acima decide.
- **Player sem título:** mostra o nome do player (`identity`, ex. "Spotify"). Sem artista: só o título.
- **Capa que não carrega** (arquivo some, endereço remoto falha): o quadrado do jogo no lugar, sem erro no log.
- **App que some** com o menu ou a dica abertos: o menu ou a dica fecham, o ícone sai, nenhum erro de QML.
- **App que volta** (reinicia): o ícone volta no mesmo lugar (a ordem é estável, FR-005).
- **Ícone que não carrega** (nome que o tema não tem, pixmap vazio): o quadrado do jogo com a inicial do app,
  como o `AppIcon` faz com `fallback`.
- **NeedsAttention:** o ícone ganha a marca de alerta (FR-006); sem piscar com Reduce motion.
- **Passive:** escondido, como manda o padrão SNI (o app diz que não precisa ser visto).
- **Menu longo** (40 linhas): cabe na área entre a barra e a borda de baixo, rola por linha inteira (teclado e
  roda), nunca corta uma linha pela metade.
- **Submenu:** abre ao lado, como uma segunda janela de escolha; ← volta.
- **Menu que demora:** o anel `Loading_Circle` aparece no lugar das linhas até chegarem.
- **Menu que nunca responde:** depois de 3 s, a janela diz "No answer from the app." e fecha com Esc. A barra
  nunca trava (o relógio continua andando).
- **Item sem menu** (`hasMenu` falso): clique direito não faz nada, pra não abrir janela sem querer.
- **Outro vigia da bandeja já no ar** (Waybar ou outro shell rodando junto, no caminho "lado a lado" de quem
  está migrando): os ícones aparecem nos dois; nada quebra.
- **Apps antigos de bandeja XEmbed** (Wine, alguns apps velhos): não aparecem. Quem quiser usa um tradutor
  como o `snixembed`, por conta própria (fica de fora).
- **Duas telas:** bandeja e mídia em todas as barras (cada monitor tem a sua). O menu abre na tela do clique.
- **Fullscreen:** nada muda; a barra já some como hoje.
- **Barra baixa (28 px) ou Interface scale 125%:** tudo segue `s`; o limite de ícones (FR-011) diminui antes
  de a barra encolher.

## Requirements *(mandatory)*

### Functional Requirements

**Bandeja**

- **FR-001** A barra mostra os itens da bandeja (`SystemTray.items`) à direita, antes das leituras, cada um
  num quadrado de `trayIconSize` px de jogo × `s` (proposta: 24; o plano fecha na galeria), alinhado à faixa
  das abas. Itens Passive ficam escondidos.
- **FR-002** Clique esquerdo chama `activate()` (ou abre o menu, se o item for `onlyMenu`); direito abre o
  menu; meio chama `secondaryActivate()`; a roda chama `scroll()`.
- **FR-003** O menu do app é desenhado pelo shell, no estilo da janela de escolha da 013 (linhas, separadores,
  caixas de marcar e de rádio, linhas apagadas, submenus), a partir do `QsMenuOpener`. O menu nativo do Qt
  (`display()`) não é usado.
- **FR-004** O menu abre colado embaixo do ícone, dentro da tela, cabe entre a barra e a borda de baixo e rola
  por linha inteira, pelo teclado e pela roda (regra do dono). ↑↓ andam, Enter escolhe, → abre submenu, ←
  volta, Esc e clique fora fecham.
- **FR-005** A ordem dos ícones é estável: pelo nome do app (`id`), não pela ordem em que registraram. Um app
  que reinicia volta no mesmo lugar.
- **FR-006** NeedsAttention ganha uma marca na cor `alert` (proposta: um quadradinho embaixo do ícone), sem
  piscar.
- **FR-007** Parar o mouse 500 ms num ícone mostra a dica: `tooltipTitle` (ou `title`) e `tooltipDescription`
  em texto puro, num cartão pequeno do jogo.
- **FR-008** Nenhuma chamada ao app trava a barra. Menu que demora mostra o anel; sem resposta em 3 s, mostra
  "No answer from the app.". O relógio continua andando durante tudo isso.
- **FR-009** Ícone que não carrega cai no quadrado do jogo com a inicial do app; nenhum erro de QML no log.
- **FR-010** Os ícones seguem a opção Tray icons: Ink (o shader duotone do `AppIcon`, padrão) ou Original
  color.
- **FR-011** Cabem no máximo N ícones (proposta: 8 em 100%, menos se a largura não der, ver FR-020). O resto
  vai pro quadrado `+N`, que abre uma lista com ícone e nome; dela, Enter ativa e o botão direito (ou →) abre o
  menu do app. A lista cabe na área e rola por linha inteira.
- **FR-012** SYSTEM › Top bar › Hidden icons é uma lista viva dos apps que estão na bandeja agora mais os já
  escondidos, cada um com Show/Hide. O que se esconde fica guardado pelo `id` do app na pasta de estado do
  produto e vale depois de reiniciar.

**Mídia**

- **FR-013** Com um player tocando ou pausado, a barra mostra o bloco de mídia: o botão ▶/❚❚ desenhado em
  tinta (sem glifo de fonte nem asset) e "Artista — Faixa" num `ScrollingLabel` de largura máxima fixa em px de
  jogo (proposta: 260). Sem player, ou só players parados, o bloco não existe.
- **FR-014** O botão chama `togglePlaying()`; se o player não aceita (`canTogglePlaying` falso), fica apagado.
- **FR-015** O player mostrado segue a regra dos casos de borda (tocando > o que começou por último > o último
  pausado); a escolha feita no painel manda enquanto aquele player existir.
- **FR-016** Clique no texto abre o painel de mídia (US3): capa, título, artista, álbum, progresso com o tempo,
  anterior / play-pause / próxima, a linha de escolha do player quando há mais de um. Botões que o player não
  aceita ficam apagados. Clique no `Meter` busca (`canSeek`). Clique no nome do player chama `raise()`
  (`canRaise`).
- **FR-017** A capa segue a opção Cover: Ink (duotone, padrão) ou Original color. Capa que falha vira o
  quadrado do jogo.
- **FR-018** O progresso só é acompanhado (atualizado uma vez por segundo) enquanto o painel está aberto. Com
  ele fechado, nada da mídia roda em laço: nenhum relógio, nenhuma animação. O `hud dump` diz se o relógio da
  posição está rodando.
- **FR-019** A opção Now playing escolhe onde o bloco fica: Right (padrão, à esquerda da bandeja), Center (no
  lugar do título da janela, enquanto houver mídia) ou Off.

**Barra e espaço**

- **FR-020** Quando falta largura, cede nesta ordem: o título da janela encolhe (já faz hoje); depois o texto
  da mídia, até um mínimo (proposta: 120 px de jogo); depois a bandeja passa ícones pro `+N`, até sobrar só o
  `+N`. O `widthFit` (encolher a barra inteira) só entra depois disso tudo.
- **FR-021** Tamanhos em px de jogo × `s`; linhas finas por `Tokens.vline`; quadrados e ícones alinhados à
  grade de pixels físicos em 1,25 (sem rebarba de meio pixel). Cores pelas funções da barra (`ink(role)`,
  tom do papel de parede, Bar contrast High com a placa por trás).
- **FR-022** O `hud dump` ganha `tray` (por item: `id`, `title`, `status`, como o ícone foi desenhado, caixa;
  e o `+N`) e `media` (player, título, artista, estado, caixa, se o painel está aberto, posição quando
  aberto). As caixas entram em `texts` como os outros textos, pra os testes de contraste.

**Ajustes, fixtures e limites**

- **FR-023** SYSTEM ganha a categoria Top bar, logo depois de Appearance, com: Top bar height e Bar contrast
  (as linhas de hoje, que saem de Appearance com as mesmas chaves, sem migração de valor), Tray (On/Off,
  padrão On), Tray icons (Ink / Original color, padrão Ink), Hidden icons (FR-012), Now playing (Right /
  Center / Off, padrão Right) e Cover (Ink / Original color, padrão Ink).
- **FR-024** Os serviços de bandeja e mídia aceitam fixture (domínios `tray` e `media`), nos dois perfis.
  Com fixture, nada é lido do D-Bus e nenhum comando sai pros apps.
- **FR-025** Nada desta spec chama `hyprctl` nem o compositor direto, instala pacote ou edita config da
  pessoa. Nenhuma dependência nova obrigatória (os dois serviços vêm no Quickshell 0.3.2).
- **FR-026** Sem som de digitação; o anel `Loading_Circle` é a única animação de carregar; texto cortado rola.
- **FR-027** Nenhum erro ou aviso de QML no `ui.log` em todos os cenários acima, incluindo app que some no
  meio e menu que não responde.

### Key Entities

- **Item da bandeja:** um app que publicou um StatusNotifierItem. Tem `id` (a chave pra esconder e ordenar),
  nome, ícone, status, dica e, talvez, um menu.
- **Menu do app:** uma árvore de linhas (texto, ícone, separador, marcar, apagada, submenu) que o app manda
  por D-Bus e pode mudar enquanto aberto.
- **Player:** um app que publicou MPRIS. Tem nome, faixa (título, artista, álbum, capa, duração), estado e o
  que ele aceita.
- **Escolhas guardadas:** os `id` escondidos e as opções da categoria Top bar, na pasta de estado do produto.
  A escolha do player no painel não é guardada (vale só enquanto ele existe).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001** Um item de bandeja aparece e some em até 1 s depois de o app registrar ou sair (medido pelo
  `hud dump` a cada 100 ms na `check-021`).
- **SC-002** O menu do app abre em até 150 ms depois do clique direito quando o app responde na hora, e o
  anel aparece em até 150 ms quando não responde. Com um menu que nunca responde, o relógio da barra continua
  mudando a cada segundo (medido em rajada do `lab/burst`).
- **SC-003** Play/pause chega no player em até 300 ms (o `playerctl status` muda), em 10 cliques seguidos sem
  falha.
- **SC-004** Em 1920×1080, 2048 lógicos (perfil hidpi) e 2560×1440, com 5 áreas, bateria, 8 itens e a mídia
  tocando: nenhuma caixa do `hud dump` se sobrepõe, leituras, LOG e relógio aparecem inteiros e `widthFit` = 1.
  Com 12 itens, o `+N` aparece e o resto continua igual.
- **SC-005** Com um player tocando e o painel fechado, o CPU do shell sobe no máximo 1 ponto percentual em
  relação a sem player (média de 60 s, relatório do `lab/perf`).
- **SC-006** Todo menu e lista desta spec (menu de 40 linhas, lista do `+N`, Hidden icons) mostra a primeira e
  a última linha inteiras depois de ir ao fim pelo teclado e de girar a roda (`cut` e `cutBottom` falsos).
- **SC-007** `lab/check-021` PASS nos perfis 1080 e hidpi; check-003, check-019 e as checks da barra sem FAIL
  novo; `ui.log` sem WARN/ERROR novo.
- **SC-008** Homologação do dono, depois da release que trouxer a spec: Steam e Discord na bandeja da máquina
  dele, com o menu funcionando, e o navegador (ou outro player) no bloco de mídia.

## Assumptions

- Os apps de bandeja instalados na máquina do dono (Steam, Discord, EasyEffects; conferido no `pacman -Q` em
  01.12) publicam SNI, e o navegador dele publica MPRIS, como faziam no Serpantinum.
- A imagem do lab pode ganhar `python-gobject` (ou equivalente) e `playerctl` pros programas de teste; isso é
  do lab, não do produto.
- A barra continua uma faixa só, sem segunda linha. A mídia compacta e a bandeja cabem nela.
- O código só começa depois da 0.1.0 (regra "release primeiro").

## O que fica de fora

- Bandeja XEmbed (apps antigos, Wine). Quem precisar usa um tradutor por conta própria.
- Teclas de mídia: continuam na config da pessoa (o dono já usa `playerctl` no `hyprland.lua` dele). O produto
  não oferece bind de mídia nesta spec.
- OSD ou transmissão do Pod na troca de faixa.
- Letra da música, visualizador de áudio (cava), fila, playlist, shuffle e loop.
- Volume por player (fica com a ideia CS-25, do mixer).
- Mídia na tela de bloqueio.
- Impedir o descanso de tela enquanto toca (fica com a ideia de idle por mídia).
- Abrir janelas de apps ou mudar de área pelo compositor a partir da bandeja.
- Uma aba MEDIA no menu de pausa (o painel da US3 cobre o uso agora).

## Perguntas pro dono

1. **Onde fica a mídia na barra?** (a) à direita, num bloco curto antes da bandeja; (b) no centro, no lugar
   do título da janela enquanto toca; (c) alternando os dois no centro. **Recomendo (a)**: o título da janela
   continua visível, e o centro não fica trocando de texto. As outras viram a opção Now playing.
2. **Os ícones da bandeja em tinta ou nas cores dos apps?** **Recomendo tinta (Ink) como padrão**, com Original
   color na opção Tray icons: é o que combina com a barra bege e com o padrão de APPS. Em 17 px, alguns ícones
   coloridos podem ficar menos reconhecíveis em tinta; a galeria mostra os dois antes do código.
3. **O painel de mídia (capa, progresso, anterior/próxima, troca de player) entra nesta spec ou fica pra
   depois?** **Recomendo entrar, como P2**: sai depois das P1 e não segura a bandeja.
4. **Quantos ícones antes do `+N`?** **Recomendo 8** em 100% (cabe em 1920×1080 com bateria e mídia). Menos,
   a bandeja fica mais limpa; mais, o título da janela some antes nas telas de 1920.
5. **As teclas de mídia continuam na sua config, ou o produto passa a oferecer os binds (play/pause, próxima,
   anterior) no arquivo que você inclui?** **Recomendo deixar de fora agora**: as suas já funcionam com
   `playerctl`, e mexer nisso pede teste no seu `hyprland.lua`.
