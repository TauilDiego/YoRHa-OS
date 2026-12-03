# Feature Specification: Barra nova: estado em ícones, janelinhas, bandeja com gaveta, mídia e clima

**Feature Branch**: `021-bandeja-e-midia` (sai da `main`, commit b6e101b)

**Created**: 01.12.2026 · **Reescrita**: 03.12.2026

**Status**: Rascunho, reescrito em 03.12 com as decisões do dono de 02.12 sobre a barra. Aguarda a aprovação
do dono. Pela regra "release primeiro" (01.11), a spec pode ser aprovada antes da 0.1.0, mas o código só
começa depois dela.

**Input**: plano dado ao dono em 01.12: depois da 0.1.0, a primeira feature é "bandeja + mídia na barra". No
mesmo dia, o dono pediu o layout novo: "esquerda fica os workspaces, no meio fica hora e clima, e na direita
ficam os icones e bandeja". Em 02.12, ele tirou da barra o uso do sistema ("isso era útil mais pra quando
estávamos testando") e pediu, no lugar, ícones de estado com "pequenas janelas com a mesma animação do menu
só que sem o fundo escuro". No mesmo dia, respondeu às perguntas da versão anterior: ícones em tinta, música
como widget que se adiciona e remove, o que não cabe atrás de uma setinha que expande (como no Omarchy) e
teclas de mídia na config da pessoa. O protótipo "Spec 021 barra nova" (02.12) mostra a proposta viva. O
roteiro da migração (03.11) já apontava a falta de bandeja, música e clima. As ideias CS-13 (bandeja), CS-16
(tocando agora) e CS-24 (painel de mídia), da pesquisa de concorrentes de 03.11, seguem como ponto de
partida.

## O que mudou nesta versão

| Data | O que |
|---|---|
| 01.12 | Primeira versão: relógio e clima no centro, bandeja e mídia à direita, clima pelo Open-Meteo. Revisão do coordenador: leituras compactas quando a direita aperta. Armadilhas da pesquisa de campo viram requisitos e testes. |
| 02.12 | Decisões do dono: sem medidores de uso na barra; ícones de estado com janelinhas (animação do menu, sem escurecer); ícones em tinta; música é widget; gaveta com setinha no lugar do `+N`; teclas de mídia na config da pessoa. |
| 03.12 | Esta reescrita. **Saem:** as leituras CPU/RAM/VOL/BAT, as leituras compactas, o `+N` e sua lista, a lista Hidden icons, a pergunta 4 antiga (o que cede primeiro) e as perguntas 2, 3 e 5 antigas (respondidas). **Entram:** ícones de estado (US6), a janelinha como peça comum (seção "A janelinha", FR-016 a FR-024), a gaveta da bandeja e a janelinha TRAY (US3), widgets Bar/Drawer/Off, as janelinhas SOUND, NETWORK, BLUETOOTH e POWER (US7) e DATE, LOG e UPDATE (US9). **Ficam:** relógio e clima fixos no meio; bandeja com o menu do app; play/pause com texto que rola; clima pelo Open-Meteo; painel da mídia (agora a janelinha MEDIA); cartão de previsão (agora dentro da DATE); a categoria Top bar; as armadilhas de 01.12. Os FR foram renumerados (tabela em Clarifications). |

## Contexto

**A barra de hoje** (`shell/hud/Hud.qml`), da esquerda pra direita: as abas das áreas, o título da janela no
centro, e à direita CPU, RAM, VOL e BAT, o selo UPDATE, o contador LOG, a data e a hora. Tudo é medido em px
de jogo vezes `s` (a regra do tamanho de jogo: a aba de 47 px do jogo cabe nos 33 px da barra de 68, então
`s` ≈ 0,70 em 100%). Linhas finas usam `Tokens.vline` (sempre um número inteiro de pixels físicos). Quando
tudo não cabe na largura, a barra encolhe inteira (`widthFit`), como último recurso.

**A barra nova:**

```
| [01][02][03][04][05]  Título da janela…   |  2026.12.03 13:37:00  ☁ 23°C  |  ▶ Artista — Faixa  ■ UPDATE 0.0.13  LOG 3  ◂[■][■]  US  ≋  ᛒ  ◁)  ▭ 87 |
  esquerda: abas e título                     centro: fixo no meio da TELA     direita: música, UPDATE, LOG, bandeja (seta + fixados), ícones de estado no canto
```

- **Esquerda:** as abas das áreas e, logo depois, o título da janela, alinhado à esquerda. O título é o
  primeiro a encolher e se desliga em SYSTEM › Top bar › Window title.
- **Centro:** a data e a hora (o relógio de hoje, `yyyy.MM.dd HH:mm:ss`) e o clima. O bloco fica no meio da
  tela, não entre os vizinhos, e nunca se move nem é coberto.
- **Direita, nesta ordem:** o widget de música (só quando algo toca), UPDATE (só com versão nova), LOG, a
  bandeja (a setinha da gaveta e os ícones fixados) e, no canto, os ícones de estado: layout do teclado (só
  com mais de um), rede, Bluetooth, som e bateria (com o número).
- **Sem medidores de uso.** CPU e RAM saem da barra. Volume e bateria deixam de ser barrinhas e viram
  ícones de estado. Pra onde vão CPU e RAM ainda está em aberto (pergunta 2).

### O espaço

Medido no `hud dump` do lab (perfis 1080 e hidpi, 5 áreas, `s` ≈ 0,70, Interface scale 100%), em px lógicos:
aba 67 + 7 de vão; as 5 abas ocupam 379 px desde a margem; data + hora 244 px; vão entre blocos 18 px (26
de jogo); margem 10 px. **Estimados**, pra o plano medir na galeria: o clima ≈ 70 px; cada ícone (bandeja ou
estado) 17 px + 6 de vão (23); a setinha ≈ 14 px; o número da bateria ≈ 20 px; o layout do teclado ≈ 28 px;
o LOG ≈ 55 px; o UPDATE ≈ 120 px; a música de 107 px (texto no mínimo de 120 px de jogo) a 205 px (máximo de
260).

O bloco do centro tem ≈ 332 px. Cada metade é o que sobra entre ele e a borda, menos o vão e a margem. A
direita "cheia" abaixo tem música no máximo, UPDATE, LOG, setinha com 2 fixados e os 5 itens de estado (com
o layout do teclado): 205 + 120 + 55 + 60 + 140 + 4 vãos de 18 = **652 px**.

| Tela (lógica) | Cada metade | Título (esquerda, 5 abas) | Direita cheia, gaveta fechada | Ícones de gaveta que cabem abertos sem encolher a música | com a música no mínimo |
|---|---|---|---|---|---|
| 1920×1080, escala 1 | 766 px | 369 px | 652 px, sobra 114 | 4 | 9 |
| 2048 lógicos (2560×1600 em 1,25, perfil hidpi) | 830 px | 433 px | sobra 178 | 7 | 12 |
| 2560×1440, escala 1 | 1086 px | 689 px | sobra 434 | 18 | 23 |

**O que isso diz:** sem as quatro leituras (578 px), a direita tem folga em 1920 com tudo à vista, sem
ninguém precisar ceder e sem o `widthFit`. O aperto só volta com a gaveta aberta e cheia, e aí o texto da
música encolhe (FR-005). As leituras compactas e o `+N` deixam de ser necessários. Uma tela de 1920×1080 em
escala 1 é caso real do dono, ao lado de um notebook de 2048 lógicos.

### O que o Quickshell 0.3.2 oferece

Lido nos `.qmltypes`, sem rodar nada.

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
  `togglePlaying()`, `next()`, `previous()`, `seek()`, `raise()`. O `position` não avisa quando muda: quem
  mostra o progresso precisa reler de tempos em tempos.
- Estado (som, rede, Bluetooth, energia, layout do teclado): já chega pelos serviços que a 019 criou pras
  categorias Sound, Network, Bluetooth e Power do SYSTEM. Os ícones e as janelinhas leem desses mesmos
  serviços; nada novo é lido do sistema.
- Clima: o Quickshell não tem serviço. Vem do Open-Meteo por HTTPS (ver "O clima").

### A janelinha

Tudo que pendura da barra é a mesma peça: o cartão dos menus do jogo, colado embaixo do que foi clicado.

- **Aparência:** faixa de tinta no topo (49 px de jogo) com o quadradinho claro e o título em caixa alta; à
  direita da faixa, o valor que resume (`64%`, o nome da rede); corpo no tom do cartão; sombra dura
  (deslocada, sem desfoque); as linhas são as do SYSTEM (quadrado, rótulo, valor à direita; a selecionada
  vira faixa de tinta com a pipa); rodapé com uma régua fina e o atalho pra categoria (`SYSTEM › Sound ▸`).
  O menu de um app da bandeja usa o mesmo cartão sem a faixa de título (a janela de escolha da 013).
- **Sem escurecer:** o que está atrás fica como está. O contraste vem da faixa de tinta e da sombra dura.
- **Abrir** (nenhuma aberta), com os tempos do menu (`Tokens.motion`): a placa do ícone e a haste até a
  régua (160 ms); a **grade** (100 ms, as arestas dos triângulos com as cópias vermelha e ciano, recortadas
  no retângulo da janelinha); os **triângulos** (300 ms, cada célula vira papel num instante sorteado, 30%
  passando por um quadro escuro de 33 ms); a **montagem** (título digitando, valor da faixa, régua, linhas
  em cascata, rodapé, pipa por último). Os controles respondem assim que os triângulos terminam (≈ 0,4 s).
- **Fechar** (Esc, clique fora, clique no mesmo ícone): os triângulos levam a janelinha em 230 ms e a haste
  sobe em 120 ms.
- **Trocar** (outra já aberta: clique noutro ícone, ou Tab / Shift+Tab): é a troca de aba do menu, sem
  triângulos. O conteúdo sai em 133 ms, fica vazio 67 ms, a moldura desliza e muda de tamanho até o outro
  ícone em 150 ms (OutCubic), e o conteúdo novo entra em cascata.
- **O que os outros fazem** (pesquisa de 02.12, lendo o código): Omarchy 4, Caelestia e Serpantinum abrem um
  painel pequeno por ícone, sem escurecer, uma por vez; Omarchy e Serpantinum transformam um no outro ao
  trocar. Noctalia 5 e Dux usam um painel único com abas; end-4, uma barra lateral. Os outros abrem com fade
  e escala em ≈ 0,18 s; a nossa leva ≈ 0,4 s até o papel, de propósito, e o Reduce motion abre na hora.

### O clima

- **Fonte:** Open-Meteo, grátis e sem chave. Previsão em `api.open-meteo.com` (`/v1/forecast`, com
  `current=temperature_2m,weather_code,is_day`); busca de cidade em `geocoding-api.open-meteo.com`
  (`/v1/search`). Atualiza a cada 15 min (96 pedidos por dia, bem abaixo do limite do uso gratuito, que é
  pra uso não comercial: o projeto é gratuito e de fã).
- **Atribuição:** os dados do Open-Meteo são CC BY 4.0. Pela regra de crédito do projeto, entra no
  `CREDITS.md` (fonte, licença, link) e numa linha de ajuda em SYSTEM › Top bar.
- **Ícones próprios**, desenhados em tinta, 8 formas: céu limpo de dia, céu limpo de noite, poucas nuvens,
  nublado, neblina, chuva/garoa, neve, tempestade. Nada de fonte de ícones de terceiros, nada de asset do
  jogo. Os códigos WMO: 0 → limpo (dia ou noite pelo `is_day`); 1–2 → poucas nuvens; 3 → nublado; 45, 48 →
  neblina; 51–57, 61–67, 80–82 → chuva/garoa; 71–77, 85, 86 → neve; 95, 96, 99 → tempestade. Código
  desconhecido: nublado.
- **Localização (em aberto, pergunta 1).** (a) A cidade digitada uma vez em SYSTEM › Top bar › City, com a
  busca de cidades do Open-Meteo e uma lista de resultados (nome, região, país); nenhum pedido sai do PC
  antes de a pessoa digitar; guarda-se o nome, as coordenadas e o fuso, na pasta de estado do produto. (b)
  Além disso, Location: City / Automatic, em que Automatic acha a cidade pelo IP, uma vez por partida do
  shell, em `ipinfo.io` (HTTPS, sem chave; o `ip-api.com` só responde por HTTP no plano grátis). O custo de
  (b): o serviço recebe o IP da pessoa, e o palpite costuma errar a cidade (VPN, operadora). Esta spec
  escreve (a) como padrão e marca o que (b) acrescenta.

### O jogo e as referências

NieR:Automata não tem bandeja, player, clima nem janelinhas na barra. A proposta encaixa tudo na linguagem
da barra e dos menus: tinta sobre o papel, pouca cor, quadrados do jogo, texto que rola (013), o cartão e a
animação de triângulos do menu. Nada vem do jogo (nem ícone, nem som, nem fonte).

Referências de comportamento (só ideia, sem código nem asset): Omarchy 4 (painéis por ícone, gaveta da
bandeja revelada no hover, ícone de estado que some sem o hardware, Tab pra vizinha), Waybar (módulos `tray`
e `mpris`: clique esquerdo ativa, direito abre o menu, do meio é a ação secundária), Caelestia, Noctalia
(clima pelo Open-Meteo), DankMaterialShell (mídia com painel) e o Serpantinum (janelas de rede e áudio,
clima na barra). Os travamentos de bandeja no DMS (#726) e no Caelestia (#918) vieram de menus D-Bus que
demoram ou não respondem: aqui isso vira requisito (FR-032).

### Armadilhas conhecidas

Fontes: a pesquisa de campo de 01.12 (relatório privado, tabela "As armadilhas que cada spec deve cobrir") e
a pesquisa das janelinhas de 02.12 (Omarchy no commit 874548a e os outros shells). Cada linha virou requisito
ou teste, citado ao lado.

| Área | Armadilha | Onde a spec cobre | Issue |
|---|---|---|---|
| Bandeja | Ícones pulam de lugar quando uma propriedade muda, porque o Repeater usa o índice | FR-029 | [Dux v2.0.0 (#3386)](https://github.com/duxlabs-dev/dux-shell/releases/tag/v2.0.0) |
| Bandeja | Tooltip que muda toda hora redesenha a barra | FR-031 | [noctalia #5292](https://github.com/noctalia-dev/noctalia/issues/5292) |
| Bandeja | Menu abre longe do ícone num monitor com x ≠ 0 | FR-017, FR-028, SC-004 | [dux #4408](https://github.com/duxlabs-dev/dux-shell/issues/4408) |
| Bandeja | App que registrou antes do shell subir fica de fora, também depois de reiniciar o shell | FR-025, SC-003 | [dux #4151](https://github.com/duxlabs-dev/dux-shell/issues/4151), [end-4 #2000](https://github.com/end-4/dots-hyprland/issues/2000), [end-4 #1510](https://github.com/end-4/dots-hyprland/issues/1510) |
| Bandeja | Item Passive que nunca some; ícones X11 ausentes | FR-025, casos de borda | [caelestia #1964](https://github.com/caelestia-dots/shell/issues/1964), [caelestia #767](https://github.com/caelestia-dots/shell/issues/767) |
| Janelinha | A roda dentro do painel mexe no volume em vez de rolar a lista | FR-012, FR-016 | [omarchy #17105](https://github.com/omacom/omarchy/issues/17105) |
| Janelinha | Abre no monitor errado; clique noutro monitor não fecha | FR-017, FR-019, SC-013 | [serpantinum #168](https://github.com/ilyamiro/serpantinum/issues/168), [serpantinum #639](https://github.com/ilyamiro/serpantinum/issues/639), [dux #1863](https://github.com/duxlabs-dev/dux-shell/issues/1863) |
| Janelinha | Camada invisível fica presa e trava o mouse | FR-023, SC-013 | [omarchy #11061](https://github.com/omacom/omarchy/issues/11061), [omarchy #13382](https://github.com/omacom/omarchy/issues/13382) |
| Janelinha | Painel fica aberto por cima da tela de bloqueio | FR-019 | [omarchy #11234](https://github.com/omacom/omarchy/issues/11234) |
| Janelinha | Abrir no hover sem atraso irrita; usuários pedem clique | FR-018 (clique é o padrão) | [caelestia #372](https://github.com/caelestia-dots/shell/issues/372), [caelestia #1019](https://github.com/caelestia-dots/shell/issues/1019) |
| Estado | Painel de energia em desktop sem bateria entra em laço | FR-011 | [omarchy #8536](https://github.com/omacom/omarchy/issues/8536) |
| Estado | Bluetooth não pareia aparelho com código (sem agente) | FR-066 (parear fica no SYSTEM) | [omarchy #8485](https://github.com/omacom/omarchy/issues/8485) |
| Mídia | O bloco pula pra outro player quando um app qualquer emite evento | FR-044 | [end-4 #3099](https://github.com/end-4/dots-hyprland/issues/3099), [caelestia #1351](https://github.com/caelestia-dots/shell/issues/1351) |
| Mídia | Posição consultada em laço, em dobro | FR-047 | [end-4 #3569](https://github.com/end-4/dots-hyprland/issues/3569) |
| Mídia | Progresso volta a zero depois do seek | FR-045 | [caelestia #1485](https://github.com/caelestia-dots/shell/issues/1485), [noctalia #3724](https://github.com/noctalia-dev/noctalia/issues/3724) |
| Mídia | Capa cinza com URL repetida, `file://` apagado, capa achatada | FR-046 | [dux #4418](https://github.com/duxlabs-dev/dux-shell/issues/4418), [noctalia #5533](https://github.com/noctalia-dev/noctalia/issues/5533), [noctalia #5552](https://github.com/noctalia-dev/noctalia/issues/5552) |
| Mídia | Artista que chega depois do título nunca aparece | FR-042 | [Players.qml (Caelestia)](https://github.com/caelestia-dots/shell/blob/main/services/Players.qml) |
| Mídia | Navegador parado aparece como "Unknown"; Firefox não pausa | FR-042, smoke com Firefox e Chromium | [Ambxst #248](https://github.com/Axenide/Ambxst/issues/248), [dux #3795](https://github.com/duxlabs-dev/dux-shell/issues/3795) |
| Clima | Open-Meteo devolve 403 pro User-Agent do curl | FR-056 | [weather/Panel.qml (Omarchy)](https://github.com/omacom/omarchy/blob/quattro/shell/plugins/panels/weather/Panel.qml) |
| Clima | −0° na barra | FR-049 | [end-4 #3091](https://github.com/end-4/dots-hyprland/issues/3091) |
| Clima | A cidade digitada é apagada por outras interações ou ignorada | FR-051, SC-006 | [dux #4107](https://github.com/duxlabs-dev/dux-shell/issues/4107), [noctalia #4003](https://github.com/noctalia-dev/noctalia/issues/4003), [caelestia #1048](https://github.com/caelestia-dots/shell/issues/1048) |
| Clima | Configuração que não salva; painel "Undefined" | FR-051, FR-072 | [Ambxst #167](https://github.com/Axenide/Ambxst/issues/167), [caelestia #1559](https://github.com/caelestia-dots/shell/issues/1559) |
| Geral | Memória que cresce ao abrir e fechar painéis | FR-073, SC-011 | [serpantinum #505](https://github.com/ilyamiro/serpantinum/issues/505) |

## Princípios

- **II (sistema visual).** Bandeja e mídia só leem o que os apps publicam no D-Bus e mandam os comandos que
  eles oferecem. Os ícones e as janelinhas de estado leem e mudam som, rede, Bluetooth e energia em tempo de
  execução, pelos serviços da 019, como o princípio II permite desde a 2.2.0; nada é instalado e nenhum
  arquivo do sistema ou config pessoal é editado. As teclas de mídia continuam na config da pessoa.
- **II e os pedidos de rede do clima.** A constituição não tem regra própria sobre o shell fazer pedidos de
  rede. O clima é da experiência (o dono pediu, a barra mostra), e não é um serviço instalado no sistema: são
  pedidos HTTPS feitos pelo próprio shell, desligáveis (Weather: Off). Há precedente: o aviso de versão nova
  (014/015) já consulta a rede, com Check automatically pra desligar. "Segredos" não se aplica (o Open-Meteo
  não tem chave). **Não há conflito**, mas a constituição também não diz nada sobre privacidade de pedidos
  de rede; esta spec fixa a regra pra ela (FR-056 e FR-057).
- **III (padrões e arquivos da pessoa).** O produto só decide pela pessoa na primeira vez (onde fica cada
  widget, o estado inicial de cada app da bandeja). Depois disso, vale o que ela escolheu, e nenhum update
  mexe nisso (FR-074).
- **Adaptador.** Nada desta spec chama `hyprctl` nem fala com o compositor direto. O layout do teclado e o
  bloqueio de tela chegam pelos serviços e pela fachada `Compositor` que já existem.
- **Fixtures.** Os serviços aceitam fixture (domínios `tray`, `media`, `weather` e `status`), pra os
  screenshots saírem determinísticos.
- **IV (evidência).** Tudo se prova no lab, com um app de bandeja de teste, um player falso, um servidor de
  clima falso e os simuladores de estado que a check-019 já usa (ver "Como o lab simula").

## User Scenarios & Testing *(mandatory)*

### Como o lab simula

Nenhum app real nem a internet são precisos pra provar a spec. Os programas de teste são só do lab (repo
privado), rodam dentro da VM e não viram dependência do produto.

- **`sni-test`** (python3 no D-Bus da sessão): publica um ou mais itens de bandeja. Parâmetros: nome do
  ícone do tema, ícone em pixmap, ícone quebrado; status (passive, active, attention); menu (nenhum, curto,
  longo com 40 linhas, com submenu, com caixas de marcar, que demora N s, que nunca responde); `onlyMenu`;
  quantos itens; sair depois de N s; registrar uma vez só ou registrar de novo quando o vigia da bandeja
  volta (os dois jeitos que os apps reais têm, dux #4151). Cada clique recebido (Activate,
  SecondaryActivate, Scroll, a linha do menu escolhida) vai pra um log, que é a evidência de que o clique
  chegou no app.
- **`mpris-fake`** (python3): publica um ou mais players `org.mpris.MediaPlayer2.yorhafake.*`, com título,
  artista, capa (arquivo local), duração e o que ele aceita (`CanGoNext` etc.). Recebe PlayPause, Next,
  Previous, Seek e Raise, muda o próprio estado e anota no log. O `playerctl`, instalado só na imagem do lab,
  confere o estado de fora (`playerctl -p yorhafake status`). Modos das armadilhas: artista que chega 500 ms
  depois do título; troca de faixa com a mesma URL de capa e outra imagem no arquivo; capa `file://`
  apagada; capa não quadrada; parado e sem título; um segundo player que só emite eventos sem tocar.
- **`weather-fake`** (python3, `http.server` local na VM): responde como o Open-Meteo, com JSON pronto
  (previsão por código WMO, dia e noite, °C e °F; busca de cidade com 0, 1 e 8 resultados). Modos: normal,
  lento (20 s), erro 500, fora do ar. Anota cada pedido (caminho, parâmetros, User-Agent) num log: é a prova
  de quais dados saíram e de quantos pedidos houve. O shell aponta pra ele por variáveis só de teste
  (`YORHA_WEATHER_URL` e `YORHA_GEOCODING_URL`); sem elas, valem os hosts reais.
- **Estado:** os mesmos meios da check-019 pra Sound, Network, Bluetooth e Power (saída de áudio nula,
  rede e aparelhos simulados, bateria simulada), mais o perfil sem bateria e sem adaptador Bluetooth (FR-011).
- **Smoke com apps reais** (só na imagem do lab): Firefox e Chromium tocando um arquivo local de áudio na
  saída nula: o bloco mostra a faixa, pausa pelo botão e some quando a aba para e fica sem título (Ambxst
  #248, dux #3795). Opcional: `mpv` com o plugin MPRIS, e `nm-applet --indicator` como app de bandeja real no
  teste de reiniciar o shell (FR-025).
- **Dois monitores:** o perfil de duas telas da 018, com a segunda em x ≠ 0 (FR-017, FR-028).

Toda rodada abre com `lab/perf begin` e fecha com `lab/perf end --result …`, nos perfis 1080 e hidpi. As
evidências saem de uma `check-021` nova, no padrão das outras (PASS/FAIL, pasta com `summary.txt`).

### User Story 1 - A barra nova (Priority: P1)

A barra fica com as abas e o título à esquerda, a data, a hora e o clima no meio da tela, e à direita a
música, UPDATE, LOG, a bandeja e os ícones de estado. Não há mais CPU nem RAM. O bloco do meio não se mexe,
aconteça o que acontecer dos lados.

**Why this priority**: É o pedido do dono e a base das outras histórias: tudo entra nos lugares que ela
define.

**Independent Test**: Com fixture (`hud-default` mais título longo, 12 itens de bandeja, música e estado), o
`hud dump` mostra os três blocos nas posições certas, o do centro no meio da tela, nenhuma caixa se sobrepõe
e não há leitura de CPU ou RAM.

**Acceptance Scenarios**:

1. **Given** a barra em 1920, 2048 lógicos e 2560, **When** desenha, **Then** o centro do bloco do meio fica
   no centro da tela (± 1 px físico). **Evidência:** `hud dump` (`layout.center`) nos três tamanhos.
2. **Given** a barra, **When** muda o título (curto, longo), o número de áreas, de ícones (0 a 12), a gaveta
   (fechada, aberta), a música (com, sem, texto longo) e o segundo do relógio, **Then** a caixa do bloco do
   meio fica igual, ao pixel. **Evidência:** `hud dump` em cada caso.
3. **Given** um título longo, **When** falta espaço à esquerda, **Then** o título encolhe com reticências e
   nunca encosta no bloco do meio. **Evidência:** `hud dump` (caixas) e screenshot.
4. **Given** Window title em Off, **When** troco, **Then** o título some e as abas ficam sozinhas à
   esquerda. **Evidência:** `hud dump`.
5. **Given** a barra com o padrão de fábrica, **When** desenha, **Then** não existe leitura de CPU, RAM, VOL
   nem BAT; volume e bateria aparecem como ícones de estado. **Evidência:** `hud dump` (sem `readings`) e
   screenshot.
6. **Given** a direita cheia em 1920 e a gaveta aberta com 12 ícones, **When** falta espaço, **Then** o
   texto da música encolhe até o mínimo e a gaveta mostra só os ícones que cabem; o `widthFit` não entra.
   **Evidência:** `hud dump` (largura da música, ícones da gaveta à vista, `widthFit` = 1).

---

### User Story 2 - Ver e usar um ícone da bandeja (Priority: P1)

Com o Discord ou a Steam em segundo plano, o ícone deles aparece na bandeja, em tinta. Clique esquerdo abre o
app. Clique direito abre o menu do app numa janelinha, logo abaixo do ícone.

**Why this priority**: Sem bandeja, quem fecha a janela do Discord ou da Steam perde o app de vista. Era a
maior falta da migração do Serpantinum.

**Independent Test**: O `sni-test` com um menu curto e o item fixado: o ícone aparece, o clique chega no log
dele e a linha escolhida no menu também.

**Acceptance Scenarios**:

1. **Given** o shell no ar, **When** o `sni-test` sobe um item ativo, **Then** em até 1 s ele aparece na
   gaveta (o estado padrão de um app novo) e, fixado, na barra. **Evidência:** `hud dump` (a lista `tray`,
   com estado e caixa) e screenshot nos dois perfis.
2. **Given** o ícone à vista, **When** clico com o esquerdo, **Then** o `sni-test` anota `Activate`.
   **Evidência:** o log do `sni-test`.
3. **Given** o ícone, **When** clico com o direito, **Then** o menu do app abre na janelinha (sem faixa de
   título), embaixo do ícone, com as linhas, os separadores e as caixas de marcar que o app mandou, sem sair
   da tela. **Evidência:** screenshot e `hud dump` (janelinha aberta, linhas).
4. **Given** o menu aberto, **When** escolho uma linha (clique ou ↑↓ e Enter), **Then** o app recebe a
   escolha e o menu fecha. Esc ou clique fora fecha sem escolher. **Evidência:** log do `sni-test`.
5. **Given** o ícone, **When** clico com o botão do meio, **Then** o app recebe `SecondaryActivate`; **When**
   giro a roda em cima, **Then** recebe `Scroll`. **Evidência:** log do `sni-test`.
6. **Given** o ícone, **When** paro o mouse em cima, **Then** depois de meio segundo aparece uma dica com o
   nome do app e o texto que ele mandou. **Evidência:** screenshot.
7. **Given** o item que só tem menu (`onlyMenu`), **When** clico com o esquerdo, **Then** abre o menu.
   **Evidência:** screenshot.

---

### User Story 3 - A gaveta da bandeja e a setinha (Priority: P1)

Cada app da bandeja é fixado (sempre à vista), gaveta (o padrão) ou oculto. A barra mostra os fixados e uma
setinha. Passar o mouse na setinha abre a gaveta ali mesmo, e ela recolhe quando o mouse sai. Clicar na
setinha abre a janelinha TRAY, onde a pessoa escolhe o estado de cada app.

**Why this priority**: Um app novo nasce na gaveta; sem ela, ele ficaria inalcançável. Substitui o `+N`.

**Independent Test**: Com o `sni-test` subindo 5 itens, 2 fixados: a barra mostra a setinha e 2 ícones; o
hover revela os outros 3 no lugar; a TRAY muda um app de estado e a barra acompanha na hora.

**Acceptance Scenarios**:

1. **Given** 2 apps fixados e 3 na gaveta, **When** a barra desenha, **Then** mostra a setinha `◂` e os 2
   fixados. **Evidência:** `hud dump` (`tray.pinned`, `tray.drawer`, `tray.drawerOpen` = falso).
2. **Given** a setinha, **When** paro o mouse nela, **Then** a gaveta abre pra esquerda em ≈ 200 ms, os
   ícones entrando um a um, a setinha vira `▸`, e o que está à esquerda (LOG, UPDATE, música) é empurrado;
   o bloco do meio não se mexe. **Evidência:** `hud dump` antes, durante e depois, e screenshot.
3. **Given** a gaveta aberta, **When** o mouse sai da setinha e da gaveta, **Then** ela recolhe em ≈ 135 ms.
   Com o menu de um ícone da gaveta aberto, ela não recolhe. **Evidência:** `hud dump` com tempos.
4. **Given** a setinha, **When** clico nela, **Then** abre a janelinha TRAY, com cada app (os da bandeja
   agora e os ocultos) e o valor `◂ Pinned ▸` / `Drawer` / `Hidden`; mudar o valor muda a barra na hora.
   **Evidência:** screenshot e `hud dump` antes e depois.
5. **Given** um app oculto, **When** reinicio o shell, **Then** ele continua oculto; um app fixado continua
   fixado. **Evidência:** `hud dump` depois do restart.
6. **Given** a TRAY aberta, **When** escolho um app e aperto Enter, **Then** ele é ativado; **When** clico
   com o direito na linha, **Then** abre o menu dele. **Evidência:** log do `sni-test`.
7. **Given** a TRAY com 12 apps, **When** desço até o fim, **Then** a lista cabe na área e rola por linha
   inteira, também pela roda. **Evidência:** screenshot e `hud dump` no fim da lista.

---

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

---

### User Story 5 - Ver o clima no centro (Priority: P1)

Ao lado da hora, um ícone em tinta e a temperatura: "☁ 23°C". A pessoa escolhe a cidade uma vez em SYSTEM ›
Top bar › City, digitando o nome e escolhendo na lista. Dali em diante, o clima se atualiza sozinho a cada 15
minutos.

**Why this priority**: É parte do pedido do dono ("no meio fica hora e clima"), e o Serpantinum tinha.

**Independent Test**: Com o `weather-fake`, escolher a cidade mostra o ícone e a temperatura certos; o log
do servidor mostra só as coordenadas nos pedidos.

**Acceptance Scenarios**:

1. **Given** nenhuma cidade escolhida, **When** o shell sobe, **Then** o lugar do clima mostra só um traço, e
   o `weather-fake` não recebe nenhum pedido. **Evidência:** `hud dump` (`weather.state` = `no-location`) e
   o log do servidor vazio.
2. **Given** o traço, **When** clico nele, **Then** o menu abre em SYSTEM › Top bar com o cursor na linha
   City. **Evidência:** `settings dump` e screenshot.
3. **Given** a linha City, **When** digito "Porto Alegre" e confirmo, **Then** aparece a lista de resultados
   (nome, região, país), que cabe na área e rola por linha inteira; escolho um. **Evidência:** screenshot e o
   log do servidor (um pedido de busca, só com o nome).
4. **Given** a cidade escolhida, **When** a previsão chega, **Then** o ícone e a temperatura aparecem em até
   2 s, e o pedido leva só latitude, longitude, as variáveis e a unidade. **Evidência:** `hud dump` e o log do
   servidor.
5. **Given** o `weather-fake` respondendo cada um dos 8 grupos de código WMO, de dia e de noite, **When** o
   shell atualiza, **Then** o ícone é o da tabela de "O clima". **Evidência:** um screenshot por forma e o
   `hud dump` (`weather.icon`).
6. **Given** Units em °F, **When** troco, **Then** a temperatura passa a °F (um pedido novo, com a unidade).
   **Evidência:** `hud dump` e log do servidor.
7. **Given** o clima no ar, **When** passam 15 min (intervalo de teste), **Then** sai exatamente um pedido
   novo. **Evidência:** log do servidor (contagem e horários).
8. **Given** Weather em Off, **When** troco, **Then** o clima some, o bloco do meio fica só com a data e a
   hora (centralizado de novo), e nenhum pedido sai. **Evidência:** `hud dump` e log do servidor.

---

### User Story 6 - Ícones de estado (Priority: P1)

No canto direito, em tinta: o layout do teclado (só com mais de um), rede, Bluetooth, som e bateria com o
número. Cada ícone muda com o estado (nível do Wi-Fi, mudo, carregando, bateria baixa). A roda em cima do som
muda o volume; o clique direito silencia. O clique abre a janelinha daquele ícone (US7); enquanto a US7 não
existir, abre a categoria dele no SYSTEM.

**Why this priority**: Volume e bateria saem da barra como leituras; sem os ícones, a pessoa perderia essa
informação.

**Independent Test**: Com fixture `status` (Wi-Fi nível 2, Bluetooth com 1 aparelho, volume 64, bateria 87
descarregando), os ícones aparecem na ordem certa com os estados certos; a roda no som muda o volume que o
serviço de som lê.

**Acceptance Scenarios**:

1. **Given** a fixture `status`, **When** a barra desenha, **Then** os ícones aparecem na ordem layout, rede,
   Bluetooth, som, bateria, em tinta, com `87` ao lado da bateria. **Evidência:** `hud dump` (`status`, por
   ícone: tipo, estado, caixa) e screenshot.
2. **Given** cada estado da tabela da FR-010 (Wi-Fi 0–3, desligado, avião, cabo; Bluetooth desligado,
   ligado, conectado; volume 0, baixo, médio, alto, mudo; bateria nos 4 níveis, carregando e ≤ 15%), **When**
   o serviço muda, **Then** o glifo muda em até 1 s. **Evidência:** um screenshot por estado e `hud dump`.
3. **Given** o ícone de som, **When** giro a roda pra cima um entalhe, **Then** o volume sobe 5; **When**
   clico com o direito, **Then** o mudo liga e o ícone vira o mudo. **Evidência:** o volume lido no lab
   (como na check-019) e `hud dump`.
4. **Given** uma máquina sem bateria e sem adaptador Bluetooth, **When** a barra desenha, **Then** esses dois
   ícones não existem e não ocupam espaço. **Evidência:** `hud dump` no perfil sem bateria.
5. **Given** um único layout de teclado, **When** a barra desenha, **Then** o `US` não aparece; com dois, ele
   aparece e muda quando o layout muda. **Evidência:** `hud dump`.
6. **Given** um ícone, **When** paro o mouse 500 ms, **Then** a dica diz o estado em texto (`Wi-Fi · <rede>`,
   `Volume 64%`, `Battery 87% · 3 h 12 min`). **Evidência:** screenshot.

---

### User Story 7 - Janelinhas de som, rede, Bluetooth e energia (Priority: P2)

Clicar num ícone de estado abre a janelinha dele, com a animação do menu e sem escurecer a tela: SOUND
(volume, saída, mudo, microfone), NETWORK (Wi-Fi, avião, redes por perto, senha na própria janelinha),
BLUETOOTH (ligar, aparelhos, conectar) e POWER (bateria, perfil, Never sleep, brilho, luz noturna). Clicar
noutro ícone, ou Tab, troca de janelinha como se troca de aba no menu.

**Why this priority**: É o pedido do dono de 02.12, mas o SYSTEM já faz tudo isso; as janelinhas são o
atalho do dia a dia.

**Independent Test**: Com os simuladores da check-019, cada janelinha abre embaixo do seu ícone, mostra o
estado atual e muda o sistema pelos mesmos serviços do SYSTEM.

**Acceptance Scenarios**:

1. **Given** nenhuma janelinha aberta, **When** clico no ícone de som, **Then** a SOUND abre embaixo dele com
   a grade, os triângulos e a montagem, e o fundo fora do cartão não muda de cor. **Evidência:** sequência de
   screenshots (`lab/burst`) e comparação de pixels fora do cartão antes e depois.
2. **Given** a SOUND aberta, **When** arrasto o medidor de volume ou uso ←→ na linha, **Then** o volume muda
   de 5 em 5 e o ícone acompanha; **When** giro a roda dentro da janelinha, **Then** só a lista rola, o
   volume não muda (omarchy #17105). **Evidência:** volume lido no lab e `hud dump`.
3. **Given** a SOUND aberta, **When** clico no ícone de rede (ou aperto Tab), **Then** a moldura desliza até
   ele e a NETWORK entra, sem triângulos. **Evidência:** `lab/burst` e `hud dump` (`popup.kind`).
4. **Given** a NETWORK, **When** escolho uma rede com senha, **Then** a linha vira um campo de senha (pontos,
   sem som), Enter conecta (o anel durante a espera) e o resumo e o ícone mudam. **Evidência:** screenshot e
   o estado da rede no simulador.
5. **Given** a BLUETOOTH, **When** clico num aparelho pareado, **Then** ele conecta ou desconecta (anel
   durante a espera); `Pair a device ▸` abre SYSTEM › Bluetooth. **Evidência:** simulador e screenshot.
6. **Given** a POWER, **When** mudo Profile, Never sleep, Brightness ou Night light, **Then** o efeito é o
   mesmo da linha equivalente do SYSTEM. **Evidência:** o que a check-019 já lê pra cada linha.
7. **Given** qualquer janelinha aberta, **When** aperto Esc, clico fora (também noutra tela) ou clico no mesmo
   ícone, **Then** ela fecha com os triângulos, e o clique fora não passa pro app de baixo. **Evidência:**
   `hud dump` e log do app de teste embaixo (nenhum clique recebido).
8. **Given** Reduce motion, **When** abro, troco e fecho, **Then** tudo acontece na hora. **Evidência:**
   `lab/burst`.

---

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

---

### User Story 9 - Janelinhas da data, do LOG e do UPDATE (Priority: P3, pode ser cortada em partes)

Clique no relógio ou no clima abre a DATE, centrada: a data com o dia da semana, a grade do mês (segunda
primeiro, hoje num quadrado de tinta) e a previsão de hoje e dos próximos 3 dias. Clique no `LOG 3` abre a
LOG: as últimas transmissões, Do not disturb e `Open LOG ▸`. Clique no selo UPDATE abre a UPDATE: a versão
nova, o resumo das notas e `Update now ▸`.

**Why this priority**: Hoje o LOG e o UPDATE já abrem o menu inteiro, e o essencial do clima já está na
barra. As três são conforto, e cada uma pode ser cortada sozinha.

**Independent Test**: Com fixture, cada uma abre do seu gatilho, cabe na tela e mostra os dados da fixture.

**Acceptance Scenarios**:

1. **Given** o clima no ar, **When** clico no relógio ou no clima, **Then** a DATE abre centrada na tela,
   com o mês e a previsão de 4 dias. **Evidência:** screenshot nos dois perfis e `hud dump`.
2. **Given** a DATE, **When** o dado do clima está velho (FR-053), **Then** ela diz há quanto tempo é; sem
   cidade, a parte da previsão vira a linha `Set your city ▸`. **Evidência:** screenshot.
3. **Given** 4 transmissões, 3 não lidas, **When** clico no LOG, **Then** a LOG mostra as 4 com a marca nas
   3; Do not disturb ligado vira `DND 3` na barra. **Evidência:** screenshot e `hud dump`.
4. **Given** uma versão nova, **When** clico no selo, **Then** a UPDATE mostra a versão atual e a nova, e
   `Update now ▸` faz o mesmo que a ação de hoje no menu. **Evidência:** screenshot e o estado do update
   na fixture.

---

### User Story 10 - Ajustes da barra (Priority: P3)

Em SYSTEM, uma categoria nova, Top bar, junta tudo da barra: a altura e o contraste (que saem de
Appearance), o título da janela, onde fica cada widget (Bar / Drawer / Off), a bandeja e os apps dela, o
estilo dos ícones e da capa, como a janelinha abre e anima, e o clima. Cada alternativa de desenho é uma
opção trocada na hora, com a recomendada como padrão.

**Why this priority**: Os padrões já servem; as opções são pra quem quer outra coisa. A linha City é a
exceção: sem ela o clima não aparece, e ela é coberta pela US5.

**Independent Test**: Cada opção muda a barra na hora (screenshot antes e depois) e volta ao padrão com
`settings reset`.

**Acceptance Scenarios**:

1. **Given** Tray icons em Ink, **When** troco pra Original color, **Then** os ícones da bandeja ficam nas
   cores do app, sem reiniciar. **Evidência:** dois screenshots e a fração de pixels coloridos
   (`color_share`).
2. **Given** Now playing em Bar, **When** troco pra Drawer, **Then** o widget sai da barra e aparece na
   gaveta, depois dos ícones de app, abrindo a MEDIA dali. **Evidência:** `hud dump`.
3. **Given** Bluetooth em Bar, **When** troco pra Off, **Then** o ícone some. **Evidência:** `hud dump`.
4. **Given** Tray em Off, **When** um app sobe item, **Then** nada aparece na barra, nem a setinha.
   **Evidência:** `hud dump`.
5. **Given** Popup animation em Triangles: Half, **When** troco pra Menu size, **Then** a próxima janelinha
   abre com os triângulos do tamanho do menu. **Evidência:** `lab/burst`.
6. **Given** a categoria Top bar, **When** chego no fim dela, **Then** a linha de ajuda diz "Weather data by
   Open-Meteo.com (CC BY 4.0)." **Evidência:** screenshot.

---

### Edge Cases

**Layout**
- **Tela estreita** (1366, ou Interface scale 125% em 1920): o centro continua no meio; a esquerda fica só com
  as abas (o título some antes de encostar); à direita, o texto da música encolhe até o mínimo; o `widthFit`
  entra só depois disso.
- **Muitas áreas** (10 abas ≈ 750 px): em 1920 as abas sozinhas enchem a metade esquerda; o título some. Se
  as abas não couberem nem assim, entra o `widthFit`.
- **O relógio muda de largura** a cada segundo (fonte proporcional): a caixa do relógio tem largura fixa (a do
  texto mais largo possível), pra o bloco do meio não tremer.
- **Gaveta aberta e cheia em tela estreita:** a música encolhe até o mínimo, e a gaveta mostra só os ícones
  que cabem; os outros ficam na TRAY. A gaveta nunca aciona o `widthFit`.
- **Duas telas:** cada barra faz a conta com a largura dela. O clima é um pedido só, pras duas. Só uma
  janelinha existe por vez, em todas as telas juntas.

**Ícones de estado**
- **Sem bateria, sem adaptador Bluetooth:** o ícone não existe (FR-011), e a janelinha dele não abre por
  atalho.
- **Volume acima de 100%** (o serviço permite): o ícone mostra 3 barras, a dica diz o número real.
- **Roda rápida no som:** cada entalhe é um passo de 5, limitado de 0 a 100 (ou ao máximo que o SYSTEM
  permite); o touchpad acumula até um entalhe.
- **Serviço de estado que não responde:** o ícone fica no último estado e ganha o tom apagado; a janelinha
  mostra o anel e depois "No answer from the system."; a barra não trava.
- **Rede com portal cativo ou sem internet:** o ícone mostra a rede e a dica diz "No internet"; o login no
  portal fica com o navegador.
- **Etiquetas de estado** (`■ AWAKE` com Never sleep, `■ NIGHT` com Night light ligada): ficam logo antes dos
  ícones de estado, só quando ligadas.

**A janelinha**
- **Janelinha aberta e a tela bloqueia:** fecha antes de o bloqueio aparecer (omarchy #11234).
- **Shell morto com uma janelinha aberta:** nada fica por cima, e o mouse volta a funcionar em todas as telas
  (omarchy #11061, #13382).
- **Conteúdo que cresce depois de aberta** (lista de redes chegando): a altura cresce até o teto da área e
  depois a lista rola por linha inteira; a janelinha nunca passa da borda de baixo.
- **Abrir por atalho** (os atalhos ficam pro plano): abre no monitor focado e recebe o teclado.
- **Hover em vez de clique** (Open on: Hover): abre depois de 250 ms parado e fecha 500 ms depois de o mouse
  sair do ícone e da janelinha.

**Bandeja**
- **Nenhum item:** a bandeja não ocupa espaço nenhum (nem a setinha, nem margem).
- **Só apps fixados, gaveta vazia:** a setinha continua, pra abrir a TRAY.
- **App que some** com o menu ou a dica abertos: o menu ou a dica fecham, o ícone sai, nenhum erro de QML.
- **App que volta** (reinicia): o ícone volta no mesmo lugar e no mesmo estado (fixado, gaveta, oculto).
- **App que registrou antes do shell subir**, ou shell reiniciado (`yorha shell restart`) com apps já
  abertos: o ícone só volta se o app registrar de novo quando o vigia da bandeja reaparece. Não tem conserto
  do lado do shell (dux #4151, end-4 #2000). O limite e o resultado do teste ficam na FR-025.
- **Tooltip que muda a cada segundo:** a barra não redesenha; o texto só é lido quando o mouse para no ícone
  (FR-031).
- **Ícone que não carrega:** o quadrado do jogo com a inicial do app, como o `AppIcon` faz com `fallback`.
- **NeedsAttention na gaveta fechada:** a setinha ganha a marca de alerta (FR-030).
- **Passive:** escondido, como manda o padrão SNI (caelestia #1964).
- **Menu longo** (40 linhas): cabe entre a barra e a borda de baixo e rola por linha inteira (teclado e
  roda), nunca corta uma linha pela metade.
- **Submenu:** abre ao lado, do lado que couber, como uma segunda janela de escolha; ← volta.
- **Menu que demora:** o anel `Loading_Circle` no lugar das linhas até chegarem.
- **Menu que nunca responde:** depois de 3 s, "No answer from the app.", e fecha com Esc. O relógio continua.
- **Item sem menu** (`hasMenu` falso): clique direito não faz nada.
- **Outro vigia da bandeja já no ar** (Waybar ou outro shell junto, no caminho "lado a lado"): os ícones
  aparecem nos dois; nada quebra.
- **Apps antigos XEmbed** (Wine): não aparecem; quem quiser usa um tradutor como o `snixembed`, por conta
  própria (caelestia #767).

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

**Clima**
- **Sem cidade:** um traço, nenhum pedido; clique leva à linha City.
- **Busca sem resultado:** a lista diz "No city found." e a linha continua como estava.
- **Sem rede ou serviço fora do ar:** fica o último valor (guardado também pra próxima partida). Tentativas
  com espera crescente (1, 2, 4, 8 min, até os 15 de sempre). O log ganha um aviso só na primeira falha e uma
  linha quando volta.
- **Dado velho:** depois de 1 h sem atualizar, a temperatura vai pra `ink2` e um quadradinho vazado fica no
  lugar do ícone; a dica diz "Updated 2 h ago". Sem valor guardado e sem rede: um traço, e a dica diz "No
  weather data yet."
- **Resposta estranha** (JSON quebrado, campo faltando, temperatura fora de −90 a 60 °C): conta como falha.
- **Servidor lento:** o pedido desiste em 10 s; a barra nunca espera.
- **Fuso:** a hora da barra continua a do sistema.
- **−0,4 °C:** "0°C", nunca "−0°C" (end-4 #3091).
- **Outras opções mudam, o shell reinicia, `settings reset` de outras linhas:** a cidade continua a mesma
  (dux #4107, noctalia #4003, caelestia #1048).
- **Qualquer campo faltando:** um traço ou o estado de erro desenhado, nunca "undefined", "NaN" ou vazio
  (caelestia #1559).
- **"−12°C", "104°F":** a caixa do clima tem largura fixa pro mais largo.

## Requirements *(mandatory)*

### Functional Requirements

**Layout**

- **FR-001** A barra tem três blocos. Esquerda: as abas das áreas e o título da janela, alinhado à esquerda.
  Centro: a data, a hora e o clima. Direita, nesta ordem: o widget de música, UPDATE, LOG, a bandeja (a
  setinha e os ícones fixados; a gaveta abre entre a setinha e o LOG) e, no canto, os ícones de estado.
- **FR-002** O bloco do centro fica centralizado na tela (± 1 px físico) e nunca se move nem é coberto. A
  largura dele só muda quando muda o que ele tem (Weather On/Off, °C/°F), não com o valor: o relógio e o clima
  têm caixas de largura fixa.
- **FR-003** O relógio mantém o formato de hoje (`yyyy.MM.dd` e `HH:mm:ss`) e o estilo (hora mais pesada em
  Bar contrast High).
- **FR-004** Na esquerda, o título encolhe com reticências e some antes de chegar a menos de um vão (18 px)
  do bloco do centro. A opção Window title (On/Off, padrão On) esconde o título.
- **FR-005** Na direita, quando falta espaço (tela estreita ou gaveta aberta), o texto da música encolhe até
  o mínimo (proposta: 120 px de jogo); se ainda faltar com a gaveta aberta, a gaveta mostra só os ícones que
  cabem, e os outros ficam na TRAY. Nada mais cede sozinho: nenhum ícone muda de estado (fixado, gaveta) por
  causa da largura. O `widthFit` é o último recurso, só com a gaveta fechada, e encolhe os lados sem tirar o
  centro do meio.
- **FR-006** Tamanhos em px de jogo × `s`; linhas finas por `Tokens.vline`; quadrados, ícones e glifos
  alinhados à grade de pixels físicos em 1,25 (sem rebarba de meio pixel). Cores pelas funções da barra
  (`ink(role)`, tom do papel de parede, Bar contrast High com a placa por trás).
- **FR-007** O `hud dump` ganha `layout` (as caixas dos três blocos e o `widthFit`), `status` (por ícone:
  tipo, estado, caixa), `tray` (por item: `id`, `title`, `status`, estado fixado/gaveta/oculto, como o ícone
  foi desenhado, caixa; e `drawerOpen`), `popup` (qual janelinha está aberta, `kind`, caixa, fase da
  animação), `media` (player, título, artista, estado, caixa, se o relógio da posição roda, a posição quando
  a MEDIA está aberta) e `weather` (estado: `off`, `no-location`, `ok`, `stale`, `no-data`; ícone,
  temperatura, unidade, cidade, hora da última atualização, caixa). As caixas de texto entram em `texts`, pros
  testes de contraste.
- **FR-008** A barra não mostra uso do sistema. As leituras CPU, RAM, VOL e BAT saem; volume e bateria viram
  ícones de estado (FR-009). [NEEDS CLARIFICATION: CPU e RAM simplesmente saem, ou viram uma opção Meters
  (Off / Bar, padrão Off) e entram num cartão STATUS do menu, aba POWER? É proposta do coordenador, não
  confirmada (pergunta 2).]

**Ícones de estado**

- **FR-009** No canto direito, nesta ordem: layout do teclado (texto curto, `US`, só com mais de um layout),
  rede, Bluetooth, som e bateria (com o número, `87`, ou `87+` carregando, em algarismos tabulares). Glifos
  próprios em tinta, numa grade de 16 × 16, retos e com diagonais de 45° (ponto de partida: os desenhos do
  protótipo de 02.12). Nada de fonte de ícones de terceiros nem asset do jogo. Cada ícone ocupa 23 px + vão.
- **FR-010** Estados: rede (Wi-Fi em 4 níveis, as faixas não alcançadas a 28%; desligado com um traço
  diagonal; sem conexão; cabo; modo avião); Bluetooth (desligado a 28%, ligado, conectado com dois
  quadradinhos); som (0, até 33, até 66, acima; mudo com um X na cor `alert`); bateria (4 blocos por nível,
  carregando, e tudo em `alert` com 15% ou menos). O glifo muda em até 1 s depois do serviço.
- **FR-011** Um ícone cujo hardware não existe (bateria num desktop, Bluetooth sem adaptador) não existe na
  barra nem ocupa espaço, e a janelinha dele não abre (omarchy #8536).
- **FR-012** Interações: clique abre a janelinha do ícone (US7); até a US7 existir, abre a categoria dele no
  SYSTEM. A roda **em cima do ícone de som** muda o volume de 5 em 5 (1 entalhe = 1 passo); o clique direito
  no som liga e desliga o mudo. Parar o mouse 500 ms mostra uma dica de texto com o estado; a dica some ao
  abrir uma janelinha. Dentro de uma janelinha, a roda só rola listas, nunca muda um medidor (omarchy #17105).
- **FR-013** Visual do ícone: normal; hover (placa de repouso atrás, como a aba em hover); aberto (placa de
  tinta com o glifo claro e a haste até a régua, como a aba selecionada; a haste desce em 160 ms e sobe em
  120 ms).
- **FR-014** Os ícones leem dos serviços que a 019 criou pras categorias Sound, Network, Bluetooth e Power (o
  layout do teclado pela fachada `Compositor`), sem ler nada novo do sistema e sem laço próprio de
  consulta.
- **FR-015** Etiquetas de estado no estilo do selo, logo antes dos ícones e só quando ligadas: `■ AWAKE`
  (Never sleep) e `■ NIGHT` (Night light ligada agora). O `LOG N` vira `DND N` com Do not disturb, como hoje.

**A janelinha**

- **FR-016** Uma peça só, compartilhada por SOUND, NETWORK, BLUETOOTH, POWER, DATE, LOG, MEDIA, UPDATE, TRAY e
  os menus dos apps da bandeja (este sem faixa de título). Aparência da seção "A janelinha". Largura padrão
  560 px de jogo (≈ 392 px na tela); altura pelo conteúdo, até o teto entre a barra e a borda de baixo; lista
  que passa do teto rola por linha inteira, pelo teclado e pela roda (1 entalhe = 1 linha).
- **FR-017** Posição: 6 px abaixo da barra, centrada no ícone que abriu e empurrada pra dentro da tela (margem
  de 10 px), calculada nas coordenadas do monitor do clique, nunca nas globais (dux #4408). A DATE fica
  centrada na tela. Pelo clique, abre no monitor do ícone; por atalho, no monitor focado.
- **FR-018** Não escurece nada atrás. A animação de abrir e fechar é a do menu (seção "A janelinha"). Opções
  trocadas na hora, em SYSTEM › Top bar: Popup triangles (Half, 120 × 60 px de jogo, padrão / Menu size, 240 ×
  120), Popup pace (Proportional, padrão / Like the menu / Direct) e Open on (Click, padrão / Hover).
- **FR-019** Uma janelinha por vez, em todas as telas. Fecha com Esc, clique fora (em qualquer tela; o clique
  não passa pro app de baixo, igual ao menu), clique no mesmo ícone e antes do bloqueio de tela. Nunca fecha
  por tempo nem por perder o foco.
- **FR-020** Com uma aberta, clicar noutro gatilho ou apertar Tab / Shift+Tab (na ordem da barra, pulando o
  que não existe) faz a troca de aba do menu: conteúdo sai (133 ms), vazio (67 ms), a moldura desliza e muda
  de tamanho (150 ms, OutCubic), o conteúdo novo entra em cascata. A haste do ícone antigo sobe e a do novo
  desce.
- **FR-021** Teclado: ↑↓ movem a pipa (dá a volta), ←→ mudam o valor (medidor de 5 em 5), Enter ativa, Tab
  troca, Esc fecha. O mouse só move a seleção depois de se mexer. Aberta por atalho, a janelinha recebe o
  teclado; o foco nunca prende o ponteiro das outras telas.
- **FR-022** Com Reduce motion, abrir, trocar e fechar acontecem na hora; o texto da faixa não se digita.
- **FR-023** Depois de fechar, nenhuma superfície invisível fica por cima: o próximo clique chega no app de
  baixo, em qualquer tela. Matar o shell com uma janelinha aberta não deixa nada preso (omarchy #11061,
  #13382).
- **FR-024** As linhas das janelinhas de estado são as mesmas peças das linhas do SYSTEM, ligadas aos mesmos
  serviços; mexer numa muda a outra. O rodapé tem o atalho pra categoria (`SYSTEM › Sound ▸`), que abre o
  menu nela.

**Bandeja**

- **FR-025** A bandeja mostra os itens (`SystemTray.items`), cada um num quadrado de `trayIconSize` px de jogo
  × `s` (proposta: 24; o plano fecha na galeria), alinhado à faixa das abas. Itens Passive ficam escondidos
  (caelestia #1964). **Limite conhecido** (dux #4151, end-4 #2000, end-4 #1510): um app que registrou o
  ícone num vigia que já não existe só reaparece se registrar de novo quando o vigia volta. A `check-021`
  reinicia o shell com o `sni-test` nos dois modos e com o `nm-applet` no ar, e o resultado vira fato aqui
  antes do código. *Resultado: pendente, sondagem do plano.*
- **FR-026** Clique esquerdo chama `activate()` (ou abre o menu, se o item for `onlyMenu`); direito abre o
  menu; meio chama `secondaryActivate()`; a roda chama `scroll()`. Vale na barra e na gaveta aberta.
- **FR-027** O menu do app é desenhado pelo shell na janelinha (sem faixa de título, a janela de escolha da
  013): linhas, separadores, caixas de marcar e de rádio, linhas apagadas e submenus, a partir do
  `QsMenuOpener`. O menu nativo do Qt (`display()`) não é usado.
- **FR-028** O menu abre colado embaixo do ícone (FR-017), cabe entre a barra e a borda de baixo e rola por
  linha inteira. ↑↓ andam, Enter escolhe, → ou ← abre o submenu (do lado que couber), Esc e clique fora
  fecham.
- **FR-029** A ordem dos ícones é estável: pelo `id` do app, não pela ordem em que registraram. O Repeater da
  bandeja, da gaveta e da TRAY usa o `id` como chave, nunca o índice (Dux v2.0.0, #3386).
- **FR-030** NeedsAttention ganha uma marca na cor `alert` (proposta: um quadradinho embaixo do ícone), sem
  piscar. Um item com NeedsAttention na gaveta fechada marca a setinha; um oculto não marca nada.
- **FR-031** Parar o mouse 500 ms num ícone mostra a dica: `tooltipTitle` (ou `title`) e `tooltipDescription`
  em texto puro. O texto só é lido quando a dica abre; a barra não tem binding no tooltip (noctalia #5292).
- **FR-032** Nenhuma chamada ao app trava a barra. Menu que demora mostra o anel; sem resposta em 3 s, "No
  answer from the app.". O relógio continua andando.
- **FR-033** Ícone que não carrega cai no quadrado do jogo com a inicial do app; nenhum erro de QML.
- **FR-034** Os ícones da bandeja seguem a opção Tray icons: Ink (o shader duotone do `AppIcon`, padrão,
  decisão do dono de 02.12) ou Original color.

**A gaveta**

- **FR-035** Cada app da bandeja tem um estado: Pinned (sempre à vista), Drawer (padrão de um app novo) ou
  Hidden. O estado fica guardado pelo `id` na pasta de estado do produto e vale depois de reiniciar e de
  atualizar.
- **FR-036** A barra mostra a setinha (o triângulo dos valores, 11 × 16 px de jogo) e, à direita dela, os
  fixados. A setinha existe sempre que houver ao menos um item na bandeja.
- **FR-037** Parar o mouse na setinha (proposta: 150 ms) abre a gaveta ali mesmo, pra esquerda, em ≈ 200 ms,
  os ícones entrando um a um (33 ms de diferença) e empurrando o que está à esquerda; a setinha vira `▸`. A
  gaveta recolhe em ≈ 135 ms depois que o mouse sai da setinha e da gaveta (proposta: 300 ms de folga). Fica
  aberta enquanto o menu de um ícone dela estiver aberto. Com Reduce motion, abre e fecha na hora.
- **FR-038** Clique na setinha abre a janelinha TRAY (decisão do dono: "clicar na seta abre a lista de
  gerenciar"): todos os apps da bandeja agora e os ocultos, cada um com `◂ Pinned ▸` / `Drawer` / `Hidden`;
  mudar o valor muda a barra na hora. Enter numa linha ativa o app; clique direito (ou →) abre o menu dele.
  A lista cabe na área e rola por linha inteira. SYSTEM › Top bar › Tray apps mostra as mesmas linhas.
  Clique direito na setinha também abre a TRAY (proposta do coordenador, igual ao Omarchy).
- **FR-039** A gaveta não é automática: um app nunca muda de estado sozinho, nem por largura. Widgets em
  Drawer (FR-041) aparecem na gaveta depois dos ícones de app e abrem a janelinha deles dali.
- **FR-040** A gaveta aberta é a única coisa da direita que pode empurrar os vizinhos; ela nunca encosta no
  bloco do centro (FR-005).

**Widgets**

- **FR-041** As peças da direita são widgets com lugar escolhido em SYSTEM › Top bar: Now playing, Network,
  Bluetooth, Sound, Power e Keyboard layout, cada um com Bar (padrão) / Drawer / Off. UPDATE e LOG ficam
  sempre na barra. Confirmado pelo dono: a música se adiciona e remove (Bar / Off). Proposta do coordenador,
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

**Clima**

- **FR-049** Com Weather On e uma cidade escolhida, o bloco do centro mostra, depois da hora, o ícone da
  condição (8 formas próprias em tinta) e a temperatura atual arredondada, com a unidade ("23°C"). −0 é
  mostrado como 0 (end-4 #3091). A dica diz a cidade, a condição por extenso e a hora da última atualização.
- **FR-050** A previsão vem do Open-Meteo (`api.open-meteo.com/v1/forecast`), a cada 15 min, e logo depois de
  escolher a cidade, de trocar a unidade ou de ligar o Weather. Um pedido só por vez, pra todas as barras. Os
  dados da DATE (`daily=…`) vêm no mesmo pedido.
- **FR-051** SYSTEM › Top bar › City: a pessoa digita o nome; Enter busca no geocoding do Open-Meteo e mostra
  até 10 resultados (nome, região, país) numa lista que cabe na área e rola por linha inteira; a escolhida é
  guardada (nome, latitude, longitude, fuso) na pasta de estado do produto. Nada é buscado enquanto a pessoa
  digita. A cidade é intocável: só a própria linha City troca ou apaga; outras opções, `settings reset` de
  outra linha, um update e reiniciar o shell não mexem nela, e a busca nunca troca a escolha por um palpite
  (dux #4107, noctalia #4003, caelestia #1048). Uma escrita que falha aparece na linha, não some calada
  (Ambxst #167).
- **FR-052** Sem cidade, nenhum pedido sai; o lugar do clima mostra um traço, e o clique nele abre o menu em
  SYSTEM › Top bar com o cursor na linha City.
- **FR-053** Sem rede ou com o serviço fora do ar, fica o último valor (guardado também pra próxima partida).
  Tentativas com espera crescente (1, 2, 4, 8 min, depois a cada 15). Depois de 1 h sem atualizar, o valor
  ganha a marca de "velho". O log tem no máximo um aviso por sequência de falhas e uma linha quando volta.
  Pedido sem resposta em 10 s desiste. Resposta estranha conta como falha.
- **FR-054** Units: °C (padrão) ou °F; a unidade vai no pedido (`temperature_unit`), sem conversão no shell.
- **FR-055** Weather: On (padrão) ou Off. Off tira o clima da barra e não faz pedido nenhum.
- **FR-056** Privacidade: os únicos hosts que o clima contata são `api.open-meteo.com` e
  `geocoding-api.open-meteo.com` (mais `ipinfo.io`, só se Location: Automatic existir e estiver escolhido,
  pergunta 1). Os únicos dados enviados são as coordenadas, as variáveis e a unidade (ou o nome digitado, na
  busca). Nenhum identificador, telemetria ou cookie guardado. User-Agent próprio e genérico, só com o nome e
  a versão do produto (ex.: `YoRHa-Shell/0.2`): o Open-Meteo devolve 403 pro User-Agent padrão do curl.
- **FR-057** Os endereços só mudam por `YORHA_WEATHER_URL` e `YORHA_GEOCODING_URL`, variáveis só de teste.
  Nenhuma opção do SYSTEM troca o host.
- **FR-058** A atribuição do Open-Meteo (CC BY 4.0) entra no `CREDITS.md` e numa linha de ajuda no fim da
  categoria Top bar ("Weather data by Open-Meteo.com (CC BY 4.0).").
- **FR-059** [NEEDS CLARIFICATION, pergunta 1] Se o dono escolher a localização automática, entra Location
  (City / Automatic, padrão City), com o aviso dos dois custos na linha.

**Janelinhas da data, do LOG e do UPDATE (US9)**

- **FR-060** Clique no relógio ou no clima (com cidade) abre a DATE, centrada: faixa com a data e o dia da
  semana; a grade do mês atual (segunda primeiro, hoje num quadrado de tinta); régua; a previsão de hoje e
  dos próximos 3 dias (glifo, máxima, mínima), a condição por extenso e a sensação térmica de hoje; no
  rodapé, a cidade e "updated HH:mm". Sem cidade, a previsão vira a linha `Set your city ▸`. Navegar entre
  meses e eventos ficam pra feature do calendário (item 5 da fila). Se a parte da previsão for cortada, a
  DATE mostra só o mês; se a DATE inteira for cortada, o clique no relógio não faz nada.
- **FR-061** Clique no `LOG N` abre a LOG: as 4 últimas transmissões (app, título, hora), as não lidas
  marcadas; Do not disturb (`◂ OFF ▸`); `Open LOG ▸` abre o LOG inteiro no menu, como o clique de hoje.
- **FR-062** Clique no selo UPDATE abre a UPDATE: "You have X.", a versão nova, até 3 linhas das notas,
  `Update now ▸` (a mesma ação do menu de hoje, 014/015) e `Notes ▸`.

**Janelinhas de estado (US7)**

- **FR-063** Toda janelinha de estado tem o valor que resume na faixa (`64%`, `MUTE`, o nome da rede,
  `Cable`, `OFF`, `2 connected`, `87%`) e o rodapé pra categoria do SYSTEM.
- **FR-064** SOUND: Volume (medidor arrastável e número), Output (`◂ Speakers ▸`), Mute; régua; Microphone
  (medidor), Input, Mic mute. O volume por app fica de fora (ideia CS-25, do mixer).
- **FR-065** NETWORK: Wi-Fi (`◂ ON ▸`), Airplane mode, a legenda `NETWORKS N` com o anel enquanto procura, a
  lista das redes por perto (sinal, cadeado, `Connected` / `Saved` / `Open`), que rola por linha inteira;
  escolher uma rede com senha troca a linha por um campo de senha (pontos, sem som de digitação) com
  `Connect ▸`; Cable (só leitura). Wi-Fi Off apaga a lista ("Wi-Fi is off."). Redes que pedem mais do que
  senha (WPA-Enterprise) mandam pro SYSTEM › Network.
- **FR-066** BLUETOOTH: Bluetooth (`◂ ON ▸`), a legenda `DEVICES N` com os aparelhos pareados (nome, estado,
  bateria quando o aparelho informa); clicar conecta ou desconecta, com o anel na espera; `Pair a device ▸`
  abre SYSTEM › Bluetooth, que já pede o código (omarchy #8485).
- **FR-067** POWER: Battery (medidor e "87% · 3 h 12 min", só leitura; o tempo restante é novo), Profile
  (Power saver / Balanced / Performance), Never sleep, Brightness (medidor), Night light (Off / On /
  Schedule / Sunset to sunrise). As linhas que mexem em descanso e suspensão herdam os testes da 019.

**Ajustes, fixtures e limites**

- **FR-068** SYSTEM ganha a categoria Top bar, logo depois de Appearance, com: Top bar height e Bar contrast
  (as linhas de hoje, que saem de Appearance com as mesmas chaves, sem migração de valor), Window title
  (On/Off, padrão On), os widgets da FR-041 (Now playing, Network, Bluetooth, Sound, Power, Keyboard layout),
  Tray (On/Off, padrão On), Tray icons (Ink / Original color, padrão Ink), Tray apps (FR-038), Cover (Ink /
  Original color, padrão Ink), Open on, Popup triangles e Popup pace (FR-018), Weather (On/Off, padrão On),
  City (FR-051), Units (°C / °F, padrão °C) e a linha de ajuda do crédito (FR-058). Entram também Location
  (FR-059) e Meters (FR-008) se o dono aceitar.
- **FR-069** Os serviços de bandeja, mídia, clima e estado aceitam fixture (domínios `tray`, `media`,
  `weather` e `status`), nos dois perfis. Com fixture, nada é lido do D-Bus, nenhum comando sai pros apps ou
  pro sistema e nenhum pedido de rede sai.
- **FR-070** Nada desta spec chama `hyprctl` nem o compositor direto, instala pacote ou edita config da
  pessoa. Nenhuma dependência nova obrigatória (bandeja e mídia vêm no Quickshell 0.3.2; o estado vem dos
  serviços da 019; o pedido HTTPS usa o que o Qt ou o sistema base já têm).
- **FR-071** Sem som de digitação (também na senha do Wi-Fi e na linha City); o anel `Loading_Circle` é a
  única animação de carregar (busca de cidade, redes, aparelhos, menu que demora); texto cortado rola.
- **FR-072** Nenhum erro ou aviso de QML no `ui.log` em todos os cenários acima, incluindo app que some no
  meio, menu que não responde, serviço de estado parado e clima sem rede (fora o aviso único da FR-053,
  marcado `expected-warn`). Os estados vazio e de erro são desenhados; nenhum texto na tela é "undefined",
  "NaN", "null" ou vazio no lugar de um valor (caelestia #1559).
- **FR-073** Cada janelinha, a dica e a lista de cidades nascem num `LazyLoader`: só existem enquanto
  abertos e são destruídos ao fechar. As imagens (ícones, capas) usam um cache limitado (serpantinum #505).
- **FR-074** O produto decide pela pessoa só na primeira vez: o lugar inicial de cada widget e o estado
  inicial de cada app (Drawer) valem até ela mudar. Um update nunca reescreve o que ela escolheu (lugar dos
  widgets, estado dos apps, cidade, opções da Top bar).

### Key Entities

- **Bloco do centro:** relógio e clima, com caixa de largura fixa, centralizado na tela.
- **Ícone de estado:** tipo (layout, rede, Bluetooth, som, bateria), estado atual, se o hardware existe, a
  janelinha que abre e a categoria do SYSTEM correspondente.
- **Janelinha:** tipo, gatilho (ícone ou bloco), monitor, caixa, fase da animação, linhas.
- **Widget:** uma peça da direita com um lugar: Bar, Drawer ou Off.
- **Item da bandeja:** um app que publicou um StatusNotifierItem. Tem `id` (a chave do estado e da ordem),
  nome, ícone, status, dica, talvez um menu, e o estado Pinned / Drawer / Hidden.
- **Menu do app:** uma árvore de linhas (texto, ícone, separador, marcar, apagada, submenu) que o app manda
  por D-Bus e pode mudar enquanto aberto.
- **Player:** um app que publicou MPRIS. Tem nome, faixa (título, artista, álbum, capa, duração), estado e o
  que ele aceita.
- **Cidade:** nome, região, país, latitude, longitude e fuso, escolhida na busca.
- **Leitura do clima:** temperatura, unidade, código WMO, dia ou noite, hora da leitura e a previsão de 4
  dias. A última fica guardada.
- **Escolhas guardadas:** o estado de cada app da bandeja por `id`, o lugar de cada widget, a cidade, a
  última leitura do clima e as opções da Top bar, na pasta de estado do produto. A escolha do player na
  MEDIA não é guardada.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001** Em 1920×1080, 2048 lógicos (perfil hidpi) e 2560×1440, o centro do bloco do meio fica a ± 1 px
  físico do centro da tela, e a caixa dele é idêntica em todos os casos da US1 (título, áreas, 0 a 12 ícones,
  gaveta aberta e fechada, música, segundos).
- **SC-002** Nos três tamanhos, com 5 áreas, bateria, Bluetooth, dois layouts de teclado, música, UPDATE, LOG
  e 2 apps fixados de 12: com a gaveta fechada, nenhuma caixa do `hud dump` se sobrepõe, tudo aparece sem
  corte, `widthFit` = 1 e a música fica no máximo. Com a gaveta aberta, o número de ícones de gaveta à vista
  bate com a tabela de "O espaço" (± 1) e o `widthFit` continua 1. Nenhuma leitura de CPU ou RAM no dump.
- **SC-003** Um item de bandeja aparece e some em até 1 s depois de o app registrar ou sair (`hud dump` a
  cada 100 ms). Com 6 itens, um trocando ícone e status a cada segundo e outro trocando o tooltip a cada
  segundo: nenhum ícone muda de caixa e a barra não redesenha pelo tooltip (rajada do `lab/burst`).
  Reiniciando o shell com o `sni-test` nos dois modos e o `nm-applet`, o resultado de cada um fica
  registrado (FR-025).
- **SC-004** O menu do app abre em até 150 ms (até o papel; a montagem continua depois) quando o app responde
  na hora, e o anel aparece em até 150 ms quando não responde. Com um menu que nunca responde, o relógio
  continua mudando a cada segundo. Com duas telas, a segunda em x ≠ 0, o menu abre a 6 ± 2 px da barra e
  horizontalmente centrado no ícone ou encostado na margem daquela tela.
- **SC-005** Play/pause chega no player em até 300 ms, em 10 cliques seguidos sem falha. Com um player
  tocando e a MEDIA fechada, o CPU do shell sobe no máximo 1 ponto percentual em relação a sem player (média
  de 60 s, `lab/perf`). Com dois `mpris-fake`, o segundo emitindo eventos a cada 2 s por 1 min, o widget não
  sai do primeiro; depois de um seek, o progresso nos 3 s seguintes nunca fica antes do ponto pedido; nos
  modos de capa e de artista tarde, o `hud dump` e o screenshot mostram o esperado. Smoke com Firefox e
  Chromium: pausa pelo botão e some parado e sem título.
- **SC-006** Clima: com o `weather-fake`, o valor aparece em até 2 s depois de escolher a cidade; em 1 h,
  saem exatamente 4 pedidos de previsão; sem cidade ou com Weather Off, 0 pedidos em 30 min; o log do
  servidor nunca mostra outro dado além de coordenadas, variáveis e unidade (ou o nome, na busca), e o
  User-Agent é o do produto em todos. Depois de mudar 5 outras opções da Top bar, `settings reset` numa delas
  e reiniciar o shell duas vezes, a cidade é a mesma. Com −0,3, a barra mostra "0°C".
- **SC-007** Clima sem rede por 2 h: o último valor fica, a marca de "velho" aparece depois de 1 h, o
  `ui.log` tem 1 aviso só, e quando o servidor volta o valor novo aparece em até 1 min depois da tentativa
  seguinte.
- **SC-008** Todo menu e lista desta spec (menu de 40 linhas, TRAY com 12 apps, redes, aparelhos, resultados
  da busca de cidade) mostra a primeira e a última linha inteiras depois de ir ao fim pelo teclado e pela
  roda (`cut` e `cutBottom` falsos).
- **SC-009** `check-021` PASS nos perfis 1080 e hidpi; check-003, check-019 e as checks da barra sem FAIL novo
  (as que conferem as leituras e a posição do relógio são atualizadas pro layout novo, e a mudança fica no
  plano); `ui.log` sem WARN/ERROR novo.
- **SC-010** Homologação do dono, depois da release que trouxer a spec: os apps de bandeja dele na gaveta e
  fixados, com o menu funcionando; o navegador no widget de música; o clima da cidade dele no centro; volume,
  rede e bateria pelos ícones.
- **SC-011** Memória: num teste longo da `check-021` (1 h; 500 ciclos de abrir e fechar cada janelinha, o
  menu da bandeja e a gaveta, com troca de faixa e de capa a cada ciclo), o RSS do shell no fim fica a no
  máximo 10% (ou 20 MB, o que for maior) do RSS depois do primeiro ciclo, e com tudo fechado o `hud dump` diz
  que nenhuma janelinha existe (serpantinum #505). Medido no `lab/perf`.
- **SC-012** Janelinha: o papel aparece em até 450 ms depois do clique (160 + 100 + 300 ms com folga, sem
  Reduce motion) e na hora com Reduce motion; a troca entre duas leva até 400 ms; os pixels fora do cartão
  ficam iguais aos de antes de abrir (nada escurece). Medido com `lab/burst`.
- **SC-013** Robustez da janelinha: 500 ciclos de abrir, trocar e fechar, alternando as duas telas; depois de
  cada fechamento, um clique de teste chega no app de baixo, nas duas telas. Matando o shell com uma aberta,
  o clique seguinte chega no app. Bloqueando a tela com uma aberta, ela fecha antes do bloqueio.
- **SC-014** Gaveta: o hover na setinha começa a abrir em até 200 ms e termina em até 250 ms depois disso; a
  gaveta recolhe em até 500 ms depois de o mouse sair (folga + animação); com um menu de app aberto, ela
  não recolhe. Medido com `hud dump` a cada 50 ms.
- **SC-015** Ícones de estado: cada mudança de estado da FR-010 aparece em até 1 s; a roda no som muda o
  volume em passos de 5 em 10 entalhes sem perder nenhum; no perfil sem bateria e sem Bluetooth, os dois
  ícones não existem no dump.

## Assumptions

- Apps comuns de bandeja (Steam, Discord, EasyEffects) publicam SNI, e os navegadores publicam MPRIS.
- Os serviços da 019 (Sound, Network, Bluetooth, Power) cobrem o que os ícones e as janelinhas de estado
  precisam; o que faltar (o tempo restante da bateria, a lista de redes por perto, se ainda não existir) é
  acrescentado neles, não lido à parte.
- O Open-Meteo continua grátis e sem chave pra uso não comercial, com limite bem acima de 96 pedidos por dia.
  Se mudar, o clima cai no caso "serviço fora do ar" sem quebrar nada.
- A imagem do lab pode ganhar `python-gobject` (ou equivalente) e `playerctl` pros programas de teste; isso é
  do lab, não do produto.
- A barra continua uma faixa só, sem segunda linha.
- As larguras estimadas (clima, ícones, setinha, LOG, UPDATE, música) são confirmadas na galeria antes do
  código; a tabela de "O espaço" é refeita com os números medidos no plano.
- O código só começa depois da 0.1.0 (regra "release primeiro").

## O que fica de fora

- Alertas de clima, radar, qualidade do ar, várias cidades, previsão por hora.
- Localização pelo GPS ou pelo Wi-Fi (geoclue).
- Bandeja XEmbed (apps antigos, Wine).
- Teclas de mídia: continuam na config da pessoa.
- OSD ou transmissão do Pod na troca de faixa e na roda do volume.
- Letra da música, visualizador de áudio, fila, playlist, shuffle e loop.
- Volume por app (ideia CS-25, do mixer).
- Navegar entre meses, eventos e agenda na DATE (feature do calendário, item 5 da fila).
- Parear Bluetooth e redes WPA-Enterprise na janelinha (ficam no SYSTEM).
- Medidores de uso (CPU, RAM, temperatura) na barra, salvo a opção Meters, se o dono aceitar (pergunta 2).
- Fundo escurecido na janelinha (o dono pediu sem; não vira opção).
- Mídia e clima na tela de bloqueio.
- Impedir o descanso de tela enquanto toca (fica com a ideia de idle por mídia).
- Abrir janelas de apps ou mudar de área pelo compositor a partir da bandeja.
- Os atalhos de teclado pra cada janelinha: o plano escolhe as teclas, no arquivo que a pessoa inclui.

## Clarifications

### Session 2026-12-02 (respostas do dono)

- Q: Medidores de uso na barra? → A: Não. "Isso era útil mais pra quando estávamos testando." CPU e RAM saem;
  volume e bateria viram ícones de estado.
- Q: O que entra no lugar? → A: Ícones de estado com "pequenas janelas com a mesma animação do menu só que
  sem o fundo escuro".
- Q: Ícones da bandeja em tinta ou nas cores dos apps (antiga pergunta 2)? → A: Tinta, na bandeja e nos de
  estado. Original color fica como opção, não como padrão.
- Q: A música? → A: É um widget que a pessoa adiciona e remove.
- Q: O que cede quando a direita aperta (antiga pergunta 4)? → A: A pergunta caiu com as leituras. O que não
  cabe fica atrás de uma setinha que expande, como no Omarchy, no lugar do `+N`. Passar o mouse revela a
  gaveta no lugar; clicar na seta abre a lista de gerenciar. Não é automático por largura.
- Q: Teclas de mídia (antiga pergunta 5)? → A: Ficam na config da pessoa.
- Q: Painel da mídia nesta spec (antiga pergunta 3)? → Sem resposta explícita; o protótipo aprovado como
  direção inclui a MEDIA. Fica como P2 (US8).

### Session 2026-12-03 (reescrita)

Renumeração (antigo → novo): FR-001–004 → FR-001–004; FR-005 (cede, leituras compactas) → FR-005 reescrito;
FR-006 → FR-006; FR-007 → FR-007 ampliado; FR-008 → FR-025; FR-009 → FR-026; FR-010 → FR-027; FR-011
(`+N`) → sai, vira FR-035 a FR-040; FR-012 → FR-017 e FR-028; FR-013 → FR-029; FR-014 → FR-030; FR-015 →
FR-031; FR-016 → FR-032; FR-017 → FR-033; FR-018 → FR-034; FR-019 (Hidden icons) → FR-035 e FR-038;
FR-020–025 → FR-042–047; FR-026 → FR-041 e FR-048; FR-027–036 → FR-049–058; FR-037 (cartão de previsão) →
FR-060; FR-038 → FR-068; FR-039–043 → FR-069–073. Novos: FR-008 (sem medidores), FR-009–015 (ícones de
estado), FR-016–024 (a janelinha), FR-059 (Location), FR-061–067 (LOG, UPDATE e janelinhas de estado),
FR-074 (só na primeira vez). US antigas: US1 → US1; US2 → US2; US6 (`+N`) → US3 (gaveta); US3 → US4; US4 →
US5; US5 → US8; US7 → US9 (DATE); US8 → US10. Novas: US6 e US7. SC-012 a SC-015 são novos.

### Itens em aberto (não bloqueiam; a spec segue o padrão proposto)

- **Widgets em Drawer.** Proposta do coordenador: toda peça da direita (música e ícones de estado) tem Bar /
  Drawer / Off. Confirmado só o "adicionar e remover" da música. Se o dono preferir, fica Bar / Off e a
  gaveta é só de apps.
- **Botão da setinha.** O dono disse "clicar na seta abre a lista de gerenciar". A spec usa o clique
  esquerdo e acrescenta o direito (igual ao Omarchy e ao protótipo). A alternativa do protótipo, clique
  esquerdo segurando a gaveta aberta, não entra.
- **Tempos da gaveta** (150 ms de espera, 300 ms de folga ao sair) e o número de ícones por linha das
  janelinhas: a galeria confirma.
- **Open on: Hover** e as opções de triângulos e ritmo existem pela regra "alternativas viram opção"; o dono
  pode pedir pra tirar.

## Perguntas pro dono

1. **Como o clima sabe a sua cidade?** (a) Você digita a cidade uma vez em SYSTEM › Top bar › City e escolhe
   na lista; (b) além disso, uma opção Location: Automatic, que acha a cidade pelo IP no `ipinfo.io`.
   **Recomendo (a), sem o (b)**: nenhum pedido sai do PC antes de você digitar, acerta a cidade, e nenhum
   serviço de fora recebe o seu IP.
2. **Pra onde vão CPU e RAM?** (a) Só saem; (b) saem da barra, entram no cartão STATUS do menu (aba POWER,
   que já mostra usuário, máquina, tempo ligado e bateria), e quem quiser as barrinhas liga SYSTEM › Top bar
   › Meters, que vem desligado. **Recomendo (b)**: custa pouco, e quem testa ou joga ainda vê o uso sem a
   barra pagar por isso.
3. **As janelinhas de som, rede, Bluetooth e energia (US7) ficam nesta spec ou viram a 023?** **Recomendo a
   023**: elas mexem no sistema (conectar Wi-Fi com senha, Bluetooth, energia) pelos serviços da 019, têm
   testes próprios e não seguram a bandeja, a música e o clima. A 021 ficaria com a barra, os ícones de
   estado (que até lá abrem o SYSTEM), a janelinha como peça (o menu dos apps já precisa dela), a gaveta, a
   música, o clima e as janelinhas MEDIA, TRAY, DATE, LOG e UPDATE.
