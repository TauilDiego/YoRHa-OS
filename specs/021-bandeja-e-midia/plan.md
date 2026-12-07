# Implementation Plan: barra nova (bandeja com gaveta, relógio e clima no meio, ícones de estado, a janelinha)

**Branch**: `021-bandeja-e-midia` | **Date**: 2026-12-04 | **Spec**: [spec.md](spec.md)

**Input**: `specs/021-bandeja-e-midia/spec.md` (aprovada pelo dono em 03.12: "specs têm minha aprovação. depois de usar no dia a
dia eu vejo ajustes")

**Status**: aprovado. Em 06.12 o dono disse "segue os planos de implementação": as perguntas P1–P4 ficam decididas pela
recomendação (ver "Lacunas e perguntas pro dono"), revisáveis por ele. [tasks.md](tasks.md) gerado em 06.12. Código só depois da
0.1.0 (regra "release primeiro"); a frente 0 (sondagens e esqueletos) pode rodar antes, só no lab.

## Summary

A barra passa a ter três blocos: à esquerda as abas e o título (alinhado à esquerda); no meio da tela, fixo, o relógio e o clima;
à direita o UPDATE (só com versão nova), a bandeja (setinha da gaveta e fixados) e os ícones de estado. Saem CPU, RAM, VOL, BAT e
o contador LOG. Tudo que pendura da barra é uma peça só, a **janelinha**: o cartão do menu, colado embaixo do gatilho, com a
grade, os triângulos e a montagem do menu, sem escurecer nada. Nesta spec ela serve DATE, UPDATE, TRAY e o menu de cada app da
bandeja; a 023 pluga nela SOUND, NETWORK, BLUETOOTH e POWER.

As decisões de desenho (detalhes em [research.md](research.md)):
- **A barra vira três blocos com donos separados** (FR-001 a FR-008): `Hud.qml` só faz a conta do espaço e põe três filhos:
  `HudLeft` (abas e título), `HudCenter` (relógio de largura fixa e o `WeatherView`) e `HudRight` (`UpdateTag`, `TrayArea`,
  etiquetas, `StatusIcons`). O centro é posto em `width/2`, nunca entre vizinhos (R1). O `widthFit` de hoje continua como último
  recurso, só com a gaveta fechada.
- **Os ícones de estado leem um serviço novo e fino**, `BarStatus.qml`, que só traduz o que `Audio`/`SysAudio`, `Network`,
  `Bluetooth`, `Battery`/`SysPower` e `Compositor.keyboardLayouts` já têm em `{ kind, state, level, text }`, mais o domínio de
  fixture `status` (FR-014, FR-069). Nenhum laço novo de consulta (R5). O `Telemetry.qml` (CPU/RAM) sai do shell: era só da barra.
- **A janelinha é um controlador e uma camada** (FR-016 a FR-024): `services/Popups.qml` (qual está aberta, em que tela, ancorada
  onde, em que fase) e `popup/BarPopupLayer.qml` (um `LazyLoader` com uma `PanelWindow` transparente por tela, camada `Overlay`,
  que pega o clique fora e não passa pro app; só a tela da janelinha desenha o cartão). O cartão é `popup/BarPopupCard.qml`, novo,
  feito com o `TriangleReveal` e as peças do `ds` que o menu já usa. Não estende o `PopupFrame` (R2): ele é o painel grande com
  escurecer, abas e rodapé do menu, e mexer nele arrisca a 013. O conteúdo de cada janelinha é um componente registrado por `kind`
  ([contracts/janelinha.md](contracts/janelinha.md)), que é o contrato que a 023 usa.
- **A bandeja** (FR-025 a FR-040): `services/Tray.qml` sobre `SystemTray.items` do Quickshell, com o estado Pinned / Drawer / Hidden
  por `id` em `$XDG_STATE_HOME/yorha-shell/tray.json`; `hud/TrayArea.qml` (setinha, fixados, gaveta animada); o menu do app é
  desenhado pelo shell a partir do `QsMenuOpener` dentro da janelinha (sem faixa de título); `display()` nunca é usado.
- **O clima** (FR-049 a FR-059, FR-084): `services/Weather.qml`, um pedido por vez pra todas as barras, por `curl` num `Process`
  (User-Agent do produto, `--max-time`, `--proto =https`, sem cookie; o `curl` já vem com o `pacman`, nenhuma dependência nova; R7).
  Local: Automatic (cadeia de IP, uma volta por partida) ou City (busca do Open-Meteo). Cache do último local e da última leitura
  em `$XDG_STATE_HOME/yorha-shell/weather.json`. Ícones: 8 glifos próprios em tinta.
- **SYSTEM › Top bar** (FR-068): categoria nova logo depois de Appearance; Top bar height e Bar contrast mudam de categoria com as
  mesmas chaves. Duas peças novas no SYSTEM, no molde dos painéis da 020: `settings/TrayAppsPane.qml` (as linhas dos apps, as
  mesmas da TRAY) e a linha City com campo de texto e lista de resultados (`settings/CityPane.qml`, R10).

## Technical Context

**Language/Version**: QML / JS (Qt 6.12), Quickshell 0.3.x (lab em 0.3.2; o produto exige ≥ 0.3.1, ver R3); Bash e python3 só no lab

**Primary Dependencies**: `Quickshell.Services.SystemTray` (`SystemTray`, `SystemTrayItem`), `Quickshell` (`QsMenuOpener`,
`QsMenuEntry`), `Quickshell.Wayland` (`WlrLayershell`), `Quickshell.Io` (`Process`, `FileView`); os serviços da 017/019/020
(`Lock`, `Audio`, `SysAudio`, `Network`, `Bluetooth`, `Battery`, `SysPower`, `SysNight`, `Compositor`, `Updater`); o
`TriangleReveal` e o shader da 013; `curl` (já presente: dependência do `pacman`). Nada novo em `system/deps` (FR-070)

**Storage**: `settings.json` (`SettingsState`) ganha as chaves da Top bar (`bar.windowTitle`, `bar.tray`, `bar.trayIcons`,
`bar.popupOpenOn`, `bar.popupTriangles`, `bar.popupPace`, `weather.enabled`, `weather.location`, `weather.units`); a altura e o
contraste continuam `shell.barHeight` e `barContrast`. Arquivos novos na pasta de estado: `tray.json` (estado por `id`) e
`weather.json` (cidade de City, último local do IP, última leitura). Escritas atômicas, como o `network.json` da 020

**Testing**: `lab/check-021` nova (blocos `lab/021/block-*.sh`), com `sni-test`, `weather-fake`, `ipgeo-fake` e `click-catcher`
dentro da VM; as checks da barra atualizadas pro layout novo (u1, 004, 008, 013, 019); perfis 1080 e hidpi (1,25); `hypr-iso`
(0.56.2) e `hypr-057` (0.57); tudo com `lab/perf`

**Target Platform**: Arch, Hyprland 0.56 e 0.57 com config em Lua. Niri e Mango ficam pro adaptador deles (o layer-shell e a
bandeja não dependem do compositor; o layout do teclado vem da fachada `Compositor`)

**Project Type**: UI de desktop (shell Quickshell)

**Performance Goals**: papel da janelinha em até 450 ms do clique, troca em até 400 ms (SC-012); menu do app em até 150 ms até o
papel (SC-004); item da bandeja em até 1 s (SC-003); ícone de estado em até 1 s (SC-015); gaveta 200 + 250 ms (SC-014); clima em até
2 s (City) ou 3 s (Automatic) (SC-006); nenhuma chamada a app ou à rede para a linha principal mais de 100 ms (FR-032; portão G1)

**Constraints**: o bloco do meio no centro da tela a ± 1 px físico em todos os casos (SC-001); nada escurece (SC-012); nenhuma
superfície presa depois de fechar ou de matar o shell (FR-023); janelinhas, dica e lista de cidades num `LazyLoader` (FR-073); com
fixture, nada de D-Bus, de comando nem de rede (FR-069); só os hosts da FR-056; nada de `hyprctl` direto (adaptador); log sem
WARN/ERROR fora dos `expected-warn` da FR-053 e da FR-084; nada roda na máquina do dono

**Scale/Scope**: 62 requisitos ativos (FR-001 a FR-084, menos os movidos), 8 histórias ativas, 4 serviços novos (`Tray`, `Weather`,
`BarStatus`, `Popups`), 1 serviço removido (`Telemetry`), ≈ 12 arquivos novos de UI (`hud/`, `popup/`, `settings/`), 1 categoria
nova em SYSTEM (12 linhas e a ajuda), 1 check nova e 6 checks antigas ajustadas

## Constitution Check

*GATE: passa antes da pesquisa e depois do desenho.*

| Princípio | Como o plano cumpre |
|---|---|
| I. Sistema do dono | Sondagens e testes só em VM, incluindo os pedidos de rede ao Open-Meteo e aos serviços de IP (feitos de dentro da VM). A leitura do Quickshell foi pelos `.qmltypes` e pelo código, sem rodar nada no host. A homologação (SC-010) é do dono, depois da release que trouxer a spec |
| II. Sistema visual | A bandeja só lê o que os apps publicam e manda as ações deles; os ícones leem e mudam som em tempo de execução pelos serviços da 019/020 (permitido desde a 2.2.0); nada é instalado, nada do sistema ou da pessoa é editado. O clima são pedidos HTTPS do próprio shell, desligáveis (Weather: Off), com precedente no aviso de versão (014/015). A check confere o `sha256sum` do `hyprland.lua` da VM antes e depois |
| III. Padrões e usuário | Tudo que a pessoa escolhe (estado dos apps, Location, cidade, opções) fica na pasta de estado do produto; o padrão vale só na primeira vez (FR-074); nenhuma migration de valor (as duas linhas que mudam de categoria mantêm a chave). Um update nunca reescreve `tray.json` nem `weather.json` (a check prova com `yorha update` na VM) |
| IV. Evidência | Cada cenário nomeia a evidência (`hud dump`, logs do `sni-test`, do `weather-fake` e do `ipgeo-fake`, screenshot, `lab/burst`); cada rodada em `lab/perf`; o resultado da FR-025 entra na spec antes do código |
| V. Spec antes de código | Spec aprovada em 03.12; este plano espera o OK do dono; o portão G1 (menu de app que trava a linha principal) volta pro coordenador antes do código |
| VI. Paralelo com contrato antes | Frente 0 faz as sondagens e congela o contrato ([contracts/](contracts/)); A (barra e estado), B (janelinha, DATE, UPDATE), C (bandeja) e D (clima) em paralelo, com arquivos separados; junção no fim |
| VII. Simplicidade | Nenhum processo próprio, nenhum ajudante novo. A janelinha é uma peça só pra sete conteúdos. O `Telemetry` sai. Abstração nova só onde há duas necessidades concretas (o registro de conteúdo por `kind`: 021 e 023) |
| Restrições (adaptador, marcas, licença, segredos) | O layout do teclado e a tela em foco vêm da fachada `Compositor`. Nada do jogo (os glifos são desenhados aqui). Open-Meteo (CC BY 4.0) e os serviços de IP no `CREDITS.md` e no README (FR-058). Nenhuma chave: os serviços escolhidos não têm |

Sem violações. Nenhuma linha em Complexity Tracking.

**Depois do desenho:** o mesmo. Dois pontos podem pedir mais e, se a sondagem pedir, voltam pro coordenador e pro dono como
decisão: (1) um menu de app que trava a linha principal (G1, R4) e (2) a janelinha que não chega ao papel em 450 ms nascendo num
`LazyLoader` (J4, R2), que poria a FR-073 contra a SC-012.

## Project Structure

### Documentation

```text
specs/021-bandeja-e-midia/
├── spec.md, para-spec-widgets.md
├── plan.md, research.md, data-model.md, quickstart.md
├── sondagem.md          # resultado da frente 0 (T1–T5, J1–J4, E1–E3, W1–W4, G), antes do código
├── contracts/           # janelinha.md, servicos.md, ipc-dump-e-fixtures.md, catalogo.md
└── tasks.md             # depois da aprovação do plano
```

### Source Code

```text
shell/hud/Hud.qml                          # MUDA: só a conta do espaço e os três blocos; sai ReadingView, readings, LogCounter (FR-001..008)
shell/hud/HudLeft.qml                      # NOVO: TabBar + título alinhado à esquerda, encolhe e some antes do vão (FR-004)
shell/hud/HudCenter.qml                    # NOVO: relógio de largura fixa + vaga do clima; posto em width/2 (FR-002, FR-003)
shell/hud/HudRight.qml                     # NOVO: UpdateTag, TrayArea, etiquetas AWAKE/NIGHT, StatusIcons (FR-001, FR-015)
shell/hud/StatusIcons.qml                  # NOVO: os 5 ícones, roda e clique direito no som, dica, placa e haste (FR-009..013)
shell/hud/StatusGlyph.qml                  # NOVO: os glifos 16×16 em tinta (Shape), um por tipo × estado (FR-009, FR-010)
shell/hud/TrayArea.qml                     # NOVO: setinha, fixados, gaveta animada, marca de alerta (FR-029, FR-030, FR-036, FR-037, FR-040)
shell/hud/TrayIcon.qml                     # NOVO: um item (AppIcon Ink/Original, fallback com a inicial, cliques, dica) (FR-026, FR-031, FR-033, FR-034)
shell/hud/WeatherView.qml                  # NOVO: glifo + temperatura em caixa fixa, traço, marca de velho (FR-049, FR-052, FR-053)
shell/hud/WeatherGlyph.qml                 # NOVO: os 8 glifos do clima + o quadradinho vazado (seção "O clima")
shell/hud/LogCounter.qml                   # SAI (FR-015, FR-061)
shell/hud/UpdateTag.qml                    # MUDA: o clique abre a janelinha UPDATE quando ela existe (FR-062)
shell/popup/BarPopupLayer.qml              # NOVO: LazyLoader + Variants de PanelWindow por tela; clique fora; teclado (FR-017, FR-019, FR-021, FR-023)
shell/popup/BarPopupCard.qml               # NOVO: o cartão (faixa, corpo, sombra dura, rodapé), abrir/trocar/fechar (FR-016, FR-018, FR-020, FR-022)
shell/popup/BarPopupStem.qml               # NOVO: a placa e a haste do gatilho (160/120 ms) (FR-013)
shell/popup/contents/DatePopup.qml         # NOVO: mês + previsão de 4 dias (FR-060)
shell/popup/contents/UpdatePopup.qml       # NOVO: versão, notas, Update now (FR-062)
shell/popup/contents/TrayPopup.qml         # NOVO: os apps com Pinned/Drawer/Hidden (FR-038)
shell/popup/contents/TrayMenu.qml          # NOVO: o menu do app pelo QsMenuOpener, submenu, anel, "No answer" (FR-027, FR-028, FR-032)
shell/popup/contents/Registry.qml          # NOVO: kind → Component (o ponto em que a 023 pluga as dela)
shell/services/Popups.qml                  # NOVO: o controlador da janelinha (contracts/janelinha.md)
shell/services/Tray.qml                    # NOVO: SystemTray + estado por id + fixture `tray` (contracts/servicos.md)
shell/services/Weather.qml                 # NOVO: local (Automatic/City), previsão, cache, espera crescente, fixture `weather`
shell/services/BarStatus.qml               # NOVO: o estado dos ícones a partir dos serviços + fixture `status`
shell/services/Battery.qml                 # MUDA: tempo restante e até encher (UPower timeToEmpty/timeToFull; item S1 da 023)
shell/services/Telemetry.qml               # SAI (só a barra usava)
shell/services/qmldir                      # registra Popups, Tray, Weather, BarStatus; tira Telemetry
shell/services/Settings.qml, SettingsModel.qml   # as chaves da Top bar; `openSystemAt(category, rowId)` (cursor na linha City/Location)
shell/settings/SettingsPage.qml            # MUDA: liga os dois painéis novos (molde do `pane` da 020)
shell/settings/TrayAppsPane.qml            # NOVO: SYSTEM › Top bar › Tray apps (as mesmas linhas da TRAY)
shell/settings/CityPane.qml                # NOVO: a linha City (campo de texto, Enter busca, lista de resultados)
shell/shell.qml                            # instancia BarPopupLayer; IpcHandler `popup`, `tray`, `weather`; `hud dump` com os campos novos
shell/strings/Strings.qml                  # Strings.bar.*, Strings.popup.*, Strings.tray.*, Strings.weather.*, Strings.settings.topbar.*
shell/fixtures/settings-default.json       # categoria `topbar` depois de `appearance`; Appearance perde 2 linhas; descrições de Volume/Mute/DND sem "a barra mostra"
shell/fixtures/{tray,weather,status}-*.json # os estados das histórias (contracts/ipc-dump-e-fixtures.md)
shell/ds/Tokens.qml                        # motion: popupStem 160/120, popupSlide 150, drawerOpen 200, drawerClose 135, drawerStagger 33; tamanhos da barra
shell/gallery/…                            # entradas: barra nas 4 larguras, glifos, gaveta, janelinha em cada fase
system/hypr/yorha-shell.lua                # só se o dono quiser atalhos (pergunta P4); senão nada muda
CREDITS.md, README.md                      # Open-Meteo (CC BY 4.0) e os serviços de IP (FR-058)
specs/001-yorha-base-hud/contracts/fixtures.schema.json, specs/003-settings-popup/contracts/settings.schema.json

YoRHa-OS-private/lab/ (branch lab-021)
├── provision-step tray                    # python-gobject, nm-applet, waybar (só pra convivência), na imagem da VM
├── guest/sni-test                         # itens de bandeja de teste, com log de cliques
├── guest/weather-fake, guest/ipgeo-fake   # servidores falsos (http.server) com log de pedidos
├── guest/click-catcher                    # janela que anota cada clique recebido (FR-019, FR-023, SC-013)
├── 021/sonda-*                            # as sondagens da frente 0
├── check-021, 021/block-{contrato,layout,status,tray,gaveta,menu,popup,robustez,clima,local,date-update,topbar,visual,memoria}.sh
├── check-u1, check-004, check-008, check-013, 019/block-{reads,audio,appearance}.sh   # ajustadas pro layout novo (SC-009)
└── README.md                              # as armadilhas que a frente 0 achar
```

**Structure Decision**: a barra continua em `shell/hud/`, agora com um arquivo por bloco e por peça, pra cada frente ter os seus. A
janelinha é uma pasta própria (`shell/popup/`, ao lado do `PopupWindow` do menu, de quem ela pega só o `TriangleReveal`), com o
controlador em `shell/services/Popups.qml`, porque a barra, a bandeja, o SYSTEM e a 023 falam com ele. Os dados novos são serviços
(`shell/services/`), no padrão de fixture de todos os outros.

## O desenho

### 1. A barra (frente A)

| Ponto | Decisão | Onde |
|---|---|---|
| Centro fixo | `HudCenter.x = round(width/2 − w/2)` alinhado à grade física (`Tokens.snap`). A largura `w` só depende do que ele tem: a caixa do relógio é a do texto mais largo (`8888.88.88 88:88:88` medido uma vez por fonte e escala) e a do clima é a de `−88°F` mais o glifo | FR-002, SC-001 |
| Esquerda | `HudLeft` vai da margem até `centro.x − vão`; o título encolhe com reticências e some (`visible: false`) quando sobra menos que o vão (18 px) | FR-004 |
| Direita | `HudRight` ancora à direita; a gaveta aberta cresce pra esquerda até `centro.x + w + vão` e, sem espaço, mostra só os ícones que cabem (os outros ficam na TRAY) | FR-005, FR-040 |
| `widthFit` | Mantido como hoje (só encolhe até caber), mas a `fitKey` passa a usar as larguras com a gaveta **fechada**: abrir a gaveta nunca dispara o encolher | FR-005 |
| Sem leituras | Sai o `Repeater` de `ReadingView` e o `LogCounter`. O `hud dump` perde `readings` e `log` e ganha `layout`, `status`, `tray`, `popup`, `weather` | FR-007, FR-008 |
| Ícones de estado | `StatusIcons` lê `BarStatus.icons` (lista já filtrada: o que não existe não entra), um `Repeater` com chave `kind`. Clique: `Popups.toggle(kind)` se a 023 registrou o `kind`, senão `shell.openSystemAt(categoria)` | FR-011, FR-012 |
| Roda no som | `WheelHandler` só no ícone de som: soma `angleDelta.y`, um passo a cada 120 (o touchpad acumula até um entalhe), `SysAudio.setLevel("volume", v ± passo)` limitado a 0..100 (o máximo do SYSTEM). O passo é a pergunta P1 | FR-012, SC-015 |
| Dica | `HoverHandler` + `Timer` de 500 ms; o texto vem de `BarStatus` na hora de abrir; some ao abrir uma janelinha | FR-012 |
| Etiquetas | `■ AWAKE` (Never sleep ligado) e `■ NIGHT` (`SysNight` ligado agora), no estilo do `UpdateTag`, antes dos ícones | FR-015 |
| Glifos | `StatusGlyph` desenha em `Shape` numa grade 16 × 16 de px de jogo × `s`, com as coordenadas arredondadas pro pixel físico (a regra das linhas finas); os desenhos partem do protótipo de 02.12 | FR-006, FR-009 |

### 2. A janelinha (frente B)

Contrato inteiro em [contracts/janelinha.md](contracts/janelinha.md); fases em [data-model.md](data-model.md).

| Ponto | Decisão | Onde |
|---|---|---|
| Uma por vez | `Popups.kind` é um só pra todas as telas | FR-019 |
| Janela | `BarPopupLayer`: `LazyLoader` ativo com `Popups.kind !== ""` ou fechando; um `Variants` sobre as telas; cada `PanelWindow` cobre a tela, `Overlay`, `exclusionMode: Ignore`, namespace `yorha-bar-popup`, sem cor. A máscara de entrada é a tela inteira **menos a faixa da barra**: a barra continua recebendo hover e cliques (outro gatilho troca; qualquer outro clique na barra fecha e faz o dele). Fora da barra e do cartão, o clique fecha e não passa | FR-019, FR-020, R2 |
| Teclado | Na tela da janelinha, `Exclusive` por 150 ms depois de cada abertura ou troca e `OnDemand` depois (frente B: na 0.56.2 o `Exclusive` parado pegava os cliques de todas as telas); a janela começa sob a barra, sem máscara; nas outras telas, None. O foco nunca prende o ponteiro | FR-021 |
| Posição | Centro do gatilho em coordenadas da **tela do clique** (`mapToItem(null)` na janela da barra, que já é local à tela), 6 px abaixo da barra, empurrado pra dentro com margem de 10 px; DATE centrada. Por atalho, a tela de `Compositor.focusedScreen` | FR-017 |
| Animação | Abrir: placa e haste (160) → grade (100) → triângulos (300, `TriangleReveal` recortado no cartão) → montagem (título digitando, valor, régua, linhas em cascata, rodapé, pipa). Trocar: 133 + 67 + 150 ms (OutCubic) sem triângulos. Fechar: triângulos 230, haste 120. Tempos novos em `Tokens.motion`. `Tokens.instant` (Reduce motion) faz tudo na hora | FR-018, FR-020, FR-022 |
| Opções | Popup triangles (Half 120 × 60 / Menu size 240 × 120 px de jogo: o tamanho da célula do shader), Popup pace (Proportional / Like the menu / Direct: escala dos tempos), Open on (Click / Hover: 250 ms parado abre, 500 ms fora fecha) | FR-018 |
| Bloqueio | `Popups` ouve `Lock.covering`: fecha na hora (sem animação) antes de a tela de bloqueio aparecer | FR-019 |
| Nada preso | Fechada, o `LazyLoader` destrói as janelas; matar o shell some com as superfícies (layer-shell é do processo). A sondagem J1 e a SC-013 provam | FR-023 |
| Linhas | As linhas são `OptionRow`/`ListItem` do `ds` (as do SYSTEM). Ligadas a um serviço, usam o mesmo provedor `sys.*` (a 023 usa isso) | FR-024 |
| Memória | Conteúdo e dica em `LazyLoader`; ícones da bandeja com `sourceSize` fixo e `cache` do Qt limitado | FR-073, SC-011 |

### 3. A bandeja (frente C)

| Ponto | Decisão | Onde |
|---|---|---|
| Itens | `Tray.items` = `SystemTray.items` sem os Passive, ordenados por `id` (`localeCompare`); `Repeater` com chave `id` em barra, gaveta e TRAY (via `ListModel` sincronizado por `id`, nunca índice) | FR-025, FR-029 |
| Estado | `Pinned` / `Drawer` (padrão) / `Hidden` por `id` em `tray.json`; apps ocultos que não estão no ar continuam listados na TRAY a partir do arquivo | FR-035, FR-038, FR-074 |
| Cliques | Esquerdo `activate()` (ou abre o menu se `onlyMenu`), direito abre o menu, meio `secondaryActivate()`, roda `scroll(delta, false)` | FR-026 |
| Dica | Lida do item só quando a dica abre (função, não binding); a barra não tem binding em `tooltip*` | FR-031, SC-003 |
| Menu | `TrayMenu` cria um `QsMenuOpener` com `menu: item.menu` só com a janelinha aberta; anel enquanto `children` está vazio; `Timer` de 3 s → "No answer from the app."; submenu como segunda janelinha de escolha, do lado que couber | FR-027, FR-028, FR-032 |
| Gaveta | Hover na setinha 150 ms → abre em 200 ms (33 ms entre ícones), folga de 300 ms ao sair → recolhe em 135 ms; aberta enquanto o menu de um ícone dela está aberto. Clique (esquerdo ou direito) na setinha → `Popups.toggle("tray")` | FR-036 a FR-038, SC-014 |
| Atenção | Quadradinho `alert` embaixo do ícone; na gaveta fechada, na setinha; oculto não marca | FR-030 |
| Ícone | `AppIcon` (shader duotone = Ink, ou sem shader = Original color), `fallback` com a inicial | FR-033, FR-034 |

### 4. O clima (frente D)

| Ponto | Decisão | Onde |
|---|---|---|
| Estados | `off`, `locating`, `no-location`, `ok`, `stale`, `no-data` (data-model) | FR-007 |
| Pedido | `curl -sS --proto =https --max-time 10 -A "YoRHa-Shell/<versão>" --no-progress-meter <url>` num `Process`, um por vez; nunca `-b`/`-c` (sem cookie). URLs só de `YORHA_WEATHER_URL`, `YORHA_GEOCODING_URL`, `YORHA_IPGEO_URLS` (teste) ou das constantes | FR-050, FR-056, FR-057, R7 |
| Previsão | `current=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=4&timezone=auto&temperature_unit=…`, mais `apparent_temperature` em `current` (a sensação térmica da DATE). A cada 15 min; logo depois de achar o local, trocar a unidade ou ligar | FR-050, FR-054, FR-060 |
| Falhas | Espera 1, 2, 4, 8 min, depois 15; resposta estranha (JSON quebrado, campo faltando, temperatura fora de −90..60 °C) é falha; um `expected-warn` por sequência de falhas e uma linha quando volta; velho depois de 1 h | FR-053 |
| Automatic | Uma volta por partida, no `Locate again` e uma vez quando a rede volta, se a última volta falhou (R8). Cadeia `ipapi.co` → `ipwho.is` (→ `ipinfo.io` se W2 aprovar), 5 s cada, um pedido por vez; falha = erro, 429, JSON quebrado, sem coordenadas ou fora da faixa. Resposta boa troca o local guardado | FR-084 |
| City | Enter busca (`/v1/search?name=…&count=10&language=en&format=json`), lista de até 10 (nome, região, país), escolher grava nome, lat, lon e fuso e passa a Location pra City. A cidade só muda pela linha City | FR-051, FR-059 |
| `−0` | `Math.round(t)` e `Object.is(r, −0) ? 0 : r` antes de escrever | FR-049 |
| Fixture | Domínio `weather`: estado, leitura, previsão e local prontos; com ela, nenhum `Process` de rede nasce | FR-069 |

### 5. SYSTEM › Top bar (frente 0 o catálogo; C e D os painéis)

Linhas, padrões e chaves em [contracts/catalogo.md](contracts/catalogo.md). Clicar no traço do clima abre SYSTEM › Top bar com o
cursor em City (ou Location): `shell.openSystemAt("topbar", "city")`, uma função nova ao lado do `openUpdates()` de hoje.

## Sondagens (frente 0, no lab, antes de qualquer código do shell)

Cada uma vira uma linha de `sondagem.md`, com a evidência. As de bandeja e janelinha usam um QML mínimo de prova rodado no `qs`
da VM, sem o shell do produto. As de rede rodam de dentro da VM. Detalhes e o que cada resultado muda em [research.md](research.md).

| # | Pergunta | Portão? |
|---|---|---|
| T1 | `SystemTray.items` com o `sni-test`: tempo até aparecer e sumir, `id` estável, Passive, ícone por nome, pixmap e quebrado (o que `icon` devolve) | Não |
| T2 | **FR-025:** reiniciar o `qs` com o `sni-test` nos dois modos (registra uma vez; registra de novo quando o vigia volta) e com o `nm-applet --indicator`: quem volta | Não; o resultado entra na FR-025 antes do código |
| T3 | `QsMenuOpener` com menu que demora 5 s e que nunca responde: a linha principal para? (maior intervalo entre quadros, 20×) Como saber que o menu "ainda não chegou"? | **G1**: parada > 100 ms → para e volta pro coordenador |
| T4 | `activate`, `secondaryActivate`, `scroll` e `triggered()` de uma linha chegam no log do `sni-test`; caixas de marcar e rádio vêm como `buttonType`/`checkState` | Não |
| T5 | Outro vigia no ar (Waybar) antes do shell: os ícones aparecem nos dois, nada quebra | Não |
| J1 | Janela `Overlay` transparente por tela: o clique fora (nas duas telas, a segunda em x ≠ 0) é pego e não passa pro `click-catcher`; a máscara deixa a barra receber; Exclusive vs OnDemand com Esc; `kill -9` no `qs` com ela aberta: o próximo clique chega no app | Não; decide o `keyboardFocus` |
| J2 | Ordem: `Lock.covering` → a janelinha some antes do primeiro quadro da tela de bloqueio (bloqueio por atalho e por inatividade) | Não |
| J3 | O `TriangleReveal` num cartão de 392 × 300 px em 1,25: arestas no pixel físico, recorte no cartão, sombra dura sem rebarba | Não |
| J4 | Do clique ao papel com a janela nascendo no `LazyLoader` (fria e já usada), 20×, nos dois perfis | Não; acima de 450 ms vira decisão (R2) |
| E1 | `Quickshell.Networking` fora do SYSTEM › Network (sem o laço de 2 s nem o scanner): sinal da rede conectada, cabo entrando e saindo, Wi-Fi desligado por `nmcli`, `rfkill` de fora, NetworkManager parado e de volta: quanto demora cada mudança chegar | Não; decide o que o `BarStatus` precisa (R5) |
| E2 | `UPower.displayDevice.timeToEmpty`/`timeToFull` com a bateria simulada; `Bluetooth` (aparelho conectado) com a página fechada | Não |
| E3 | Roda no ícone: `angleDelta` de mouse com entalhe e de touchpad na VM | Não |
| W1 | De dentro da VM: o Open-Meteo responde ao `curl` com `-A "YoRHa-Shell/0.x"` e dá 403 ao `curl` padrão? Formato de `current` e `daily` com `timezone=auto` | Não |
| W2 | Os serviços de IP (`ipapi.co`, `ipwho.is`, `ipinfo.io`): formato do JSON, HTTPS sem chave, limite do grátis, termos (uso em app open source, crédito pedido), se recusam o User-Agent do produto. Leitura dos termos + um pedido de cada, da VM | Não; fecha a cadeia (ordem final) |
| W3 | O `XMLHttpRequest` do QML consegue mandar outro User-Agent e desistir em 10 s? (só pra registrar por que o `curl`) | Não |
| W4 | Como saber que a rede voltou sem laço: `Networking.connectivity` (ou o equivalente do 0.3.x) muda de `none` pra `full` com cabo e Wi-Fi? | Não; decide o "quando a rede volta" (R8) |
| G | Galeria: as larguras medidas (clima, ícone, setinha, layout do teclado, UPDATE, `trayIconSize`) e os tempos da gaveta; a tabela de "O espaço" é refeita com elas | Não; entra na spec como dado medido |

## Frentes, modelo e donos dos arquivos

Toda frente de código roda em **Opus 5.5, esforço medium** (regra do coordenador). No máximo 4 VMs ao mesmo tempo, cada uma com
`NIER_LAB_CPUS=4 NIER_LAB_MEM=4G`. A `lab-021` sai da branch do lab que tiver as checks da barra mais novas (hoje a
`lab-manutencao-checks`, se já estiver na `main` privada; o coordenador confirma na hora). As branches do lab nunca vão pro GitHub.

| Frente | Worktree / branch | Lab | VM | Só ela mexe em |
|---|---|---|---|---|
| **0** (sequencial) | esta / `021-bandeja-e-midia` | `lab-021` | `t-021-56`, `t-021-57` | merge da `main` na branch (ela saiu de b6e101b); sondagens e `sondagem.md`; a tabela "O espaço" medida; esqueletos de `Popups`, `Tray`, `Weather`, `BarStatus` (interface inteira, caminho de fixture inteiro, caminho real vazio); `Hud.qml` partido nos três blocos com vagas vazias; `Registry.qml`; `qmldir`, `Strings`, `Tokens` (tempos e tamanhos), catálogo (`topbar`), `Settings.keys`, `openSystemAt`, ganchos dos dois painéis no `SettingsPage`, schemas, fixtures `tray-*`/`weather-*`/`status-*`, `IpcHandler`s e campos do `hud dump`; lab: `provision-step tray`, `sni-test`, `weather-fake`, `ipgeo-fake`, `click-catcher`, esqueleto da `check-021` |
| **A** [P] barra e estado | `YoRHa-OS-wt/021-a` / `021-a` | `lab-021-a` | `t-021-a` | `Hud.qml`, `HudLeft`, `HudCenter` (menos a vaga do clima), `HudRight` (menos a vaga da bandeja), `StatusIcons`, `StatusGlyph`, o lado real de `BarStatus`, `Battery.qml` (tempo), saída do `Telemetry` e do `LogCounter`; lab: `021/block-{layout,status}.sh` e o ajuste de `check-u1`, `check-004`, `check-008`, `check-013`, `019/block-{reads,audio,appearance}.sh` |
| **B** [P] janelinha | `YoRHa-OS-wt/021-b` / `021-b` | `lab-021-b` | `t-021-b` | o lado real de `Popups`, `popup/BarPopup*.qml`, `contents/DatePopup.qml`, `contents/UpdatePopup.qml`, `UpdateTag.qml` (só o clique), `shell.qml` (só a instância da camada), galeria da janelinha; lab: `021/block-{popup,robustez,date-update}.sh` |
| **C** [P] bandeja | `YoRHa-OS-wt/021-c` / `021-c` | `lab-021-c` | `t-021-c` | o lado real de `Tray`, `TrayArea`, `TrayIcon`, `contents/TrayPopup.qml`, `contents/TrayMenu.qml`, `settings/TrayAppsPane.qml`; lab: `021/block-{tray,gaveta,menu}.sh` |
| **D** [P] clima | `YoRHa-OS-wt/021-d` / `021-d` | `lab-021-d` | `t-021-d` | o lado real de `Weather`, `WeatherView`, `WeatherGlyph`, `settings/CityPane.qml`, `CREDITS.md`, a seção do clima no `README.md`; lab: `021/block-{clima,local}.sh` |
| **J** (junção, sequencial) | esta | `lab-021` | `t-021-56`, `t-021-57` | os merges, `021/block-{contrato,topbar,visual,memoria}.sh`, a rodada inteira nos dois perfis e nas duas versões, as checks antigas, a página de revisão do dono |

A, B, C e D usam as 4 VMs; a frente 0 e a junção usam até 2.

### Como as frentes dividem o que é compartilhado

- **`Hud.qml`**: a frente 0 deixa os três blocos e três vagas marcadas: `// slot: weather (front D)` dentro do `HudCenter`,
  `// slot: tray (front C)` e `// slot: status (front A)` no `HudRight`. Cada vaga é uma linha que instancia o componente da frente
  (`WeatherView {}`, `TrayArea {}`), que começa como um `Item` vazio com a largura do contrato. Só a A mexe no resto do `Hud.qml`.
- **A janelinha**: B é dona do `Popups` e da camada. C (TRAY e menu do app) e D (DATE usa o `Weather`) desenham **conteúdos**
  contra o contrato congelado ([contracts/janelinha.md](contracts/janelinha.md)), testando na galeria e com o `Popups` esqueleto
  da frente 0 (que já abre um cartão simples, sem animação). O `Registry.qml` já tem todos os `kind` desta spec apontando pros
  arquivos de cada frente.
- **Serviços**: cada um tem uma frente dona do caminho real; a interface (propriedades, funções, sinais) é da frente 0.
- **`Strings.qml`, catálogo, schemas, `qmldir`, `Tokens.qml`**: só a frente 0 (e a junção).
- **Mudança no contrato durante o paralelo**: a frente para e avisa quem coordena.

### A 022 ao mesmo tempo

A 022 (polkit) pode correr junto (o plano dela propõe isso). Ela mexe em `shell/polkit/`, `Polkit.qml` e numa categoria nova
(Security, depois de Power). Colisão só em `Strings.qml`, `qmldir`, `settings-default.json` e nos schemas: resolvida na junção de
quem chegar por último. As duas usam VMs: o teto de 4 vale pras duas juntas (o coordenador reparte).

## Ordem com a 023

A 023 depende do contrato da janelinha e dos ícones de estado desta spec. Proposta:
1. 021 frente 0 congela [contracts/janelinha.md](contracts/janelinha.md).
2. As sondagens da 023 (N1 a N5, só lab) podem rodar durante as frentes A a D da 021, se sobrar VM.
3. O código da 023 começa depois da junção da 021 (a 023 usa `Popups`, `Registry`, `BarStatus` e a fixture `status` reais).
4. Até a 023 entrar, o clique no ícone abre a categoria no SYSTEM (FR-012). Se a 021 for pra uma release antes da 023, é assim que
   ela sai.

## O que não se prova na VM (teste do dono, depois da release)

Os apps de bandeja reais dele (Steam, Discord e o que mais tiver) na gaveta e fixados, com o menu; o clima da cidade dele, pelo
Automatic e pelo City; volume, rede e bateria pelos ícones no notebook e na tela de 1920 (SC-010).

## Riscos

| Risco | O que faz |
|---|---|
| Menu de app que trava a linha principal (G1, T3) | A frente 0 para; a medida e as saídas (R4) vão pro coordenador antes do código |
| `Quickshell.Networking` não avisa algumas mudanças fora da página (E1) | O `BarStatus` usa só o que avisa; o que não avisa entra por um vigia de **evento** (`ip monitor link`, `rfkill event`), nunca por laço de consulta; se nem isso, vira pergunta ao dono (a FR-014 diz "sem laço próprio") |
| A janelinha não chega ao papel em 450 ms nascendo no `LazyLoader` (J4) | Vai pro dono como decisão: manter a camada feita e escondida (como o menu desde a U13) e destruir só o conteúdo, ou aceitar o tempo medido. A FR-073 fala de cada janelinha (conteúdo), o que permite a primeira saída |
| Teclado exclusivo da janelinha briga com o menu de pausa ou com a tela de bloqueio | Abrir o menu fecha a janelinha; `Lock.covering` fecha antes; a check prova os dois |
| O shader dos triângulos não existe ou falha (o `ok` do `TriangleReveal`) | A janelinha abre sem triângulos (como o menu faz), sem erro de QML |
| Serviço de IP muda termos, fecha ou passa a pedir chave | A cadeia passa pro próximo; todos falhando, vale o local guardado ou City; a ordem fica numa constante, fácil de mudar num update |
| O Open-Meteo recusa o User-Agent do produto (W1) | Ajustar o texto (ainda genérico, FR-056); a check confere o User-Agent no log do `weather-fake` |
| Quickshell 0.3.1 sem alguma propriedade usada (a leitura foi do 0.3.2) | A frente 0 confere nos `.qmltypes` do 0.3.1; o que faltar fica atrás de um teste (`Qt.createQmlObject`, como a 022 faz) ou a dependência sobe pra 0.3.2 com o OK do dono |
| As checks antigas que leem `readings`, `log` e o caminho de teclas até Bar contrast quebram | Ajustadas pela frente A na mesma rodada (SC-009); a mudança fica listada na entrega |

## Lacunas e perguntas pro dono

Nenhuma bloqueia o plano. As que mudam o que se constrói estão na lista abaixo, com a recomendação; as outras o plano resolve
como dito.

**P1 a P4: decidido pela recomendação em 06.12, revisável pelo dono** ("segue os planos de implementação"): P1 volume de 5 na roda
e nas janelinhas, 2 no SYSTEM e nas teclas; P2 a OSD da 008 aparece na roda; P3 clique no `US` abre SYSTEM › Keyboard e fica fora
da volta do Tab; P4 nenhuma tecla nova, só `yorha ipc popup toggle <kind>` documentado no README.

| # | Assunto | Recomendação |
|---|---|---|
| P1 | **Passo do volume.** 021 FR-012/FR-021 e 023 usam 5 (roda no ícone, medidor na janelinha); 019 FR-014, o SYSTEM e as teclas usam 2 | Ficar como as specs escrevem: 5 na roda do ícone e nas janelinhas, 2 no SYSTEM e nas teclas. Alternativas: tudo 2 (mais fino, mais entalhes) ou tudo 5 (muda a 019 e o `yorha-shell.lua`) |
| P2 | **OSD na roda do volume.** "O que fica de fora" diz "OSD na roda do volume", mas a OSD da 008 já aparece pra qualquer mudança no sink, e a roda vai disparar ela | Deixar a OSD de hoje aparecer na roda (é o único lugar que mostra o número, já que a barra não tem mais); só a janelinha SOUND da 023 a esconde, como o SYSTEM faz (008 FR-029) |
| P3 | **Clique no layout do teclado** (`US`): a 023 não tem janelinha pra ele | Abre SYSTEM › Keyboard (como hoje até a 023) e fica fora da volta do Tab |
| P4 | **Atalhos das janelinhas** (o plano escolhe as teclas) | Nenhuma tecla nova no `yorha-shell.lua` por padrão (qualquer `SUPER+…` pode bater com a config da pessoa); só `yorha ipc popup toggle <kind>`, documentado no README pra quem quiser ligar |
| — | FR-009 diz "cada ícone ocupa 23 px + vão"; "O espaço" conta 17 + 6 de vão = 23 | Vale a conta de "O espaço" (23 com o vão); a galeria (G) mede e a tabela é refeita |
| — | FR-084 deixa pro plano achar o local de novo quando a rede volta | Sim, uma volta por retorno da rede, só se a última volta falhou (R8) |
| — | FR-025 "Resultado: pendente" | A sondagem T2 preenche antes do código |

## Complexity Tracking

Nenhuma violação da constituição.
