# Apoio: o que saiu da 021 para a futura spec dos widgets

**De onde:** spec `021-bandeja-e-midia`, versão de 03.12.2026 anterior à rodada 03.12 (e) (commit a81ccbf).
**Por quê:** na revisão de 03.12 (e), o dono tirou da 021 a música ("o negócio da música vira widget cara. já
conversamos. isso é opcional e outro teste até em uma outra atividade, onde vamos tratar especificamente dos
widgets") e o sistema de widgets com o widget STATUS ("não acho tão interessante decidir sobre os widgets
agora. depois vemos sobre."). A futura spec dos widgets (ainda sem número) parte deste arquivo.

Aqui está o **texto completo**, copiado sem edição, de cada parte que saiu. Referências a FR, US e SC são as
da 021 daquela versão. O resumo curto de cada item, com as decisões já tomadas pelo dono, está na seção
"Vai para a spec dos widgets (futura)" no fim da `spec.md` da 021.

No fim, à parte, o texto do LOG na barra, que não vai pra spec dos widgets: foi removido pelo dono ("o log
ali some viu. muito feio. pode remover.") e fica aqui só como registro.

## Decisões do dono que valem para a futura spec

- 02.12: a música é um widget que a pessoa adiciona e remove.
- 02.12: sem medidores de uso na barra; ícones em tinta.
- 03.12 (c): CPU e RAM vão para um widget STATUS (ícone de tinta, sem número na barra) que abre uma
  janelinha com a animação do menu e sem escurecer; GPU "se possível" (só quando legível sem acordar uma
  placa dedicada suspensa); disco.
- 03.12 (e): Drawer (widget dentro da gaveta da bandeja) **não decidido**; o sistema de widgets inteiro fica
  para a futura spec.

## Contexto

### O espaço (parágrafo do widget STATUS)

**O widget STATUS** (US11) vem desligado e por isso não entra na direita cheia acima. Ligado, ocupa o mesmo
que um ícone (≈ 23 px, glifo de 17 + 6 de vão, sem número): a direita cheia passa a 675 px, e os ícones de
gaveta que cabem abertos caem um em cada tela (3 e 8 em 1920; 6 e 11 em 2048 lógicos; 17 e 22 em 2560).

Medidas usadas pela música na tabela de "O espaço" daquela versão (estimadas): a música de 107 px (texto no
mínimo de 120 px de jogo) a 205 px (máximo de 260). A tabela tinha a coluna "Ícones de gaveta que cabem
abertos sem encolher a música" e "com a música no mínimo"; a direita cheia (652 px em 1920) incluía a música
no máximo (205) e o LOG (55).

### O que o Quickshell 0.3.2 oferece (partes da mídia e do uso)

- `Quickshell.Services.Mpris`: `Mpris.players`, e por player `identity`, `desktopEntry`, `trackTitle`,
  `trackArtist`, `trackAlbum`, `trackArtUrl`, `playbackState` (Stopped, Playing, Paused), `isPlaying`,
  `position`, `length`, `canTogglePlaying`, `canGoNext`, `canGoPrevious`, `canSeek`, `canRaise`; as ações
  `togglePlaying()`, `next()`, `previous()`, `seek()`, `raise()`. O `position` não avisa quando muda: quem
  mostra o progresso precisa reler de tempos em tempos.
- Uso do sistema (janelinha STATUS): o Quickshell não tem serviço. CPU e RAM saem de `/proc/stat` e
  `/proc/meminfo`, o disco do espaço livre da raiz, e a GPU do que o kernel e o driver publicam sem root
  (ver "A GPU" na US11). Tudo é leitura de arquivo ou um comando curto; o plano escolhe o meio (`FileView`,
  `Process`), sem dependência nova.

### Armadilhas conhecidas (linhas da mídia)

| Área | Armadilha | Onde a spec cobre | Issue |
|---|---|---|---|
| Mídia | O bloco pula pra outro player quando um app qualquer emite evento | FR-044 | [end-4 #3099](https://github.com/end-4/dots-hyprland/issues/3099), [caelestia #1351](https://github.com/caelestia-dots/shell/issues/1351) |
| Mídia | Posição consultada em laço, em dobro | FR-047 | [end-4 #3569](https://github.com/end-4/dots-hyprland/issues/3569) |
| Mídia | Progresso volta a zero depois do seek | FR-045 | [caelestia #1485](https://github.com/caelestia-dots/shell/issues/1485), [noctalia #3724](https://github.com/noctalia-dev/noctalia/issues/3724) |
| Mídia | Capa cinza com URL repetida, `file://` apagado, capa achatada | FR-046 | [dux #4418](https://github.com/duxlabs-dev/dux-shell/issues/4418), [noctalia #5533](https://github.com/noctalia-dev/noctalia/issues/5533), [noctalia #5552](https://github.com/noctalia-dev/noctalia/issues/5552) |
| Mídia | Artista que chega depois do título nunca aparece | FR-042 | [Players.qml (Caelestia)](https://github.com/caelestia-dots/shell/blob/main/services/Players.qml) |
| Mídia | Navegador parado aparece como "Unknown"; Firefox não pausa | FR-042, smoke com Firefox e Chromium | [Ambxst #248](https://github.com/Axenide/Ambxst/issues/248), [dux #3795](https://github.com/duxlabs-dev/dux-shell/issues/3795) |

### Princípios (bullets que citavam mídia e STATUS)

- **II (sistema visual).** Bandeja e mídia só leem o que os apps publicam no D-Bus e mandam os comandos que
  eles oferecem. Os ícones de estado leem som, rede, Bluetooth e energia (e o do som muda o volume e o mudo) em
  tempo de execução, pelos serviços da 019, como o princípio II permite desde a 2.2.0; nada é instalado e nenhum
  arquivo do sistema ou config pessoal é editado. As teclas de mídia continuam na config da pessoa. A
  janelinha STATUS só lê o uso (CPU, RAM, GPU, disco) do que o kernel e o driver já publicam, sem root, sem
  instalar ferramenta e sem mexer em nada; o `nvidia-smi`, quando existe, vem com o driver da pessoa.
- **Fixtures.** Os serviços aceitam fixture (domínios `tray`, `media`, `weather`, `status` e `usage`), pra
  os screenshots saírem determinísticos.

### Como o lab simula (partes da mídia e do STATUS)

- **`mpris-fake`** (python3): publica um ou mais players `org.mpris.MediaPlayer2.yorhafake.*`, com título,
  artista, capa (arquivo local), duração e o que ele aceita (`CanGoNext` etc.). Recebe PlayPause, Next,
  Previous, Seek e Raise, muda o próprio estado e anota no log. O `playerctl`, instalado só na imagem do lab,
  confere o estado de fora (`playerctl -p yorhafake status`). Modos das armadilhas: artista que chega 500 ms
  depois do título; troca de faixa com a mesma URL de capa e outra imagem no arquivo; capa `file://`
  apagada; capa não quadrada; parado e sem título; um segundo player que só emite eventos sem tocar.
- **Smoke com apps reais** (só na imagem do lab): Firefox e Chromium tocando um arquivo local de áudio na
  saída nula: o bloco mostra a faixa, pausa pelo botão e some quando a aba para e fica sem título (Ambxst
  #248, dux #3795). Opcional: `mpv` com o plugin MPRIS, e `nm-applet --indicator` como app de bandeja real no
  teste de reiniciar o shell (FR-025).
- **Dois monitores:** o perfil de duas telas da 018, com a segunda em x ≠ 0 (FR-017, FR-028).
- **Uso do sistema (STATUS):** CPU, RAM e disco são os reais da VM, e o `stress-ng` (só na imagem do lab)
  sobe o CPU pra um valor conhecido. A GPU da VM não publica uso, então a GPU se prova com uma árvore
  `sysfs` falsa (placas AMD, Intel e NVIDIA, cada uma com `runtime_status` ativo ou `suspended`), apontada
  por uma variável só de teste (FR-083), e um `nvidia-smi` falso no `PATH` do shell, que anota cada chamada
  e tem os modos normal, lento (trava 30 s) e erro. O `inotifywait` na árvore falsa anota cada leitura: é a
  prova de que nada é lido com a janelinha fechada.

## Histórias

### User Story 4 - Ver o que toca e dar play/pause (Priority: P1)

Tocando música ou um vídeo do navegador, aparece o widget de música: um botão ▶/❚❚ desenhado em tinta e
"Artista — Faixa" no texto que rola quando não cabe. Clique no botão pausa e retoma. Quem não quer o widget
tira em SYSTEM › Top bar.

**Why this priority**: É o uso mais comum da mídia: saber o que toca e pausar sem procurar a janela.

**Independent Test**: Com o `mpris-fake` tocando, o widget mostra título e artista, e o clique muda o estado
que o `playerctl` lê.

**Acceptance Scenarios**:

1. **Given** nenhum player, **When** o `mpris-fake` sobe tocando, **Then** o widget aparece em até 1 s, no
   começo da direita, com ❚❚ e "Artista — Faixa". **Evidência:** `hud dump` (o campo `media`) e screenshot.
2. **Given** o widget tocando, **When** clico no botão, **Then** em até 300 ms o player fica pausado e o
   botão vira ▶. **Evidência:** `playerctl -p yorhafake status` = `Paused` e `hud dump`.
3. **Given** um título maior que o widget, **When** ele aparece, **Then** rola como o texto da 013; com
   Reduce motion, é cortado com reticências. **Evidência:** dois screenshots com intervalo, e um com Reduce
   motion.
4. **Given** a faixa muda no player, **When** o player avisa, **Then** o widget troca o texto em até 1 s.
   **Evidência:** `hud dump` antes e depois.
5. **Given** o player fecha, **When** some do D-Bus, **Then** o widget some e o bloco do meio não se mexe.
   **Evidência:** `hud dump`.
6. **Given** Now playing em Off, **When** troco, **Then** o widget não aparece nem com algo tocando, e nada
   da mídia roda. **Evidência:** `hud dump`.

### User Story 8 - Janelinha da música (Priority: P2)

Clique no texto do widget de música abre a janelinha MEDIA: a capa (em tinta, ou nas cores originais, por
opção), título, artista e álbum, o progresso num `Meter` com o tempo, e anterior, play/pause e próxima. Com
mais de um player, uma linha de escolha (`◂ Firefox ▸`) troca qual o widget mostra.

**Why this priority**: Pular faixa e ver a capa é bom, mas o essencial já está na US4.

**Independent Test**: Com dois `mpris-fake`, a janelinha mostra a capa e o progresso de um, troca pro outro, e
próxima/anterior chegam no log.

**Acceptance Scenarios**:

1. **Given** o widget, **When** clico no texto, **Then** a MEDIA abre embaixo dele e cabe na tela.
   **Evidência:** screenshot nos dois perfis.
2. **Given** a MEDIA, **When** clico em próxima ou anterior, **Then** o player recebe Next ou Previous. Um
   botão que o player não aceita fica apagado. **Evidência:** log do `mpris-fake`, screenshot.
3. **Given** a faixa tocando, **When** a MEDIA está aberta, **Then** o progresso anda a cada segundo; com ela
   fechada, nenhum relógio da mídia roda. **Evidência:** `hud dump` duas vezes com 2 s (a posição muda); com
   ela fechada, o `hud dump` mostra o relógio da posição parado, e o CPU fica no limite da SC-005.
4. **Given** dois players, **When** troco na linha de escolha, **Then** o widget e a janelinha passam a
   mostrar o escolhido, e a escolha vale enquanto ele existir. **Evidência:** `hud dump`.
5. **Given** um player que aceita `Seek`, **When** clico no `Meter`, **Then** a música pula pra aquele ponto.
   **Evidência:** log do `mpris-fake`.
6. **Given** a MEDIA, **When** clico no nome do player e ele aceita `Raise`, **Then** a janela dele vem pra
   frente, pelo próprio player (sem `hyprctl`). **Evidência:** log do `mpris-fake`.

### Da User Story 10 (Ajustes da barra)

Intro (trecho sobre widgets): "o título da janela, onde fica cada widget (Bar / Drawer / Off, incluindo o
STATUS), a bandeja e os apps dela, o estilo dos ícones e da capa, como a janelinha abre e anima, e o clima."

Cenário 2 (assumia o Drawer decidido):

2. **Given** Now playing em Bar, **When** troco pra Drawer, **Then** o widget sai da barra e aparece na
   gaveta, depois dos ícones de app, abrindo a MEDIA dali. **Evidência:** `hud dump`.

### User Story 11 - Widget STATUS e a janelinha de monitoramento (Priority: P3)

Quem quer ver o uso da máquina liga o widget STATUS em SYSTEM › Top bar. Ele aparece na direita como mais
um ícone de tinta, sem número nenhum na barra. Um clique abre a janelinha STATUS, com a animação do menu e
sem escurecer nada: a faixa de título STATUS e uma linha por medida, cada uma com o rótulo, uma barrinha e a
porcentagem: CPU, RAM, GPU (quando der pra ler) e DISK (a raiz). Os números andam enquanto ela está aberta;
fechada, nada é lido.

**Why this priority**: O dono tirou os medidores da barra (02.12) e, na resposta à pergunta 2 (03.12), pediu
"um widget pra mostrar a caixinha" com a animação do menu e a GPU "se possível". É conforto, desligado por
padrão, e não bloqueia o resto da barra.

**Independent Test**: Com o widget ligado e a fixture `usage` (CPU 12%, RAM 41%, duas GPUs, uma delas
dormindo, disco 63%), a STATUS abre do widget, mostra as linhas na ordem e com os valores da fixture, e
fecha. Sem fixture, com a árvore `sysfs` falsa e o `nvidia-smi` falso, nada é lido nem chamado com ela
fechada.

**A GPU** (FR-079 a FR-082). Lida só com a janelinha aberta, sem root e sem ferramenta nova:

| Driver | De onde vem | Observação |
|---|---|---|
| AMD (`amdgpu`) | `gpu_busy_percent` da placa (`/sys/class/drm/cardN/device/`) | porcentagem de verdade |
| NVIDIA (driver proprietário) | `nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader,nounits`, pedido só pra aquela placa | só se o `nvidia-smi` existir; nunca consultada se a placa estiver dormindo |
| Intel (`i915`, `xe`) | não há porcentagem total sem privilégio | o plano decide: frequência rotulada como frequência, ou a linha some (FR-082) |
| Outros (`nouveau`, placa virtual, sem driver) | nada | a linha não existe |

**A armadilha dos notebooks híbridos:** perguntar algo à placa dedicada acorda ela do descanso (runtime
suspend) e gasta bateria. Antes de qualquer leitura, a STATUS olha o `power/runtime_status` da placa; se for
`suspended`, não lê nem chama nada, e a linha mostra `Asleep`.

**Acceptance Scenarios**:

1. **Given** a barra de fábrica, **When** desenha, **Then** o widget STATUS não existe (padrão Off) e não
   ocupa espaço. **Evidência:** `hud dump` (sem `status-widget`).
2. **Given** SYSTEM › Top bar › Status em Off, **When** troco pra Bar, **Then** o ícone STATUS aparece logo
   antes dos ícones de estado, em tinta, sem número, e a direita cresce ≈ 23 px. **Evidência:** `hud dump`
   (caixa do widget) e screenshot antes e depois.
3. **Given** o widget, **When** clico, **Then** a janelinha STATUS abre embaixo dele com a animação do menu,
   sem escurecer, com a faixa STATUS e as linhas CPU, RAM, GPU e DISK com rótulo, barrinha e porcentagem.
   **Evidência:** screenshot nos dois perfis, `hud dump` (`popup.kind` = `status`, `usage.rows`) e `lab/burst`.
4. **Given** a STATUS aberta, **When** o `stress-ng` ocupa metade dos núcleos da VM, **Then** a linha CPU
   chega a 50 ± 10% em até 4 s. **Evidência:** `hud dump` (`usage.rows`) com horários.
5. **Given** a STATUS aberta, **When** passam 10 s, **Then** os valores foram relidos de 2 em 2 s (proposta);
   **When** fecho, **Then** o relógio da leitura para e nenhum arquivo de uso é lido. **Evidência:** `hud dump`
   (`usage.polling`) e o log do `inotifywait` na árvore falsa.
6. **Given** a árvore falsa com uma Intel e uma NVIDIA dormindo, **When** abro a STATUS, **Then** aparecem
   `GPU0 Intel` (como o plano decidir, FR-082) e `GPU1 NVIDIA` com `Asleep`, e o `nvidia-smi` falso não
   recebe nenhuma chamada. **Evidência:** screenshot, `hud dump` e o log do `nvidia-smi` falso vazio.
7. **Given** a NVIDIA acordada e o `nvidia-smi` falso no modo lento, **When** abro a STATUS, **Then** a linha
   dela mostra `—` depois do tempo limite, as outras linhas continuam andando e nunca há duas chamadas ao
   mesmo tempo. **Evidência:** `hud dump`, log do `nvidia-smi` falso (horários) e lista de processos.
8. **Given** nenhuma GPU legível (a VM sem árvore falsa), **When** abro a STATUS, **Then** a linha GPU não
   existe e a janelinha fica com CPU, RAM e DISK. **Evidência:** screenshot e `hud dump`.
9. **Given** outra janelinha aberta (LOG, por exemplo), **When** clico no widget STATUS ou aperto Tab até
   ele, **Then** é a troca de aba do menu (FR-020), sem triângulos. **Evidência:** `lab/burst`.


## Casos de borda

**Mídia**
- **Nenhum player, ou todos parados:** o widget some. Pausado continua visível, com ▶.
- **Vários players:** o widget fica no atual até a pessoa trocar (MEDIA) ou até ele parar ou sumir; só então
  passa pra outro que esteja tocando (ou pro último pausado). Um evento de outro player nunca tira o widget
  do atual (end-4 #3099, caelestia #1351).
- **Player sem título:** tocando ou pausado, mostra o nome do player (`identity`). Parado e sem título, fica
  escondido, nunca "Unknown" (Ambxst #248). Sem artista: só o título.
- **Artista que chega depois do título:** aparece quando chega (FR-042).
- **Capa que não carrega:** o quadrado do jogo, sem erro no log. Faixa nova com a mesma URL: a capa é lida
  de novo (dux #4418). Capa não quadrada: mantém a proporção (noctalia #5552).
- **Seek:** o progresso vai pro ponto escolhido e fica lá enquanto o player confirma (caelestia #1485).
- **Widget na gaveta e algo começa a tocar:** nada pula pra barra; o widget aparece dentro da gaveta.

**STATUS**
- **Sem GPU legível** (desktop com placa sem driver que publique uso, VM, `nouveau`): a linha GPU some; a
  janelinha fica com CPU, RAM e DISK, sem buraco.
- **GPU dormindo** (`runtime_status` = `suspended`): nada é lido nem chamado; a linha mostra `Asleep` com a
  barrinha vazia. Se ela acordar com a janelinha aberta, a próxima leitura já mostra o uso.
- **`nvidia-smi` que trava ou demora:** desiste no tempo limite (proposta: 2 s, o plano mede); a linha mostra
  `—` até a próxima resposta boa. A chamada seguinte só sai depois de a anterior terminar ou ser morta;
  nunca acumula processo.
- **`nvidia-smi` que não existe ou dá erro** (driver sem a ferramenta, versão estranha, saída fora de 0–100):
  a linha da NVIDIA mostra `—`; sem a ferramenta, a linha não existe. Nenhum erro de QML, um aviso só no log.
- **Consultar mantém a placa acordada:** se a sondagem do plano mostrar que a pergunta de 2 em 2 s impede uma
  NVIDIA ociosa de voltar a dormir, a consulta dela fica mais espaçada (proposta: 10 s) ou só na abertura.
  Fechada a janelinha, a placa volta ao descanso como antes.
- **Várias GPUs:** uma linha por placa, na ordem do sistema (`card0`, `card1`…), com o rótulo `GPU0 Intel`,
  `GPU1 NVIDIA`; com uma só, só `GPU`. A NVIDIA é ligada à placa certa pelo endereço PCI.
- **Janelinha aberta por horas:** a memória não cresce (SC-019); cada leitura reaproveita o mesmo objeto, e o
  `nvidia-smi` é um processo curto por vez.
- **Primeira leitura do CPU:** o CPU precisa de duas amostras. A janelinha abre com `—` na linha CPU e mostra
  o valor na segunda amostra (proposta: 500 ms depois de abrir); as outras linhas aparecem na hora.
- **Valor fora da faixa ou arquivo que some no meio** (placa removida, eGPU desligada): a linha mostra `—` e,
  se a placa sumir de vez, a linha sai na leitura seguinte.
- **Disco:** só a raiz (`/`), como o `df` mostra (usado sobre o total visível à pessoa). Outras partições e o
  `/home` separado ficam de fora.
- **Widget em Drawer** (se o dono confirmar o Drawer): o ícone aparece na gaveta e a STATUS abre dali, como
  os outros widgets (FR-039).

## Requisitos

Trechos de requisitos que ficaram na 021 e citavam música, widgets ou STATUS (texto antes da rodada (e)):

- **FR-001** A barra tem três blocos. Esquerda: as abas das áreas e o título da janela, alinhado à esquerda.
  Centro: a data, a hora e o clima. Direita, nesta ordem: o widget de música, UPDATE, LOG, a bandeja (a
  setinha e os ícones fixados; a gaveta abre entre a setinha e o LOG), o widget STATUS (quando ligado,
  FR-075) e, no canto, os ícones de estado.
- **FR-005** Na direita, quando falta espaço (tela estreita ou gaveta aberta), o texto da música encolhe até
  o mínimo (proposta: 120 px de jogo); se ainda faltar com a gaveta aberta, a gaveta mostra só os ícones que
  cabem, e os outros ficam na TRAY. Nada mais cede sozinho: nenhum ícone muda de estado (fixado, gaveta) por
  causa da largura. O `widthFit` é o último recurso, só com a gaveta fechada, e encolhe os lados sem tirar o
  centro do meio.
- **FR-007** O `hud dump` ganha `layout` (as caixas dos três blocos e o `widthFit`), `status` (por ícone:
  tipo, estado, caixa), `tray` (por item: `id`, `title`, `status`, estado fixado/gaveta/oculto, como o ícone
  foi desenhado, caixa; e `drawerOpen`), `popup` (qual janelinha está aberta, `kind`, caixa, fase da
  animação), `media` (player, título, artista, estado, caixa, se o relógio da posição roda, a posição quando
  a MEDIA está aberta) e `weather` (estado: `off`, `locating`, `no-location`, `ok`, `stale`, `no-data`;
  ícone, temperatura, unidade, cidade, hora da última atualização, caixa; e `location`: `mode` (`auto` ou
  `city`), `source` (o serviço que respondeu, `cache` ou `city`), o nome achado e `ipRequests`, quantos
  pedidos de IP desde a partida). As caixas de texto entram em `texts`, pros
  testes de contraste.
- **FR-008** A barra não mostra uso do sistema. As leituras CPU, RAM, VOL e BAT saem; volume e bateria viram
  ícones de estado (FR-009). Não existe opção Meters, barrinha de uso na barra nem cartão STATUS no menu. O
  uso do sistema (CPU, RAM, GPU e disco) fica na janelinha STATUS, aberta pelo widget STATUS (FR-075 a
  FR-083). *Resolvido em 03.12 (antiga pergunta 2).*
- **FR-016** Uma peça só, compartilhada por DATE, LOG, MEDIA, UPDATE, TRAY, STATUS, os menus dos apps da bandeja (este
  sem faixa de título) e, na 023, SOUND, NETWORK, BLUETOOTH e POWER. Aparência da seção "A janelinha".
- **FR-039** A gaveta não é automática: um app nunca muda de estado sozinho, nem por largura. Widgets em
  Drawer (FR-041) aparecem na gaveta depois dos ícones de app e abrem a janelinha deles dali.

- **FR-041** As peças da direita são widgets com lugar escolhido em SYSTEM › Top bar: Now playing, Network,
  Bluetooth, Sound, Power e Keyboard layout, cada um com Bar (padrão) / Drawer / Off, e Status (FR-075), com
  Bar / Drawer / Off e padrão Off. UPDATE e LOG ficam sempre na barra. Confirmado pelo dono: a música se adiciona e remove (Bar / Off). Proposta do coordenador,
  a confirmar: Drawer pra música e pros ícones de estado (ver "Itens em aberto").

**Mídia**

- **FR-042** Com um player tocando ou pausado, o widget de música mostra o botão ▶/❚❚ desenhado em tinta (sem
  glifo de fonte nem asset) e "Artista — Faixa" num `ScrollingLabel` de largura máxima fixa em px de jogo
  (proposta: 260). Sem player, ou só players parados, o widget não existe. Título e artista são observados
  cada um por si: o artista que chega depois do título aparece (Players.qml do Caelestia). Player parado e
  sem título fica escondido; nenhum texto vira "Unknown" (Ambxst #248). O smoke com Firefox e Chromium
  confere pausar e esconder (dux #3795).
- **FR-043** O botão chama `togglePlaying()`; se o player não aceita (`canTogglePlaying` falso), fica apagado.
- **FR-044** O player mostrado só muda por ação explícita (a escolha na MEDIA) ou quando o atual para ou some
  (end-4 #3099, caelestia #1351). Aí passa pra um que esteja tocando (ou pro último pausado). Na partida do
  shell, o primeiro é o que estiver tocando.
- **FR-045** Clique no texto abre a MEDIA (US8): capa, título, artista, álbum, progresso com o tempo, anterior
  / play-pause / próxima, a linha de escolha do player quando há mais de um. Botões que o player não aceita
  ficam apagados. Clique no `Meter` busca (`canSeek`); durante o seek, a posição mostrada é a pedida e não é
  sobrescrita pela antiga até o player confirmar (caelestia #1485, noctalia #3724). Clique no nome do player
  chama `raise()` (`canRaise`).
- **FR-046** A capa segue a opção Cover: Ink (duotone, padrão) ou Original color. É recarregada a cada troca
  de faixa (dux #4418); URL vazia, arquivo apagado ou falha viram o quadrado do jogo (noctalia #5533); a
  proporção é preservada (noctalia #5552).
- **FR-047** O progresso só é acompanhado (uma vez por segundo) enquanto a MEDIA está aberta. Fora isso, nada
  da mídia roda em laço. Uma posição só, num serviço só (end-4 #3569). O `hud dump` diz se o relógio roda.
- **FR-048** Now playing não tem Center: o centro é do relógio e do clima. As teclas de mídia continuam na
  config da pessoa; o produto não as toma (decisão do dono de 02.12).

- **FR-068** SYSTEM ganha a categoria Top bar, logo depois de Appearance, com: Top bar height e Bar contrast
  (as linhas de hoje, que saem de Appearance com as mesmas chaves, sem migração de valor), Window title
  (On/Off, padrão On), os widgets da FR-041 (Now playing, Network, Bluetooth, Sound, Power, Keyboard layout,
  Status),
  Tray (On/Off, padrão On), Tray icons (Ink / Original color, padrão Ink), Tray apps (FR-038), Cover (Ink /
  Original color, padrão Ink), Open on, Popup triangles e Popup pace (FR-018), Weather (On/Off, padrão On),
  Location (FR-059), City (FR-051), Units (°C / °F, padrão °C) e a linha de ajuda do crédito (FR-058).
- **FR-069** Os serviços de bandeja, mídia, clima, estado e uso aceitam fixture (domínios `tray`, `media`,
  `weather`, `status` e `usage`), nos dois perfis. Com fixture, nada é lido do D-Bus, nenhum comando sai pros apps ou
  pro sistema e nenhum pedido de rede sai (nem de IP: a fixture `weather` traz o local).
- **FR-074** O produto decide pela pessoa só na primeira vez: o lugar inicial de cada widget e o estado
  inicial de cada app (Drawer) valem até ela mudar. Um update nunca reescreve o que ela escolheu (lugar dos
  widgets, estado dos apps, Location, cidade, opções da Top bar). Location: Automatic vale só pra quem nunca
  escolheu.

**Widget STATUS e a janelinha de monitoramento (US11)**

- **FR-075** O widget STATUS é um widget da direita (FR-041): Bar / Drawer / Off em SYSTEM › Top bar ›
  Status, **padrão Off** (escolha do coordenador, pra barra continuar limpa por padrão como o dono pediu em
  02.12; pode mudar). Na barra, fica logo antes dos ícones de estado. É um ícone de tinta de glifo próprio,
  na grade de 16 × 16 da FR-009 (ponto de partida: três colunas de alturas diferentes dentro de um quadrado;
  a galeria confirma), sem fonte de terceiros nem asset do jogo, e **sem número na barra**. Ocupa 23 px +
  vão, como um ícone de estado, e segue os estados visuais da FR-013. A dica (500 ms) diz só "Status", sem
  ler nada.
- **FR-076** Clique no widget abre a janelinha STATUS, a peça comum (FR-016 a FR-024): animação do menu, sem
  escurecer, uma por vez, troca como aba (o widget entra na ordem do Tab na posição dele na barra), fecha com
  Esc, clique fora ou no próprio widget. Clique direito e roda não fazem nada.
- **FR-077** Conteúdo da STATUS (a "caixinha"): a faixa de tinta com o título STATUS (o valor à direita da
  faixa é o CPU, `12%`); uma linha por medida, nesta ordem: `CPU`, `RAM`, as GPUs (FR-079) e `DISK`; cada
  linha com o rótulo, uma barrinha no estilo do `Meter` (preenchida na proporção, em tinta, `alert` a partir
  de 90%, proposta) e a porcentagem em algarismos tabulares à direita; rodapé com `SYSTEM › Top bar ▸`. As
  linhas são só de leitura: a pipa anda por elas, mas ←→, Enter e a roda não mudam nada. A STATUS cabe na
  área e não rola com até 4 GPUs.
- **FR-078** As medidas: **CPU** = parte do tempo ocupado de todos os núcleos entre duas amostras de
  `/proc/stat` (`—` até a segunda amostra, proposta: 500 ms depois de abrir); **RAM** = (`MemTotal` −
  `MemAvailable`) / `MemTotal`, de `/proc/meminfo` (o rótulo é RAM, nunca MEM); **DISK** = usado / total da
  raiz (`/`), como o `df` mostra. Tudo é relido **só enquanto a STATUS está aberta**, de 2 em 2 s (proposta,
  dentro de 1–2 s). Ao fechar, o relógio para e nenhum arquivo ou processo de uso roda. Nenhuma leitura
  começa com o widget sozinho na barra.
- **FR-079** GPU: uma linha por placa de vídeo, na ordem do sistema (`card0`, `card1`…; as saídas como
  `card0-HDMI-A-1` não contam), rotulada `GPU0 Intel`, `GPU1 NVIDIA` (o fabricante pelo driver da placa:
  `amdgpu`, `nvidia`, `i915`/`xe`); com uma placa só, o rótulo é `GPU` mais o fabricante na dica. Uma placa
  sem leitura possível (outro driver, placa virtual) não tem linha; sem nenhuma GPU legível, nenhuma linha
  GPU. **Regra geral:** nunca mostrar um número que não seja o que diz ser; o que não se lê vira `—` ou some.
  **Antes de qualquer leitura de qualquer placa**, a STATUS lê `power/runtime_status` da placa (o mesmo que
  `/sys/bus/pci/devices/<endereço>/power/runtime_status`); se for `suspended`, não lê nem chama nada pra ela,
  e a linha mostra `Asleep` com a barrinha vazia.
- **FR-080** AMD: o uso vem de `gpu_busy_percent` da placa (`/sys/class/drm/cardN/device/gpu_busy_percent`),
  sem root. Valor fora de 0–100 ou erro de leitura: `—`.
- **FR-081** NVIDIA (driver proprietário): o uso vem de `nvidia-smi --query-gpu=utilization.gpu
  --format=csv,noheader,nounits`, pedido só pra placa daquela linha (pelo endereço PCI, `--id=<endereço>`),
  só com a STATUS aberta e só com a placa acordada (FR-079). Uma chamada por vez; tempo limite curto
  (proposta: 2 s, o plano mede), e passado o limite o processo é morto e a linha mostra `—`. Sem o
  `nvidia-smi` no sistema, a NVIDIA não tem linha. O `nvidia-smi` vem com o driver: não vira dependência nem
  pacote novo; se o produto mostrar avisos de dependências opcionais, ele entra como opcional, no padrão que
  o produto já usa pra isso. Se consultar de 2 em 2 s impedir uma placa ociosa de voltar a dormir (sondagem
  do plano), a consulta da NVIDIA fica mais espaçada.
- **FR-082** Intel (`i915`, `xe`): não existe porcentagem de uso total sem privilégio, e a STATUS não inventa
  uma. **Para o plano decidir**, entre: (a) mostrar a frequência atual sobre a máxima
  (`gt_act_freq_mhz` / `gt_max_freq_mhz` no `i915`, ou o equivalente do `xe`), rotulada como frequência
  (`GPU0 Intel · clock`, valor em MHz, nunca com `%`), com a barrinha na proporção; ou (b) esconder a linha.
  Até o plano decidir, vale (b). A regra da FR-079 vale aqui: nada de `%` que não seja uso.
- **FR-083** O `hud dump` ganha `usage`: `polling` (se o relógio da leitura roda), o intervalo, e por linha
  `kind` (`cpu`, `ram`, `gpu`, `disk`), rótulo, valor, estado (`ok`, `asleep`, `no-data`), de onde veio
  (`proc`, `sysfs`, `nvidia-smi`, `freq`) e caixa; e `gpuQueries` (quantas chamadas ao `nvidia-smi` desde a
  partida). A fixture `usage` dá os valores sem ler nada. Pro lab, a raiz do `/sys` lida pela GPU e o
  caminho do `nvidia-smi` mudam só por variáveis só de teste (nomes no plano, no padrão de
  `YORHA_WEATHER_URL`); nenhuma opção do SYSTEM troca isso.

## Key Entities

- **Widget:** uma peça da direita com um lugar: Bar, Drawer ou Off.
- **Player:** um app que publicou MPRIS. Tem nome, faixa (título, artista, álbum, capa, duração), estado e o
  que ele aceita.
- **Leitura de uso:** medida (CPU, RAM, GPU, disco), valor ou estado (`ok`, `asleep`, `no-data`), de onde
  veio e a hora. Só existe com a STATUS aberta; nada é guardado.
- **GPU:** a placa (`cardN`), o endereço PCI, o driver (que diz o fabricante e como ler), se está dormindo
  (`runtime_status`) e se há leitura possível.

## Success Criteria

- **SC-001** Em 1920×1080, 2048 lógicos (perfil hidpi) e 2560×1440, o centro do bloco do meio fica a ± 1 px
  físico do centro da tela, e a caixa dele é idêntica em todos os casos da US1 (título, áreas, 0 a 12 ícones,
  gaveta aberta e fechada, música, segundos).
- **SC-002** Nos três tamanhos, com 5 áreas, bateria, Bluetooth, dois layouts de teclado, música, UPDATE, LOG
  e 2 apps fixados de 12: com a gaveta fechada, nenhuma caixa do `hud dump` se sobrepõe, tudo aparece sem
  corte, `widthFit` = 1 e a música fica no máximo. Com a gaveta aberta, o número de ícones de gaveta à vista
  bate com a tabela de "O espaço" (± 1) e o `widthFit` continua 1. Nenhuma leitura de CPU ou RAM no dump.
- **SC-005** Play/pause chega no player em até 300 ms, em 10 cliques seguidos sem falha. Com um player
  tocando e a MEDIA fechada, o CPU do shell sobe no máximo 1 ponto percentual em relação a sem player (média
  de 60 s, `lab/perf`). Com dois `mpris-fake`, o segundo emitindo eventos a cada 2 s por 1 min, o widget não
  sai do primeiro; depois de um seek, o progresso nos 3 s seguintes nunca fica antes do ponto pedido; nos
  modos de capa e de artista tarde, o `hud dump` e o screenshot mostram o esperado. Smoke com Firefox e
  Chromium: pausa pelo botão e some parado e sem título.
- **SC-010** Homologação do dono, depois da release que trouxer a spec: os apps de bandeja dele na gaveta e
  fixados, com o menu funcionando; o navegador no widget de música; o clima da cidade dele no centro; volume,
  rede e bateria pelos ícones.
- **SC-011** Memória: num teste longo da `check-021` (1 h; 500 ciclos de abrir e fechar cada janelinha, o
  menu da bandeja e a gaveta, com troca de faixa e de capa a cada ciclo), o RSS do shell no fim fica a no
  máximo 10% (ou 20 MB, o que for maior) do RSS depois do primeiro ciclo, e com tudo fechado o `hud dump` diz
  que nenhuma janelinha existe (serpantinum #505). Medido no `lab/perf`.
- **SC-016** STATUS: o papel aparece dentro do mesmo tempo das outras janelinhas (SC-012: até 450 ms, na hora
  com Reduce motion); RAM, DISK e GPU têm valor na montagem, e o CPU em até 1 s depois do clique. Com o
  `stress-ng` em metade dos núcleos, o CPU mostra 50 ± 10% em até 4 s. Medido com `lab/burst` e `hud dump`.
- **SC-017** Com o widget ligado e a STATUS fechada por 10 min (e de novo depois de 20 ciclos de abrir e
  fechar): zero chamadas ao `nvidia-smi` falso (log vazio e `gpuQueries` parado), zero leituras na árvore
  `sysfs` falsa (log do `inotifywait`), nenhum processo filho de uso vivo e `usage.polling` falso. Com o
  widget em Off, o mesmo. Medido no lab, com `lab/perf`.
- **SC-018** GPU dormindo: com a NVIDIA da árvore falsa em `suspended`, abrir e fechar a STATUS seguidamente
  por 1 min dá zero chamadas ao `nvidia-smi` e a linha `Asleep` em todas as aberturas; a placa continua
  `suspended`. Com o `nvidia-smi` falso travando, a linha mostra `—` em até 3 s, as outras continuam a mudar
  e nunca há mais de um processo dele vivo. Numa máquina híbrida real, a homologação confere que a placa
  dedicada ociosa continua dormindo depois de 1 min de abre e fecha.
- **SC-019** STATUS aberta por 2 h (teste longo da `check-021`, com a fixture de GPU acordada): o RSS do shell
  no fim fica a no máximo 10% (ou 20 MB, o que for maior) do RSS depois do primeiro minuto, e o número de
  processos filhos nunca passa de 1. Medido no `lab/perf`.

## Assumptions

- Apps comuns de bandeja (Steam, Discord, EasyEffects) publicam SNI, e os navegadores publicam MPRIS.
- A imagem do lab pode ganhar `python-gobject` (ou equivalente), `playerctl` e `stress-ng` pros programas de
  teste; isso é do lab, não do produto.
- O kernel publica `gpu_busy_percent` nas placas AMD e `power/runtime_status` em toda placa PCI, legíveis sem
  root; o `nvidia-smi` do driver proprietário aceita `--id` com o endereço PCI. O plano confirma na sondagem.

## O que fica de fora (linhas da mídia e do STATUS)

- Letra da música, visualizador de áudio, fila, playlist, shuffle e loop.
- Medidores de uso na barra (o uso fica só na janelinha STATUS) e a opção Meters.
- Na STATUS: temperatura, uso por processo ou por núcleo, gráfico de histórico, memória de vídeo, outras
  partições além da raiz e o uso total de GPUs Intel (não existe sem privilégio).
- Mídia e clima na tela de bloqueio.
- Impedir o descanso de tela enquanto toca (fica com a ideia de idle por mídia).

## Clarifications

### Da sessão 2026-12-02

- Q: A música? → A: É um widget que a pessoa adiciona e remove.
- Q: Painel da mídia nesta spec (antiga pergunta 3)? → Sem resposta explícita; o protótipo aprovado como
  direção inclui a MEDIA. Fica como P2 (US8).

### Session 2026-12-03 (c) (resposta do dono à pergunta 2)

O dono viu uma página com as duas saídas: (a) a opção Meters desligada mais um cartão STATUS no menu, e (b)
sumir de vez.

- Q: Pra onde vão CPU e RAM? → A: "Na real é bom ter um widget pra mostrar a caixinha igual tu fez. Aí deixa
  a mesma animação do menu que a gente conversou pra aparecer a modal do monitoramento. Adiciona também um
  monitoramento de carga de uso da GPU se possível." Leitura do coordenador: nada de barrinhas na barra nem
  opção Meters; um widget STATUS (ícone de tinta, sem número) abre a janelinha STATUS (a peça comum, FR-016
  a FR-024) com a caixinha: CPU, RAM, GPU quando der pra ler, e disco. Não há cartão no menu. Viraram a
  US11, os FR-075 a FR-083 e as SC-016 a SC-019; o FR-008 aponta pra eles.
- Q: O widget vem ligado? → A: Não respondido; o coordenador escolheu Off, pela barra limpa de 02.12. Pode
  mudar.
- Q: E a GPU Intel, que não dá porcentagem sem root? → A: Fica pro plano (FR-082), com a regra de nunca
  mostrar número que não seja o que diz ser; até lá, a linha some.

### Itens em aberto que eram dos widgets

- **Widgets em Drawer.** Proposta do coordenador: toda peça da direita (música e ícones de estado) tem Bar /
  Drawer / Off. Confirmado só o "adicionar e remover" da música. Se o dono preferir, fica Bar / Off e a
  gaveta é só de apps.
- **STATUS, pro plano:** GPU Intel (frequência rotulada ou esconder, FR-082); o tempo limite do `nvidia-smi`
  e se consultar de 2 em 2 s mantém uma NVIDIA ociosa acordada (FR-081); se a NVIDIA aparece em
  `/sys/class/drm` com o driver de hoje ou precisa ser achada pela PCI; o intervalo exato (1 ou 2 s); o glifo
  do widget e o padrão Off (FR-075).

## À parte: o LOG na barra (removido pelo dono em 03.12 (e), não vai para a spec dos widgets)

O contador `LOG N` e a janelinha LOG saíram da barra. O LOG continua na aba LOG do menu (text log, specs 008
e 013). Texto que saiu:

### User Story 9 - Janelinhas da data, do LOG e do UPDATE (Priority: P3, pode ser cortada em partes)

Clique no relógio ou no clima abre a DATE, centrada: a data com o dia da semana, a grade do mês (segunda
primeiro, hoje num quadrado de tinta) e a previsão de hoje e dos próximos 3 dias. Clique no `LOG 3` abre a
LOG: as últimas transmissões, Do not disturb e `Open LOG ▸`. Clique no selo UPDATE abre a UPDATE: a versão
nova, o resumo das notas e `Update now ▸`.

**Why this priority**: Hoje o LOG e o UPDATE já abrem o menu inteiro, e o essencial do clima já está na
barra. As três são conforto, e cada uma pode ser cortada sozinha.

**Independent Test**: Com fixture, cada uma abre do seu gatilho, cabe na tela e mostra os dados da fixture.

3. **Given** 4 transmissões, 3 não lidas, **When** clico no LOG, **Then** a LOG mostra as 4 com a marca nas
   3; Do not disturb ligado vira `DND 3` na barra. **Evidência:** screenshot e `hud dump`.

- **FR-015** Etiquetas de estado no estilo do selo, logo antes dos ícones e só quando ligadas: `■ AWAKE`
  (Never sleep) e `■ NIGHT` (Night light ligada agora). O `LOG N` vira `DND N` com Do not disturb, como hoje.
- **FR-061** Clique no `LOG N` abre a LOG: as 4 últimas transmissões (app, título, hora), as não lidas
  marcadas; Do not disturb (`◂ OFF ▸`); `Open LOG ▸` abre o LOG inteiro no menu, como o clique de hoje.
