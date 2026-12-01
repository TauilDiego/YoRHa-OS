# Feature Specification: Barra nova: relógio e clima no centro, bandeja e mídia à direita

**Feature Branch**: `021-bandeja-e-midia` (sai da `main`, commit b6e101b)

**Created**: 01.12.2026

**Status**: Rascunho revisado pelo coordenador (01.12) e reescrito com o layout novo e o clima pedidos
pelo dono em 01.12. Aguarda a aprovação do dono. Pela regra "release primeiro" (01.11), esta spec pode ser
aprovada antes da 0.1.0, mas o código só começa depois dela.

**Input**: plano dado ao dono em 01.12: depois da 0.1.0, a primeira feature é "bandeja + mídia na barra".
No mesmo dia, o dono pediu o layout novo: "esquerda fica os workspaces, no meio fica hora e clima, e na
direita ficam os icones e bandeja". O roteiro da migração (03.11) já apontava a falta: "Sem bandeja: os
ícones de apps como o Discord somem", "Música (SUPER+Q) … Sem substituto" e "Clima … Somem". As ideias
CS-13 (bandeja), CS-16 (tocando agora) e CS-24 (painel de mídia), da pesquisa de concorrentes de 03.11, são
o ponto de partida. As decisões de layout abaixo são do coordenador, como padrão; o dono pode mudar.

## Contexto

**A barra de hoje** (`shell/hud/Hud.qml`), da esquerda pra direita: as abas das áreas, o título da janela
no centro, e à direita CPU, RAM, VOL e BAT, o selo UPDATE, o contador LOG, a data e a hora. Tudo é medido em
px de jogo vezes `s` (a regra do tamanho de jogo: a aba de 47 px do jogo cabe nos 33 px da barra de 68,
então `s` ≈ 0,70 em 100%). Linhas finas usam `Tokens.vline` (sempre um número inteiro de pixels físicos).
Quando tudo não cabe na largura, a barra encolhe inteira (`widthFit`), como último recurso.

**A barra nova:**

```
| [01][02][03][04][05]  Título da janela…   |  2026.12.01 13:37:00  ☁ 23°C  |  ▶ Artista — Faixa  CPU ▮▮ 23  RAM ▮▮ 41  VOL ▮▮ 64  BAT ▮▮ 87  UPDATE  LOG 3  [■][■][■][+4] |
  esquerda: abas e título                     centro: fixo no meio da TELA     direita: mídia, leituras, UPDATE, LOG, bandeja no canto
```

- **Esquerda:** as abas das áreas e, logo depois, o título da janela, alinhado à esquerda. O título é o
  primeiro a encolher. Opção nova Window title (On/Off).
- **Centro:** a data e a hora (o relógio de hoje, mesmo formato `yyyy.MM.dd HH:mm:ss`) e o clima. O bloco
  fica no meio da tela, não entre os vizinhos, e nunca se move nem é coberto.
- **Direita, nesta ordem:** o bloco da mídia, CPU/RAM/VOL/BAT, UPDATE, LOG e a bandeja no canto direito.

### O espaço

Medido no `hud dump` do lab (perfis 1080 e hidpi, 5 áreas, `s` ≈ 0,70, Interface scale 100%), em px lógicos:
aba 67 + 7 de vão; as 5 abas ocupam 379 px desde a margem; cada leitura (rótulo, medidor, número) 131 px;
data + hora 244 px; vão entre blocos 18 px (26 de jogo); margem 10 px. **Estimados**, pra o plano medir na
galeria: o clima ≈ 70 px (ícone de 17, "23°C"), o ícone da bandeja 17 px + 6 de vão (23 por ícone), o LOG ≈
55 px, o UPDATE ≈ 120 px, a mídia de 107 px (texto no mínimo de 120 px de jogo) a 205 px (máximo de 260).

O bloco do centro tem ≈ 332 px (244 + 18 + 70). Cada metade é o que sobra entre ele e a borda, menos o vão e
a margem.

| Tela (lógica) | Centro | Cada metade | Título (esquerda, 5 abas) | Ícones que cabem à direita: com BAT e mídia | com BAT, sem mídia | sem BAT, com mídia |
|---|---|---|---|---|---|---|
| 1920×1080, escala 1 | 332 px | 766 px | 369 px | **2** (1 ícone + `+N`), mídia no mínimo | 7 | 8 |
| 2048 lógicos (2560×1600 em 1,25, o notebook do dono) | 332 px | 830 px | 433 px | **5**, mídia no mínimo | 8 (cabem 10) | 8 |
| 2560×1440, escala 1 | 332 px | 1086 px | 689 px | **8** (cabem 11 com a mídia inteira) | 8 | 8 |

Como a conta à direita sai (1920, com BAT e mídia): 766 − 578 (4 leituras) − 18 − 107 (mídia no mínimo) − 18
= 45 px pra bandeja, ou seja, 2 quadrados. **Com o LOG à vista** (≈ 73 px com o vão), não sobra nada em 1920:
a bandeja some atrás de um `+N` que também não cabe, e o `widthFit` entra. Com o UPDATE também, falta mais.

**O que isso diz:** a metade direita é das leituras (578 px, três quartos dela). Em 1920 com bateria, a
bandeja e a mídia brigam pelo pouco que sobra. E 1920 não é hipotético: o monitor externo do dono é um
1920×1080 em escala 1 (DP-2, conferido no `hyprctl monitors` em 01.12), ao lado do notebook (2048 lógicos).

**Por isso as leituras ficam compactas quando aperta (revisão do coordenador, 01.12).** Na FR-005, depois do
texto da mídia e antes da bandeja, as leituras perdem o medidor e ficam só rótulo e número ("CPU 23"), cerca
de 60 px a menos cada uma (≈ 71 px em vez de 131; a galeria confirma). Com isso, em 1920 com bateria, mídia
e LOG, sobram ≈ 212 px pra bandeja: os 8 ícones cabem. Com o UPDATE à vista também, 2 ícones + `+N`. No
notebook do dono, com tudo à vista, cabem os 8. O `widthFit` só entra se nem assim couber.

### O que o Quickshell 0.3.2 oferece

Lido nos `.qmltypes` do host, sem rodar nada.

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
- Clima: o Quickshell não tem serviço. Vem do Open-Meteo por HTTPS (ver "Clima").

### O clima

- **Fonte:** Open-Meteo, grátis e sem chave. Previsão em `api.open-meteo.com` (`/v1/forecast`, com
  `current=temperature_2m,weather_code,is_day`); busca de cidade em `geocoding-api.open-meteo.com`
  (`/v1/search`). A temperatura atual e a condição (o `weather_code` da WMO mais `is_day`). Atualiza a cada
  15 min (96 pedidos por dia, bem abaixo do limite do uso gratuito, que é pra uso não comercial: o projeto é
  gratuito e de fã).
- **Atribuição:** os dados do Open-Meteo são CC BY 4.0. Pela regra de crédito do projeto, entra no
  `CREDITS.md` (fonte, licença, link) e numa linha de ajuda em SYSTEM › Top bar.
- **Ícones próprios**, desenhados em tinta, 8 formas: céu limpo de dia, céu limpo de noite, poucas nuvens,
  nublado, neblina, chuva/garoa, neve, tempestade. Nada de fonte de ícones de terceiros, nada de asset do
  jogo. Os códigos WMO: 0 → limpo (dia ou noite pelo `is_day`); 1–2 → poucas nuvens; 3 → nublado; 45, 48 →
  neblina; 51–57, 61–67, 80–82 → chuva/garoa; 71–77, 85, 86 → neve; 95, 96, 99 → tempestade. Código
  desconhecido: nublado.
- **Localização (padrão desta spec, pergunta 1):** a cidade digitada uma vez em SYSTEM › Top bar › City,
  com a busca de cidades do Open-Meteo e uma lista de resultados pra escolher (nome, região, país). Nenhum
  pedido sai do PC antes de a pessoa digitar. O que se guarda é o nome, as coordenadas e o fuso, na pasta de
  estado do produto.
- **Alternativa (pergunta 1, item b):** Location: City / Automatic. Automatic acha a cidade pelo IP, uma vez
  por partida do shell, em `ipinfo.io` (HTTPS, sem chave pro volume de uma pessoa, devolve as coordenadas e a
  cidade). Escolhido por ser HTTPS e sem cadastro; o `ip-api.com`, outro comum, no plano grátis só responde
  por HTTP, e o IP iria aberto. O aviso na linha diz os dois custos: o serviço recebe o IP da pessoa, e o
  palpite costuma errar a cidade (VPN, operadora que sai por outra cidade).

### O jogo e as referências

NieR:Automata não tem bandeja, player nem clima. A proposta encaixa tudo na linguagem da barra: tinta sobre
o papel, pouca cor, quadrados do jogo, texto que rola (013). Nada vem do jogo (nem ícone, nem som, nem
fonte).

Referências de comportamento (só ideia, sem código nem asset): Waybar (módulos `tray` e `mpris`: clique
esquerdo ativa, direito abre o menu, do meio é a ação secundária; lista de players ignorados), Caelestia
(ícones escondidos), Noctalia (bandeja que recolhe numa gaveta, ícones tingidos como opção, clima pelo
Open-Meteo), DankMaterialShell (mídia na barra com painel) e o Serpantinum (`popouts/TrayBase.qml`,
`media/MusicPopup.qml`, clima na barra). Os travamentos de bandeja no DMS (#726) e no Caelestia (#918)
vieram de menus D-Bus que demoram ou não respondem: aqui isso vira requisito (FR-016).

### Armadilhas conhecidas (pesquisa de campo de 01.12)

Fonte: `central/reports/Pesquisa de campo shells e sugestões.md` (repo privado), a tabela "As armadilhas
que cada spec deve cobrir" e o item 1 das melhorias. Cada linha virou requisito ou teste, citado ao lado.

| Área | Armadilha | Onde a spec cobre | Issue |
|---|---|---|---|
| Bandeja | Ícones pulam de lugar quando uma propriedade muda, porque o Repeater usa o índice | FR-013 | [Dux v2.0.0 (#3386)](https://github.com/duxlabs-dev/dux-shell/releases/tag/v2.0.0) |
| Bandeja | Tooltip que muda toda hora redesenha a barra | FR-015 | [noctalia #5292](https://github.com/noctalia-dev/noctalia/issues/5292) |
| Bandeja | Menu abre longe do ícone num monitor com x ≠ 0 | FR-012, SC-004 | [dux #4408](https://github.com/duxlabs-dev/dux-shell/issues/4408) |
| Bandeja | App que registrou antes do shell subir fica de fora, também depois de reiniciar o shell | FR-008, SC-003 | [dux #4151](https://github.com/duxlabs-dev/dux-shell/issues/4151), [end-4 #2000](https://github.com/end-4/dots-hyprland/issues/2000), [end-4 #1510](https://github.com/end-4/dots-hyprland/issues/1510) |
| Bandeja | Item Passive que nunca some; ícones X11 ausentes | FR-008, casos de borda | [caelestia #1964](https://github.com/caelestia-dots/shell/issues/1964), [caelestia #767](https://github.com/caelestia-dots/shell/issues/767) |
| Mídia | O bloco pula pra outro player quando um app qualquer emite evento | FR-022 | [end-4 #3099](https://github.com/end-4/dots-hyprland/issues/3099), [caelestia #1351](https://github.com/caelestia-dots/shell/issues/1351) |
| Mídia | Posição consultada em laço, em dobro | FR-025 | [end-4 #3569](https://github.com/end-4/dots-hyprland/issues/3569) |
| Mídia | Progresso volta a zero depois do seek | FR-023 | [caelestia #1485](https://github.com/caelestia-dots/shell/issues/1485), [noctalia #3724](https://github.com/noctalia-dev/noctalia/issues/3724) |
| Mídia | Capa cinza com URL repetida, `file://` apagado, capa achatada | FR-024 | [dux #4418](https://github.com/duxlabs-dev/dux-shell/issues/4418), [noctalia #5533](https://github.com/noctalia-dev/noctalia/issues/5533), [noctalia #5552](https://github.com/noctalia-dev/noctalia/issues/5552) |
| Mídia | Artista que chega depois do título nunca aparece | FR-020 | [Players.qml (Caelestia)](https://github.com/caelestia-dots/shell/blob/main/services/Players.qml) |
| Mídia | Navegador parado aparece como "Unknown"; Firefox não pausa | FR-020, smoke com Firefox e Chromium | [Ambxst #248](https://github.com/Axenide/Ambxst/issues/248), [dux #3795](https://github.com/duxlabs-dev/dux-shell/issues/3795) |
| Clima | Open-Meteo devolve 403 pro User-Agent do curl | FR-034 | [weather/Panel.qml (Omarchy)](https://github.com/omacom/omarchy/blob/quattro/shell/plugins/panels/weather/Panel.qml) |
| Clima | −0° na barra | FR-027 | [end-4 #3091](https://github.com/end-4/dots-hyprland/issues/3091) |
| Clima | A cidade digitada é apagada por outras interações ou ignorada | FR-029, SC-006 | [dux #4107](https://github.com/duxlabs-dev/dux-shell/issues/4107), [noctalia #4003](https://github.com/noctalia-dev/noctalia/issues/4003), [caelestia #1048](https://github.com/caelestia-dots/shell/issues/1048) |
| Clima | Configuração que não salva; painel "Undefined" | FR-029, FR-042 | [Ambxst #167](https://github.com/Axenide/Ambxst/issues/167), [caelestia #1559](https://github.com/caelestia-dots/shell/issues/1559) |
| Geral | Memória que cresce ao abrir e fechar painéis | FR-043, SC-011 | [serpantinum #505](https://github.com/ilyamiro/serpantinum/issues/505) |

## Princípios

- **II (sistema visual).** Bandeja e mídia só leem o que os apps publicam no D-Bus e mandam os comandos que
  eles oferecem. Nada é instalado, nenhum arquivo do sistema ou config pessoal é editado. As teclas de mídia
  continuam na config da pessoa.
- **II e os pedidos de rede do clima.** A constituição não tem regra própria sobre o shell fazer pedidos de
  rede. O que toca no assunto: o princípio II deixa de fora "serviços que não sejam da experiência". O clima
  é da experiência (o dono pediu, a barra mostra), e não é um serviço instalado no sistema: são pedidos HTTPS
  feitos pelo próprio shell, desligáveis (Weather: Off). Há precedente: o aviso de versão nova (014/015) já
  consulta a rede, com Check automatically pra desligar. "Segredos" não se aplica (o Open-Meteo não tem
  chave). **Não há conflito**, mas a constituição também não diz nada sobre privacidade de pedidos de rede;
  esta spec fixa a regra pra ela (FR-034 e FR-035).
- **Adaptador.** Nada desta spec chama `hyprctl` nem fala com o compositor direto. Se um dia precisar (ex.:
  focar a janela de um player), passa pela fachada `Compositor`.
- **Fixtures.** Os serviços aceitam fixture (domínios `tray`, `media` e `weather`), pra os screenshots saírem
  determinísticos.
- **IV (evidência).** Tudo se prova no lab, com um app de bandeja de teste, um player falso e um servidor de
  clima falso (ver "Como o lab simula").

## User Scenarios & Testing *(mandatory)*

### Como o lab simula

Nenhum app real nem a internet são precisos pra provar a spec. Três programas de teste, só do lab
(`lab/guest/`, no repo privado), rodam dentro da VM. Não viram dependência do produto.

- **`sni-test`** (python3 no D-Bus da sessão): publica um ou mais itens de bandeja. Parâmetros: nome do
  ícone do tema, ícone em pixmap, ícone quebrado; status (passive, active, attention); menu (nenhum, curto,
  longo com 40 linhas, com submenu, com caixas de marcar, que demora N s, que nunca responde); `onlyMenu`;
  quantos itens; sair depois de N s; registrar uma vez só ou registrar de novo quando o vigia da bandeja
  volta (os dois jeitos que os apps reais têm, dux #4151). Cada clique recebido (Activate, SecondaryActivate, Scroll, a linha do
  menu escolhida) vai pra um log. O log é a evidência de que o clique chegou no app.
- **`mpris-fake`** (python3): publica um ou mais players `org.mpris.MediaPlayer2.yorhafake.*`, com título,
  artista, capa (arquivo local), duração e o que ele aceita (`CanGoNext` etc.). Recebe PlayPause, Next,
  Previous e Seek, muda o próprio estado e anota no log. O `playerctl`, instalado só na imagem do lab,
  confere o estado de fora (`playerctl -p yorhafake status`), como um "comando que responde". Modos das
  armadilhas: artista que chega 500 ms depois do título; troca de faixa com a mesma URL de capa e outra
  imagem no arquivo; capa `file://` apagada; capa não quadrada; parado e sem título; um segundo player que
  só emite eventos sem tocar.
- **`weather-fake`** (python3, `http.server` local na VM): responde como o Open-Meteo, com JSON pronto
  (previsão por código WMO, dia e noite, °C e °F; busca de cidade com 0, 1 e 8 resultados). Modos: normal,
  lento (responde em 20 s), erro 500, fora do ar (porta fechada). Anota cada pedido (caminho e parâmetros)
  num log: é a prova de quais dados saíram e de quantos pedidos houve. O shell aponta pra ele por variáveis
  de ambiente só de teste (`YORHA_WEATHER_URL` e `YORHA_GEOCODING_URL`); sem elas, valem os hosts reais.
  O caso "sem rede" é o modo fora do ar mais uma VM sem rota pra fora.
- **Smoke com apps reais** (instalados só na imagem do lab): Firefox e Chromium tocando um arquivo local de
  áudio, na saída nula que a 019 já usa: o bloco mostra a faixa, pausa pelo botão e some quando a aba para e
  fica sem título (Ambxst #248, dux #3795). Opcional: `mpv` com o plugin MPRIS, e `nm-applet --indicator`
  como app de bandeja real no teste de reiniciar o shell (FR-008).
- **Dois monitores:** o perfil de duas telas da 018, com a segunda em x ≠ 0, pro menu da bandeja (FR-012).

Toda rodada abre com `lab/perf begin` e fecha com `lab/perf end --result …`, nos perfis 1080 e hidpi. As
evidências saem de uma `lab/check-021` nova, no padrão das outras (PASS/FAIL, pasta com `summary.txt`).

### User Story 1 - A barra nova (Priority: P1)

A barra fica com as abas e o título à esquerda, a data, a hora e o clima no meio da tela, e a mídia, as
leituras, UPDATE, LOG e a bandeja à direita. O bloco do meio não se mexe, aconteça o que acontecer dos lados.

**Why this priority**: É o pedido do dono e a base das outras histórias: bandeja, mídia e clima entram nos
lugares que ela define.

**Independent Test**: Com fixture (`hud-default` mais título longo, 12 itens e mídia), o `hud dump` mostra
os três blocos nas posições certas, o do centro no meio da tela, e nenhuma caixa se sobrepõe.

**Acceptance Scenarios**:

1. **Given** a barra em 1920, 2048 lógicos e 2560, **When** desenha, **Then** o centro do bloco do meio fica
   no centro da tela (± 1 px físico). **Evidência:** `hud dump` (`layout.center`) nos três tamanhos.
2. **Given** a barra, **When** muda o título (curto, longo), o número de áreas, de ícones (0 a 12), a mídia
   (com, sem, texto longo) e o segundo do relógio, **Then** a caixa do bloco do meio fica igual, ao pixel.
   **Evidência:** `hud dump` em cada caso.
3. **Given** um título longo, **When** falta espaço à esquerda, **Then** o título encolhe com reticências e
   nunca encosta no bloco do meio. **Evidência:** `hud dump` (caixas) e screenshot.
4. **Given** Window title em Off, **When** troco, **Then** o título some e as abas ficam sozinhas à
   esquerda. **Evidência:** `hud dump`.
5. **Given** a direita cheia, **When** falta espaço, **Then** cede nesta ordem: o texto da mídia até o
   mínimo, depois as leituras ficam compactas (sem o medidor), depois ícones da bandeja pro `+N`; o
   `widthFit` só depois. Quando volta a sobrar espaço, desfaz na ordem inversa. **Evidência:** `hud dump`
   (largura da mídia, `readings.compact`, número de ícones, `widthFit`) com 0, 4, 8 e 12 itens, com e sem LOG.

---

### User Story 2 - Ver e usar um ícone da bandeja (Priority: P1)

Com o Discord ou a Steam abertos em segundo plano, o ícone deles aparece no canto direito da barra. Clique
esquerdo abre o app. Clique direito abre o menu do app, desenhado como a janela de escolha do jogo (a
`ChoicePopup` da 013), logo abaixo do ícone.

**Why this priority**: Sem bandeja, quem fecha a janela do Discord ou da Steam perde o app de vista. Era a
maior falta da migração do Serpantinum.

**Independent Test**: Com só esta história pronta, o `sni-test` com um menu curto mostra o ícone, o clique
chega no log dele e a linha escolhida no menu também.

**Acceptance Scenarios**:

1. **Given** o shell no ar, **When** o `sni-test` sobe um item ativo, **Then** o ícone aparece no canto
   direito em até 1 s. **Evidência:** `hud dump` (a lista `tray`, com a caixa do ícone) e screenshot nos dois
   perfis.
2. **Given** o ícone na barra, **When** clico com o esquerdo, **Then** o `sni-test` anota `Activate`.
   **Evidência:** o log do `sni-test`.
3. **Given** o ícone, **When** clico com o direito, **Then** o menu do app abre abaixo do ícone, no estilo
   do jogo, com as linhas, os separadores e as caixas de marcar que o app mandou, sem sair da tela pela
   direita. **Evidência:** screenshot e `hud dump` (menu aberto, linhas).
4. **Given** o menu aberto, **When** escolho uma linha (clique ou ↑↓ e Enter), **Then** o app recebe a
   escolha e o menu fecha. Esc ou clique fora fecha sem escolher. **Evidência:** log do `sni-test`.
5. **Given** o ícone, **When** clico com o botão do meio, **Then** o app recebe `SecondaryActivate`; **When**
   giro a roda em cima, **Then** recebe `Scroll`. **Evidência:** log do `sni-test`.
6. **Given** o ícone, **When** paro o mouse em cima, **Then** depois de meio segundo aparece uma dica com o
   nome do app e o texto que ele mandou. **Evidência:** screenshot.
7. **Given** o item que só tem menu (`onlyMenu`), **When** clico com o esquerdo, **Then** abre o menu.
   **Evidência:** screenshot.

---

### User Story 3 - Ver o que toca e dar play/pause (Priority: P1)

Tocando música ou um vídeo do navegador, a direita da barra começa com um bloco curto: um botão ▶/❚❚
desenhado em tinta e "Artista — Faixa" no texto que rola quando não cabe. Clique no botão pausa e retoma.

**Why this priority**: É o uso mais comum da mídia: saber o que toca e pausar sem procurar a janela.

**Independent Test**: Com o `mpris-fake` tocando, o bloco mostra título e artista, e o clique muda o estado
que o `playerctl` lê.

**Acceptance Scenarios**:

1. **Given** nenhum player, **When** o `mpris-fake` sobe tocando, **Then** o bloco aparece em até 1 s, antes
   das leituras, com ❚❚ e "Artista — Faixa". **Evidência:** `hud dump` (o campo `media`) e screenshot.
2. **Given** o bloco tocando, **When** clico no botão, **Then** em até 300 ms o player fica pausado e o
   botão vira ▶. **Evidência:** `playerctl -p yorhafake status` = `Paused` e `hud dump`.
3. **Given** um título maior que o bloco, **When** ele aparece, **Then** rola como o texto da 013; com
   Reduce motion, é cortado com reticências. **Evidência:** dois screenshots com intervalo, e um com Reduce
   motion.
4. **Given** a faixa muda no player, **When** o player avisa, **Then** o bloco troca o texto em até 1 s.
   **Evidência:** `hud dump` antes e depois.
5. **Given** o player fecha, **When** some do D-Bus, **Then** o bloco some, as leituras ocupam o lugar e o
   bloco do meio não se mexe. **Evidência:** `hud dump`.

---

### User Story 4 - Ver o clima no centro (Priority: P1)

Ao lado da hora, um ícone em tinta e a temperatura: "☁ 23°C". A pessoa escolhe a cidade uma vez em SYSTEM ›
Top bar › City, digitando o nome e escolhendo na lista. Dali em diante, o clima se atualiza sozinho a cada
15 minutos.

**Why this priority**: É parte do pedido do dono ("no meio fica hora e clima"), e o Serpantinum dele tinha.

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
7. **Given** o clima no ar, **When** passam 15 min (relógio acelerado ou intervalo de teste), **Then** sai
   exatamente um pedido novo. **Evidência:** log do servidor (contagem e horários).
8. **Given** Weather em Off, **When** troco, **Then** o clima some da barra, o bloco do meio fica só com a
   data e a hora (centralizado de novo), e nenhum pedido sai. **Evidência:** `hud dump` e log do servidor.

---

### User Story 5 - Painel de mídia (Priority: P2)

Clique no texto do bloco abre um painel pequeno abaixo dele, no estilo dos cartões do jogo: a capa (em tinta,
como os ícones de APPS, ou nas cores originais, por opção), título, artista e álbum, o progresso num `Meter`
com o tempo, e os botões anterior, play/pause e próxima. Com mais de um player, uma linha de escolha
(`◂ Firefox ▸`) troca qual o bloco mostra.

**Why this priority**: Pular faixa e ver a capa é bom, mas o essencial já está na US3.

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

### User Story 6 - Muitos ícones e ícones escondidos (Priority: P2)

Quem tem mais ícones do que cabem vê os primeiros e um quadrado `+N` no canto. O `+N` abre uma lista no
estilo do jogo com os outros (ícone e nome); dali, Enter ativa e o botão direito abre o menu do app. Um app
que a pessoa não quer ver pode ser escondido em SYSTEM.

**Why this priority**: Em 1920 com bateria e mídia, cabem só 2 quadrados (ver "O espaço"); sem o `+N`, os
apps ficariam inalcançáveis.

**Independent Test**: Com o `sni-test` subindo 12 itens em 1920×1080, a barra mostra os que cabem e o `+N`;
nada se sobrepõe, o bloco do meio não se move e o `widthFit` continua 1 (sem LOG e UPDATE à vista).

**Acceptance Scenarios**:

1. **Given** 12 itens, **When** a barra desenha, **Then** mostra os que cabem (FR-011) e o `+N` com o resto.
   **Evidência:** `hud dump` (caixas sem sobreposição, `widthFit` = 1) nos dois perfis.
2. **Given** o `+N`, **When** clico, **Then** abre a lista; ela cabe na área e rola por linha inteira,
   também pela roda. **Evidência:** screenshot e `hud dump` no fim da lista.
3. **Given** SYSTEM › Top bar › Hidden icons, **When** escondo um app, **Then** ele sai da barra na hora e
   continua escondido depois de reiniciar o shell. **Evidência:** `hud dump` antes, depois e após o restart.

---

### User Story 7 - Cartão de previsão (Priority: P3, pode ser cortada)

Clique no clima abre um cartão pequeno embaixo do bloco do meio: a cidade, a condição por extenso ("Partly
cloudy"), a sensação térmica, a máxima e a mínima de hoje e dos próximos 3 dias (ícone, máxima, mínima),
e "Updated 13:30". Esc ou clique fora fecha.

**Why this priority**: O essencial (temperatura e condição) já está na barra. O cartão é conforto.

**Independent Test**: Com o `weather-fake`, o cartão mostra os 4 dias do JSON pronto, e cabe na tela.

**Acceptance Scenarios**:

1. **Given** o clima no ar, **When** clico nele, **Then** o cartão abre centrado embaixo do bloco do meio,
   com os dados do JSON. **Evidência:** screenshot nos dois perfis e `hud dump`.
2. **Given** o cartão, **When** o dado está velho (FR-031), **Then** o cartão diz há quanto tempo é.
   **Evidência:** screenshot.

---

### User Story 8 - Ajustes da barra (Priority: P3)

Em SYSTEM, uma categoria nova, Top bar (como a Pause menu já existe pro menu de pausa), junta tudo da barra:
a altura e o contraste (que saem de Appearance), o título da janela, a bandeja, o estilo dos ícones, a mídia,
o estilo da capa, os ícones escondidos e o clima (ligar, cidade, unidade). Cada alternativa de desenho é uma
opção trocada na hora, com a recomendada como padrão (regra do projeto).

**Why this priority**: Os padrões já servem; as opções são pra quem quer outra coisa. A linha City é a
exceção: sem ela o clima não aparece, e ela é coberta pela US4.

**Independent Test**: Cada opção muda a barra na hora (screenshot antes e depois) e volta ao padrão com
`settings reset`.

**Acceptance Scenarios**:

1. **Given** Tray icons em Ink, **When** troco pra Original color, **Then** os ícones ficam nas cores do app,
   sem reiniciar. **Evidência:** dois screenshots e a fração de pixels coloridos (`color_share`).
2. **Given** Now playing em Right, **When** troco pra Off, **Then** o bloco da mídia some. **Evidência:**
   `hud dump`.
3. **Given** Tray em Off, **When** um app sobe item, **Then** nada aparece na barra. **Evidência:** `hud dump`.
4. **Given** a categoria Top bar, **When** chego no fim dela, **Then** a linha de ajuda diz "Weather data by
   Open-Meteo.com (CC BY 4.0)." **Evidência:** screenshot.

---

### Edge Cases

**Layout**
- **Tela estreita** (1366, ou Interface scale 125% em 1920): o centro continua no meio; a esquerda fica só com
  as abas (o título some antes de encostar); a direita cede como na FR-005; o `widthFit` entra só depois.
- **Muitas áreas** (10 abas ≈ 750 px): em 1920 as abas sozinhas enchem a metade esquerda; o título some. Se
  as abas não couberem nem assim, entra o `widthFit`.
- **O relógio muda de largura** a cada segundo (fonte proporcional): a caixa do relógio tem largura fixa (a do
  texto mais largo possível), pra o bloco do meio não tremer.
- **LOG e UPDATE à vista em 1920 com bateria e mídia:** as leituras ficam compactas e a bandeja mostra 2
  ícones + `+N` (ver "O espaço"). É o pior caso estimado; se a galeria medir menos espaço, o `widthFit` entra
  só aí.
- **Duas telas:** cada barra faz a conta com a largura dela. O clima é um pedido só, pras duas.

**Bandeja**
- **Nenhum item:** a bandeja não ocupa espaço nenhum (nem margem).
- **App que some** com o menu ou a dica abertos: o menu ou a dica fecham, o ícone sai, nenhum erro de QML.
- **App que volta** (reinicia): o ícone volta no mesmo lugar (a ordem é estável, FR-013).
- **App que registrou antes do shell subir**, ou shell reiniciado (`yorha shell restart`) com apps já
  abertos: o ícone só volta se o app registrar de novo quando o vigia da bandeja reaparece. Não tem conserto
  do lado do shell (dux #4151, end-4 #2000). O limite e o resultado do teste no lab ficam na FR-008.
- **Tooltip que muda a cada segundo** (app de download, de música): a barra não redesenha; o texto só é lido
  quando o mouse para no ícone (FR-015).
- **Ícone na segunda tela** (x ≠ 0): o menu abre embaixo do ícone dessa tela, não deslocado (FR-012).
- **Ícone que não carrega** (nome que o tema não tem, pixmap vazio): o quadrado do jogo com a inicial do app,
  como o `AppIcon` faz com `fallback`.
- **NeedsAttention:** o ícone ganha a marca de alerta (FR-014); sem piscar com Reduce motion.
- **Passive:** escondido, como manda o padrão SNI (o app diz que não precisa ser visto; caelestia #1964).
- **Menu longo** (40 linhas): cabe na área entre a barra e a borda de baixo, rola por linha inteira (teclado e
  roda), nunca corta uma linha pela metade.
- **Submenu:** abre ao lado (pra esquerda, já que a bandeja está no canto direito), como uma segunda janela de
  escolha; ← volta.
- **Menu que demora:** o anel `Loading_Circle` aparece no lugar das linhas até chegarem.
- **Menu que nunca responde:** depois de 3 s, a janela diz "No answer from the app." e fecha com Esc. A barra
  nunca trava (o relógio continua andando).
- **Item sem menu** (`hasMenu` falso): clique direito não faz nada, pra não abrir janela sem querer.
- **Outro vigia da bandeja já no ar** (Waybar ou outro shell rodando junto, no caminho "lado a lado" de quem
  está migrando): os ícones aparecem nos dois; nada quebra.
- **Apps antigos de bandeja XEmbed** (Wine, alguns apps velhos): não aparecem. Quem quiser usa um tradutor
  como o `snixembed`, por conta própria (fica de fora; caelestia #767).

**Mídia**
- **Nenhum player, ou todos parados (Stopped):** o bloco de mídia some. Pausado continua visível, com ▶.
- **Vários players:** o bloco fica no player atual até a pessoa trocar (painel, US5) ou até ele parar ou
  sumir; só então passa pra outro que esteja tocando (ou, sem nenhum tocando, pro último pausado). Um evento
  de outro player (faixa nova, volume) nunca tira o bloco do atual (end-4 #3099, caelestia #1351).
- **Navegador tocando:** vale o que o navegador publicar (um player só, ou um por aba); a regra acima decide.
- **Player sem título:** tocando ou pausado, mostra o nome do player (`identity`). Parado e sem título, fica
  escondido, nunca "Unknown" (Ambxst #248). Sem artista: só o título.
- **Artista que chega depois do título:** aparece quando chega, sem precisar trocar de faixa (FR-020).
- **Capa que não carrega** (arquivo some, endereço remoto falha, URL vazia): o quadrado do jogo no lugar, sem
  erro no log. Faixa nova com a mesma URL de capa: a capa é lida de novo (dux #4418). Capa não quadrada:
  mantém a proporção (noctalia #5552).
- **Seek:** o progresso vai pro ponto escolhido e fica lá; não volta a zero nem pula pra posição antiga
  enquanto o player confirma (caelestia #1485).

**Clima**
- **Sem cidade:** um traço, nenhum pedido; clique leva à linha City.
- **Busca sem resultado:** a lista diz "No city found." e a linha continua como estava.
- **Sem rede ou serviço fora do ar:** fica o último valor (guardado na pasta de estado, então vale também
  depois de reiniciar o shell). As tentativas esperam cada vez mais (1, 2, 4, 8 min, até os 15 min de sempre).
  O log ganha um aviso só na primeira falha e uma linha só quando volta.
- **Dado velho:** depois de 1 h sem atualizar, o valor ganha a marca de "velho" (a temperatura em `ink2` e um
  quadradinho vazado no lugar do ícone; a dica diz "Updated 2 h ago"). Sem nenhum valor guardado e sem rede:
  um traço, como sem cidade, e a dica diz "No weather data yet."
- **Resposta estranha** (JSON quebrado, campo faltando, temperatura fora de −90 a 60 °C): é tratada como falha
  (fica o último valor), com um aviso no log.
- **Servidor lento:** o pedido desiste em 10 s; a barra nunca espera por ele.
- **Fuso:** a hora da barra continua a do sistema; o clima não muda o relógio.
- **−0,4 °C:** arredonda pra "0°C", nunca "−0°C" (end-4 #3091).
- **Outras opções mudam, o shell reinicia, o dump de fábrica roda (`settings reset` de outras linhas):** a
  cidade escolhida continua a mesma. Só a própria linha City troca ou apaga a cidade (dux #4107, noctalia
  #4003, caelestia #1048).
- **Qualquer campo faltando:** a barra, a dica e o cartão mostram um traço ou o estado de erro desenhado,
  nunca "undefined", "NaN" ou texto vazio no lugar (caelestia #1559).
- **Temperatura com sinal e três dígitos** ("−12°C", "104°F"): a caixa do clima tem largura fixa pro mais
  largo, pra o bloco do meio não mudar de tamanho com o valor.

## Requirements *(mandatory)*

### Functional Requirements

**Layout**

- **FR-001** A barra tem três blocos. Esquerda: as abas das áreas e o título da janela, alinhado à esquerda.
  Centro: a data, a hora e o clima. Direita, nesta ordem: a mídia, CPU/RAM/VOL/BAT, UPDATE, LOG e a bandeja.
- **FR-002** O bloco do centro fica centralizado na tela (± 1 px físico) e nunca se move nem é coberto. A
  largura dele só muda quando muda o que ele tem (Weather On/Off, °C/°F), não com o valor: o relógio e o clima
  têm caixas de largura fixa.
- **FR-003** O relógio mantém o formato de hoje (`yyyy.MM.dd` e `HH:mm:ss`) e o estilo (hora mais pesada em
  Bar contrast High).
- **FR-004** Na esquerda, o título encolhe com reticências e some antes de chegar a menos de um vão (18 px)
  do bloco do centro. A opção Window title (On/Off, padrão On) esconde o título.
- **FR-005** Na direita, quando falta espaço, cede nesta ordem: o texto da mídia até o mínimo (proposta: 120
  px de jogo); depois as quatro leituras ficam compactas juntas (sem o medidor, só rótulo e número, no mesmo
  estilo); depois a bandeja passa ícones pro `+N`, até sobrar só o `+N`. Quando sobra espaço de novo, desfaz na
  ordem inversa, sem piscar (uma folga de pelo menos um ícone antes de voltar o medidor). O `widthFit`
  (encolher a barra inteira) é o último recurso, depois de tudo isso, e encolhe os lados sem tirar o centro do
  meio.
- **FR-006** Tamanhos em px de jogo × `s`; linhas finas por `Tokens.vline`; quadrados e ícones alinhados à
  grade de pixels físicos em 1,25 (sem rebarba de meio pixel). Cores pelas funções da barra (`ink(role)`, tom
  do papel de parede, Bar contrast High com a placa por trás).
- **FR-007** O `hud dump` ganha `layout` (as caixas dos três blocos, o `widthFit` e `readings.compact`), `tray` (por item: `id`,
  `title`, `status`, como o ícone foi desenhado, caixa; e o `+N`), `media` (player, título, artista, estado,
  caixa, se o painel está aberto, se o relógio da posição roda, a posição quando aberto) e `weather` (estado:
  `off`, `no-location`, `ok`, `stale`, `no-data`; ícone, temperatura, unidade, cidade, hora da última
  atualização, caixa). As caixas de texto entram em `texts` como as outras, pros testes de contraste.

**Bandeja**

- **FR-008** A bandeja mostra os itens (`SystemTray.items`) no canto direito, depois do LOG, cada um num
  quadrado de `trayIconSize` px de jogo × `s` (proposta: 24; o plano fecha na galeria), alinhado à faixa das
  abas. Itens Passive ficam escondidos (caelestia #1964). **Limite conhecido** (dux #4151, end-4 #2000,
  end-4 #1510): um app que registrou o ícone num vigia que já não existe (o shell subiu depois dele, ou foi
  reiniciado) só reaparece se registrar de novo quando o vigia volta; o shell não tem como buscar um item que
  não se apresentou. A `check-021` reinicia o shell com o `sni-test` nos dois modos (registra uma vez /
  registra de novo) e com o `nm-applet` já no ar, e o resultado vira fato aqui antes do código. *Resultado:
  pendente, sondagem do plano.*
- **FR-009** Clique esquerdo chama `activate()` (ou abre o menu, se o item for `onlyMenu`); direito abre o
  menu; meio chama `secondaryActivate()`; a roda chama `scroll()`.
- **FR-010** O menu do app é desenhado pelo shell, no estilo da janela de escolha da 013 (linhas, separadores,
  caixas de marcar e de rádio, linhas apagadas, submenus), a partir do `QsMenuOpener`. O menu nativo do Qt
  (`display()`) não é usado.
- **FR-011** O número de ícones à vista depende da largura: cabem os que sobram depois da FR-005, no máximo 8.
  Quando não cabem todos, o último quadrado vira `+N`, que abre uma lista com ícone e nome; dela, Enter ativa
  e o botão direito (ou →) abre o menu do app. A lista cabe na área e rola por linha inteira. Números
  esperados em "O espaço" (1920 com BAT, mídia e LOG: os 8, com as leituras compactas).
- **FR-012** O menu abre colado embaixo do ícone, dentro da tela (encostado na borda direita quando
  precisa), posicionado pelas coordenadas do monitor onde foi o clique, nunca pelas globais (dux #4408); o
  teste usa duas telas, a segunda em x ≠ 0. O menu cabe entre a barra e a borda de baixo e rola por linha
  inteira, pelo teclado e pela roda (regra do dono). ↑↓ andam, Enter escolhe, → ou ← abre o submenu (do lado que couber), Esc e clique fora fecham.
- **FR-013** A ordem dos ícones é estável: pelo nome do app (`id`), não pela ordem em que registraram. Um app
  que reinicia volta no mesmo lugar. O Repeater da bandeja (e a lista do `+N`) usa o `id` do item como chave,
  nunca o índice, pra uma propriedade que muda (ícone, status) não recriar nem mover os vizinhos (Dux v2.0.0,
  #3386).
- **FR-014** NeedsAttention ganha uma marca na cor `alert` (proposta: um quadradinho embaixo do ícone), sem
  piscar. Um item com NeedsAttention escondido no `+N` marca o `+N`.
- **FR-015** Parar o mouse 500 ms num ícone mostra a dica: `tooltipTitle` (ou `title`) e `tooltipDescription`
  em texto puro, num cartão pequeno do jogo. O texto só é lido quando a dica abre (e enquanto ela está
  aberta); a barra não tem binding no tooltip, então um app que troca o tooltip a cada segundo não redesenha a
  barra (noctalia #5292).
- **FR-016** Nenhuma chamada ao app trava a barra. Menu que demora mostra o anel; sem resposta em 3 s, mostra
  "No answer from the app.". O relógio continua andando durante tudo isso.
- **FR-017** Ícone que não carrega cai no quadrado do jogo com a inicial do app; nenhum erro de QML no log.
- **FR-018** Os ícones seguem a opção Tray icons: Ink (o shader duotone do `AppIcon`, padrão) ou Original
  color.
- **FR-019** SYSTEM › Top bar › Hidden icons é uma lista viva dos apps que estão na bandeja agora mais os já
  escondidos, cada um com Show/Hide. O que se esconde fica guardado pelo `id` do app na pasta de estado do
  produto e vale depois de reiniciar.

**Mídia**

- **FR-020** Com um player tocando ou pausado, a direita da barra começa com o bloco de mídia: o botão ▶/❚❚
  desenhado em tinta (sem glifo de fonte nem asset) e "Artista — Faixa" num `ScrollingLabel` de largura
  máxima fixa em px de jogo (proposta: 260). Sem player, ou só players parados, o bloco não existe. Título e
  artista são observados cada um por si, não só na troca de faixa: o artista que chega depois do título
  aparece (Players.qml do Caelestia). Player parado e sem título fica escondido; nenhum texto vira "Unknown"
  (Ambxst #248). O smoke com Firefox e Chromium no lab confere pausar e esconder (dux #3795).
- **FR-021** O botão chama `togglePlaying()`; se o player não aceita (`canTogglePlaying` falso), fica apagado.
- **FR-022** O player mostrado só muda por ação explícita (a escolha no painel) ou quando o atual para ou some
  (end-4 #3099, caelestia #1351). Aí passa pra um que esteja tocando (ou, sem nenhum, pro último pausado). Um
  evento de outro player (faixa nova, volume, metadado) não muda o player mostrado. Na partida do shell, o
  primeiro é o que estiver tocando.
- **FR-023** Clique no texto abre o painel de mídia (US5): capa, título, artista, álbum, progresso com o tempo,
  anterior / play-pause / próxima, a linha de escolha do player quando há mais de um. Botões que o player não
  aceita ficam apagados. Clique no `Meter` busca (`canSeek`); durante o seek, a posição mostrada é a pedida
  e não é sobrescrita pela antiga até o player confirmar (caelestia #1485, noctalia #3724). Clique no nome
  do player chama `raise()` (`canRaise`).
- **FR-024** A capa segue a opção Cover: Ink (duotone, padrão) ou Original color. Ela é recarregada a cada
  troca de faixa, não só quando a URL muda (dux #4418); URL vazia, arquivo apagado ou falha viram o quadrado
  do jogo (noctalia #5533); a proporção da imagem é preservada, sem achatar (noctalia #5552).
- **FR-025** O progresso só é acompanhado (atualizado uma vez por segundo) enquanto o painel está aberto. Com
  ele fechado, nada da mídia roda em laço: nenhum relógio, nenhuma animação. Uma posição só, num serviço só,
  pra barra e painel (end-4 #3569). O `hud dump` diz se o relógio da posição está rodando.
- **FR-026** A opção Now playing tem Right (padrão) e Off. Não existe Center: o centro é do relógio e do clima.

**Clima**

- **FR-027** Com Weather On e uma cidade escolhida, o bloco do centro mostra, depois da hora, o ícone da
  condição (8 formas próprias em tinta, tabela em "O clima") e a temperatura atual arredondada, com a unidade
  ("23°C"). −0 é mostrado como 0 (end-4 #3091). A dica diz a cidade, a condição por extenso e a hora da
  última atualização.
- **FR-028** A previsão vem do Open-Meteo (`api.open-meteo.com/v1/forecast`), a cada 15 min, e logo depois de
  escolher a cidade, de trocar a unidade ou de ligar o Weather. Um pedido só por vez, compartilhado por todas
  as barras.
- **FR-029** SYSTEM › Top bar › City: a pessoa digita o nome; Enter busca no geocoding do Open-Meteo
  (`geocoding-api.open-meteo.com/v1/search`) e mostra até 10 resultados (nome, região, país) numa lista que
  cabe na área e rola por linha inteira; a escolhida é guardada (nome, latitude, longitude, fuso) na pasta de
  estado do produto. Nada é buscado enquanto a pessoa digita, só no Enter. A cidade escolhida é intocável: só
  a própria linha City troca ou apaga; mudar outras opções, `settings reset` de outra linha, um update e
  reiniciar o shell não mexem nela, e a busca nunca troca a escolha por um palpite (dux #4107, noctalia #4003,
  caelestia #1048). Uma escrita que falha (pasta de estado sem permissão) aparece na linha, não some calada
  (Ambxst #167).
- **FR-030** Sem cidade, nenhum pedido sai; o lugar do clima mostra um traço, e o clique nele abre o menu em
  SYSTEM › Top bar com o cursor na linha City.
- **FR-031** Sem rede ou com o serviço fora do ar, fica o último valor (guardado também pra próxima partida).
  Tentativas com espera crescente (1, 2, 4, 8 min, depois a cada 15). Depois de 1 h sem atualizar, o valor
  ganha a marca de "velho". O log tem no máximo um aviso por sequência de falhas e uma linha quando volta.
  Pedido sem resposta em 10 s desiste. Resposta estranha conta como falha.
- **FR-032** Units: °C (padrão) ou °F; a unidade vai no pedido (`temperature_unit`), sem conversão no shell.
- **FR-033** Weather: On (padrão) ou Off. Off tira o clima da barra e não faz pedido nenhum.
- **FR-034** Privacidade: os únicos hosts que o clima contata são `api.open-meteo.com` e
  `geocoding-api.open-meteo.com` (mais `ipinfo.io`, só se Location em Automatic existir e estiver escolhido,
  pergunta 1). Os únicos dados enviados são as coordenadas, as variáveis pedidas e a unidade (ou o nome
  digitado, na busca). Nenhum identificador, nenhuma telemetria, nenhum cookie guardado. Os pedidos levam um
  User-Agent próprio e genérico, só com o nome e a versão do produto (ex.: `YoRHa-Shell/0.2`), sem usuário,
  máquina nem nada pessoal: o Open-Meteo devolve 403 pro User-Agent padrão do curl (weather/Panel.qml do
  Omarchy).
- **FR-035** Os endereços só mudam por `YORHA_WEATHER_URL` e `YORHA_GEOCODING_URL`, variáveis só de teste,
  pro `weather-fake` do lab. Nenhuma opção do SYSTEM troca o host.
- **FR-036** A atribuição do Open-Meteo (CC BY 4.0) entra no `CREDITS.md` e numa linha de ajuda no fim da
  categoria Top bar ("Weather data by Open-Meteo.com (CC BY 4.0).").
- **FR-037** Cartão de previsão (US7, P3): clique no clima abre, embaixo do bloco do centro, a cidade, a
  condição por extenso, a sensação térmica, máxima e mínima de hoje e dos próximos 3 dias, e a hora da última
  atualização. Os dados extras vêm no mesmo pedido de 15 min (`daily=…`), sem pedido a mais. Se a US7 for
  cortada, o clique no clima com cidade não faz nada.

**Ajustes, fixtures e limites**

- **FR-038** SYSTEM ganha a categoria Top bar, logo depois de Appearance, com: Top bar height e Bar contrast
  (as linhas de hoje, que saem de Appearance com as mesmas chaves, sem migração de valor), Window title (On/Off,
  padrão On), Tray (On/Off, padrão On), Tray icons (Ink / Original color, padrão Ink), Hidden icons (FR-019),
  Now playing (Right / Off, padrão Right), Cover (Ink / Original color, padrão Ink), Weather (On/Off, padrão
  On), City (FR-029), Units (°C / °F, padrão °C) e a linha de ajuda do crédito (FR-036). Se o dono aceitar o
  item (b) da pergunta 1, entra também Location (City / Automatic, padrão City).
- **FR-039** Os serviços de bandeja, mídia e clima aceitam fixture (domínios `tray`, `media` e `weather`), nos
  dois perfis. Com fixture, nada é lido do D-Bus, nenhum comando sai pros apps e nenhum pedido de rede sai.
- **FR-040** Nada desta spec chama `hyprctl` nem o compositor direto, instala pacote ou edita config da
  pessoa. Nenhuma dependência nova obrigatória (bandeja e mídia vêm no Quickshell 0.3.2; o pedido HTTPS usa o
  que o Qt ou o sistema base já têm).
- **FR-041** Sem som de digitação (também na linha City); o anel `Loading_Circle` é a única animação de
  carregar (também na busca de cidade); texto cortado rola.
- **FR-042** Nenhum erro ou aviso de QML no `ui.log` em todos os cenários acima, incluindo app que some no
  meio, menu que não responde e clima sem rede (fora o aviso único da FR-031, marcado `expected-warn`). Os
  estados vazio e de erro de bandeja, mídia e clima são desenhados (traço, quadrado do jogo, texto de motivo);
  nenhum texto na tela é "undefined", "NaN", "null" ou vazio no lugar de um valor (caelestia #1559).
- **FR-043** Cada painel novo (menu da bandeja, lista do `+N`, dica, painel da mídia, cartão do clima, lista
  de cidades) nasce num `LazyLoader`: só existe enquanto está aberto e é destruído ao fechar. As imagens
  (ícones, capas) usam um cache limitado, sem crescer com o uso (serpantinum #505).

### Key Entities

- **Bloco do centro:** relógio e clima, com caixa de largura fixa, centralizado na tela.
- **Item da bandeja:** um app que publicou um StatusNotifierItem. Tem `id` (a chave pra esconder e ordenar),
  nome, ícone, status, dica e, talvez, um menu.
- **Menu do app:** uma árvore de linhas (texto, ícone, separador, marcar, apagada, submenu) que o app manda
  por D-Bus e pode mudar enquanto aberto.
- **Player:** um app que publicou MPRIS. Tem nome, faixa (título, artista, álbum, capa, duração), estado e o
  que ele aceita.
- **Cidade:** nome, região, país, latitude, longitude e fuso, escolhida na busca.
- **Leitura do clima:** temperatura, unidade, código WMO, dia ou noite, hora da leitura (e, pro cartão, a
  previsão de 4 dias). A última fica guardada.
- **Escolhas guardadas:** os `id` escondidos, a cidade, a última leitura do clima e as opções da categoria
  Top bar, na pasta de estado do produto. A escolha do player no painel não é guardada.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001** Em 1920×1080, 2048 lógicos (perfil hidpi) e 2560×1440, o centro do bloco do meio fica a ± 1 px
  físico do centro da tela, e a caixa dele é idêntica em todos os casos da US1 (título, áreas, 0 a 12 ícones,
  mídia, segundos).
- **SC-002** Nos três tamanhos, com 5 áreas, bateria, mídia, LOG e 12 itens, sem UPDATE: nenhuma caixa do
  `hud dump` se sobrepõe, leituras (inteiras ou compactas) e relógio aparecem sem corte, `widthFit` = 1, e o
  número de ícones à vista bate com a conta de "O espaço" (± 1). Em 2560, as leituras não ficam compactas.
- **SC-003** Um item de bandeja aparece e some em até 1 s depois de o app registrar ou sair (medido pelo
  `hud dump` a cada 100 ms na `check-021`). Com 6 itens, um deles trocando ícone e status a cada segundo e
  outro trocando o tooltip a cada segundo: nenhum ícone muda de caixa no `hud dump` e a barra não redesenha
  pelo tooltip (rajada do `lab/burst` sem mudança fora do ícone que trocou). Reiniciando o shell com o
  `sni-test` nos dois modos e o `nm-applet` no ar, o resultado de cada um fica registrado (FR-008).
- **SC-004** O menu do app abre em até 150 ms depois do clique direito quando o app responde na hora, e o anel
  aparece em até 150 ms quando não responde. Com um menu que nunca responde, o relógio da barra continua
  mudando a cada segundo (medido em rajada do `lab/burst`). Com duas telas, a segunda em x ≠ 0, o menu abre
  com a borda de cima a menos de 2 px da barra e horizontalmente dentro da caixa do ícone ou encostado na borda
  direita daquela tela (`hud dump`).
- **SC-005** Play/pause chega no player em até 300 ms (o `playerctl status` muda), em 10 cliques seguidos sem
  falha. Com um player tocando e o painel fechado, o CPU do shell sobe no máximo 1 ponto percentual em relação
  a sem player (média de 60 s, relatório do `lab/perf`). Com dois `mpris-fake`, o segundo emitindo eventos a
  cada 2 s por 1 min, o bloco não sai do primeiro; depois de um seek, as leituras do progresso nos 3 s
  seguintes nunca ficam antes do ponto pedido; nos modos de capa (mesma URL, apagada, não quadrada) e de
  artista tarde, o `hud dump` e o screenshot mostram o esperado. Smoke com Firefox e Chromium: pausa pelo botão
  e some parado e sem título.
- **SC-006** Clima: com o `weather-fake`, o valor aparece em até 2 s depois de escolher a cidade; em 1 h com
  o intervalo normal, saem exatamente 4 pedidos de previsão; sem cidade ou com Weather Off, 0 pedidos em 30
  min; o log do servidor nunca mostra outro dado além de coordenadas, variáveis e unidade (ou o nome, na
  busca), e o User-Agent é o do produto, igual em todos os pedidos. Depois de mudar 5 outras opções da Top
  bar, rodar `settings reset` numa delas e reiniciar o shell duas vezes, a cidade é a mesma. Com o servidor
  respondendo −0,3, a barra mostra "0°C".
- **SC-007** Clima sem rede por 2 h (servidor fora do ar): o último valor fica, a marca de "velho" aparece
  depois de 1 h, o `ui.log` tem 1 aviso só, e quando o servidor volta o valor novo aparece em até 1 min depois
  da tentativa seguinte.
- **SC-008** Todo menu e lista desta spec (menu de 40 linhas, lista do `+N`, Hidden icons, resultados da busca
  de cidade) mostra a primeira e a última linha inteiras depois de ir ao fim pelo teclado e de girar a roda
  (`cut` e `cutBottom` falsos).
- **SC-009** `lab/check-021` PASS nos perfis 1080 e hidpi; check-003, check-019 e as checks da barra sem FAIL
  novo (as que conferem a posição do relógio e das leituras são atualizadas pro layout novo, e a mudança fica
  registrada no plano); `ui.log` sem WARN/ERROR novo.
- **SC-010** Homologação do dono, depois da release que trouxer a spec: Steam e Discord na bandeja da máquina
  dele, com o menu funcionando; o navegador (ou outro player) no bloco de mídia; o clima da cidade dele no
  centro.
- **SC-011** Memória: num teste longo da `check-021` (1 h; 500 ciclos de abrir e fechar o menu da bandeja, a
  lista do `+N`, o painel da mídia e o cartão do clima, com troca de faixa e de capa a cada ciclo), o RSS do
  shell no fim fica a no máximo 10% (ou 20 MB, o que for maior) do RSS depois do primeiro ciclo, e com os
  painéis fechados o `hud dump` diz que nenhum deles existe (serpantinum #505). Medido no `lab/perf`.

## Assumptions

- Os apps de bandeja instalados na máquina do dono (Steam, Discord, EasyEffects; conferido no `pacman -Q` em
  01.12) publicam SNI, e o navegador dele publica MPRIS, como faziam no Serpantinum.
- O Open-Meteo continua grátis e sem chave pra uso não comercial, com limite bem acima de 96 pedidos por dia.
  Se mudar, o clima cai no caso "serviço fora do ar" sem quebrar nada.
- A imagem do lab pode ganhar `python-gobject` (ou equivalente) e `playerctl` pros programas de teste; isso é
  do lab, não do produto.
- A barra continua uma faixa só, sem segunda linha.
- As larguras estimadas (clima, ícone, LOG, UPDATE, mídia) são confirmadas na galeria antes do código; a
  tabela de "O espaço" é refeita com os números medidos no plano.
- O código só começa depois da 0.1.0 (regra "release primeiro").

## O que fica de fora

- Clique no relógio (o calendário é uma feature própria, a 5 da fila).
- Alertas de clima, radar, qualidade do ar, várias cidades, previsão por hora.
- Localização pelo GPS ou pelo Wi-Fi (geoclue).
- Bandeja XEmbed (apps antigos, Wine). Quem precisar usa um tradutor por conta própria.
- Teclas de mídia: continuam na config da pessoa (o dono já usa `playerctl` no `hyprland.lua` dele).
- OSD ou transmissão do Pod na troca de faixa.
- Letra da música, visualizador de áudio (cava), fila, playlist, shuffle e loop.
- Volume por player (fica com a ideia CS-25, do mixer).
- Mídia e clima na tela de bloqueio.
- Impedir o descanso de tela enquanto toca (fica com a ideia de idle por mídia).
- Abrir janelas de apps ou mudar de área pelo compositor a partir da bandeja.
- Uma aba MEDIA no menu de pausa (o painel da US5 cobre o uso agora).

## Perguntas pro dono

1. **Como o clima sabe a sua cidade?** (a) Você digita a cidade uma vez em SYSTEM › Top bar › City e escolhe
   na lista; (b) além disso, uma opção Location: Automatic, que acha a cidade pelo IP no `ipinfo.io`.
   **Recomendo (a), sem o (b)**: nenhum pedido sai do PC antes de você digitar, acerta a cidade, e nenhum
   serviço de fora recebe o seu IP. O automático costuma errar a cidade (VPN, operadora) e manda o IP pra mais
   uma empresa. *01.12: o coordenador avisou o dono que segue com (a), salvo objeção.*
2. **Os ícones da bandeja em tinta ou nas cores dos apps?** **Recomendo tinta (Ink) como padrão**, com Original
   color na opção Tray icons: é o que combina com a barra bege e com o padrão de APPS. Em 17 px, alguns ícones
   coloridos podem ficar menos reconhecíveis em tinta; a galeria mostra os dois antes do código.
3. **O painel de mídia (capa, progresso, anterior/próxima, troca de player) entra nesta spec ou fica pra
   depois?** **Recomendo entrar, como P2**: sai depois das P1 e não segura a bandeja.
4. **Quando a direita aperta (o seu monitor Dell de 1920, com música e LOG), o que cede primeiro: as
   barrinhas das leituras ou os ícones da bandeja?** Sem ceder nada, em 1920 cabe só 1 ícone + `+N`, e com o
   LOG à vista nem isso (a barra inteira encolheria). **Recomendo as barrinhas**: as leituras ficam "CPU 23"
   (sem o medidor) só enquanto falta espaço, e assim cabem os 8 ícones; no notebook e em telas largas nada
   muda. A outra saída é deixar as leituras sempre inteiras e mostrar poucos ícones + `+N` em 1920.
5. **As teclas de mídia continuam na sua config, ou o produto passa a oferecer os binds (play/pause, próxima,
   anterior) no arquivo que você inclui?** **Recomendo deixar de fora agora**: as suas já funcionam com
   `playerctl`, e mexer nisso pede teste no seu `hyprland.lua`.
