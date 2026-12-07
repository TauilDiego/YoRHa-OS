# Tarefas: 021 Barra nova (bandeja com gaveta, relógio e clima no meio, ícones de estado, a janelinha)

**Entrada**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md),
[contracts/](contracts/), [quickstart.md](quickstart.md). Gerado com `/speckit-tasks` em 06.12 (U132).

**Organização**: por frentes, como o plano ("Frentes, modelo e donos dos arquivos"): **0** sequencial (sondagens, contrato,
esqueletos), **A**, **B**, **C** e **D** em paralelo `[P]` (worktree, branch de lab e VM próprios), **J** junção sequencial. Cada
tarefa diz a história que serve (`[US1]`…`[US10]`; US4, US7, US8 e US11 saíram da spec) e **quem é dono do arquivo**: só a frente
dona mexe nele (plano, "Como as frentes dividem o que é compartilhado"). Mudança no contrato durante o paralelo: a frente para e
avisa quem coordena.

**Testes**: a spec pede evidência por cenário (princípio IV), então cada frente tem as tarefas dos blocos da `lab/check-021` dela.
Tudo no lab (VM), dentro de `lab/perf begin/end`; nada roda na máquina do dono.

**Formato**: `- [ ] Tnnn [P?] [USn?] Descrição (arquivo) — dono: frente X`

## Decisões tomadas pela recomendação do plano (06.12, revisáveis pelo dono)

O dono disse em 06.12 "segue os planos de implementação". As perguntas da seção "Lacunas e perguntas pro dono" do plano ficam
**decididas pela recomendação em 06.12, revisáveis pelo dono**:

| # | Decisão | Onde pesa |
|---|---|---|
| P1 | Volume de **5** em 5 na roda do ícone de som e nas janelinhas; **2** no SYSTEM e nas teclas (como as specs escrevem). O passo da roda fica numa constante (`BarStatus.wheelStep`) | T061, T066 (A); 023 |
| P2 | A OSD da 008 **aparece** na roda do volume (é o único lugar que mostra o número); só a janelinha SOUND da 023 a esconde | T066 (A) |
| P3 | Clique no layout do teclado (`US`) abre **SYSTEM › Keyboard** e fica **fora** da volta do Tab | T065 (A), T075 (B) |
| P4 | **Nenhuma tecla nova** no `yorha-shell.lua`; só `yorha ipc popup toggle <kind>`, documentado no README | T024 (0), T120 (J) |

Os outros pontos da tabela do plano seguem como lá: ícone = 23 px com o vão (a galeria G mede), uma volta de IP quando a rede
volta só se a última falhou (R8), FR-025 preenchida pela T2.

---

## Frente 0 — base comum (sequencial; U132; branch `021-bandeja-e-midia`, lab `lab-021`, VMs `t-021-56` e `t-021-57`)

**Objetivo**: medir o que o plano só leu, congelar o contrato e deixar esqueletos com a interface inteira, pra A–D não se
pisarem. **Portões** (param a frente e voltam pro coordenador): G1 (T3, linha principal parada > 100 ms com menu de app lento ou
morto), J4 (clique → papel > 450 ms nascendo no `LazyLoader`), propriedade necessária ausente no Quickshell 0.3.1.

### Preparação

- [X] T001 Merge da `main` (a6a1201) na `021-bandeja-e-midia` sem perder nada da spec e do plano (`specs/021-bandeja-e-midia/`) — dono: frente 0
- [X] T002 Criar `lab-021` saindo de `lab-fix-gifs` 729a9a4 (checks mais novas) e as VMs `t-021-56` (`hypr-iso`, 0.56) e `t-021-57` (`hypr-057`, 0.57) com `provision-step notify`, `sound` e `lab/017/segura-ocioso.sh on` (`YoRHa-OS-private-wt/lab-021/`) — dono: frente 0
- [X] T003 `lab/provision/tray.sh` + entrada no `provision-step`: `python-gobject`, `network-manager-applet`, `waybar` (desligado), sem `-y`, Archive do dia da camada (`lab/provision/tray.sh`) — dono: frente 0
- [X] T004 [P] `lab/guest/sni-test` (Python + Gio): `--items N --status active|passive|attention --icon name|pixmap|broken --menu none|short|long|submenu|checks|slow:N|dead [--only-menu] [--exit-after N] [--reregister]`, log de `Activate`/`SecondaryActivate`/`Scroll`/linha escolhida (`lab/guest/sni-test`) — dono: frente 0
- [X] T005 [P] `lab/guest/weather-fake` e `lab/guest/ipgeo-fake` (`http.server`, modos `normal|slow|500|429|broken|nocoords|down`, log de caminho, parâmetros e User-Agent) (`lab/guest/`) — dono: frente 0
- [X] T006 [P] `lab/guest/click-catcher`: janela em tela cheia que anota cada clique (tela, x, y, hora) (`lab/guest/click-catcher`) — dono: frente 0

### Sondagens (cada uma = uma linha em `specs/021-bandeja-e-midia/sondagem.md`, com id do `lab/perf` e números)

- [X] T007 [US2] T1: `SystemTray.items` com o `sni-test`: tempo até aparecer/sumir, `id` estável, Passive, ícone por nome/pixmap/quebrado (`lab/021/sonda-bandeja`) — dono: frente 0
- [X] T008 [US2] T2 (**FR-025**): reiniciar o `qs` com o `sni-test` nos dois modos (registra uma vez / registra de novo) e com `nm-applet --indicator`; quem volta. Resultado na FR-025 da spec (`lab/021/sonda-reinicio`) — dono: frente 0
- [X] T009 [US2] T3 (**portão G1**): `QsMenuOpener` com menu `slow:5` e `dead`, maior intervalo entre quadros (Timer 16 ms), 20×, nas duas versões; como `children` se comporta esperando (`lab/021/sonda-menu`) — dono: frente 0
- [X] T010 [US2] T4: `activate`, `secondaryActivate`, `scroll`, `triggered()` chegam no log; `buttonType`/`checkState` das caixas e rádios (`lab/021/sonda-bandeja`) — dono: frente 0
- [X] T011 [US2] T5: Waybar no ar antes do shell: ícones nos dois, nada quebra (`lab/021/sonda-bandeja`) — dono: frente 0
- [X] T012 [US9] J1: `PanelWindow` Overlay transparente por tela; clique fora pego e não passa pro `click-catcher` (duas telas, a segunda em x ≠ 0); máscara deixa a barra receber; Exclusive vs OnDemand com Esc; `kill -9` no `qs` aberto → próximo clique chega (`lab/021/sonda-camada`) — dono: frente 0
- [X] T013 [US9] J2: `Lock.covering` fecha a janela antes do primeiro quadro da tela de bloqueio (atalho e inatividade) (`lab/021/sonda-camada`) — dono: frente 0
- [X] T014 [US9] (inconclusiva na sonda; a frente B mede com o cartão real, ver `sondagem.md`) J3: `TriangleReveal` num cartão 392 × 300 em 1,25: arestas no pixel físico, recorte, sombra dura (`lab/021/sonda-camada`) — dono: frente 0
- [X] T015 [US9] J4 (**portão**): clique → papel com a janela nascendo no `LazyLoader` (fria e usada), 20×, dois perfis (`lab/021/sonda-camada`) — dono: frente 0
- [X] T016 [US6] E1: `Quickshell.Networking` fora do SYSTEM › Network: sinal, cabo entra/sai, Wi-Fi off por `nmcli`, `rfkill` de fora, NetworkManager parado/volta; tempo de cada mudança (decide R5) (`lab/021/sonda-estado`) — dono: frente 0
- [X] T017 [US6] (Bluetooth inconclusivo na sonda, ver `sondagem.md`) E2: `UPower.displayDevice.timeToEmpty/timeToFull` com bateria simulada; `Bluetooth` conectado com a página fechada (`lab/021/sonda-estado`) — dono: frente 0
- [X] T018 [US6] E3: `angleDelta` de mouse com entalhe e de touchpad na VM (`lab/021/sonda-estado`) — dono: frente 0
- [X] T019 [US5] W1: Open-Meteo de dentro da VM com `-A "YoRHa-Shell/0.x"` e com o UA padrão do `curl`; formato de `current`/`daily` com `timezone=auto` (`lab/021/sonda-clima`) — dono: frente 0
- [X] T020 [US5] W2: `ipapi.co`, `ipwho.is`, `ipinfo.io`: JSON, HTTPS sem chave, limite grátis, termos, UA do produto; **ordem final da cadeia** na research (R8) (`lab/021/sonda-clima`) — dono: frente 0
- [X] T021 [US5] W3: `XMLHttpRequest` manda outro User-Agent e desiste em 10 s? (só registro do porquê do `curl`) (`lab/021/sonda-clima`) — dono: frente 0
- [X] T022 [US5] W4: `Networking.connectivity` (ou equivalente do 0.3.x) muda de `none` pra `full` com cabo e Wi-Fi? (decide R8) (`lab/021/sonda-clima`) — dono: frente 0
- [X] T023 [US1] G: larguras medidas (clima, ícone, setinha, layout, UPDATE, `trayIconSize`) e tempos da gaveta; refazer a tabela "O espaço" da spec e da research (`specs/021-bandeja-e-midia/spec.md`, `research.md`) — dono: frente 0
- [X] T024 Conferir nos `.qmltypes` do Quickshell 0.3.1 (e 0.3.2 do lab) cada tipo/propriedade usado pelo plano (`SystemTray*`, `QsMenuOpener`, `QsMenuEntry`, `WlrLayershell`, `Networking.connectivity`, `UPower.displayDevice.timeToEmpty/timeToFull`); o que faltar vira portão (`sondagem.md`) — dono: frente 0

### Esqueletos e contrato (só se os portões passarem)

- [X] T025 `shell/services/Popups.qml`: interface inteira de [contracts/janelinha.md](contracts/janelinha.md) (`kind`, `phase`, `screen`, `anchor`, `trigger`, `byKeyboard`, `ring`, `interactive`, `menuItem`; `toggle/open/close/closeNow/step/register/dump`; `opened`/`closed`); caminho simples (abre e fecha sem animação; `Lock.covering` → `closeNow()`) — dono: frente 0 (real: B)
- [X] T026 [P] `shell/services/Tray.qml`: interface de [contracts/servicos.md](contracts/servicos.md); caminho de fixture inteiro (domínio `tray`, `places`, ordem por `id`, Passive fora); caminho real vazio — dono: frente 0 (real: C)
- [X] T027 [P] `shell/services/Weather.qml`: interface inteira; fixture inteira (domínio `weather`: estado, leitura, local, resultados; nenhum `Process` de rede com fixture); caminho real = `off`/`no-location` — dono: frente 0 (real: D)
- [X] T028 [P] `shell/services/BarStatus.qml`: interface inteira (`icons`, `tags`, `tooltip()`, `volumeStep()`, `toggleMute()`, `wheelStep: 5`); fixture `status` inteira; caminho real vazio (sem `Timer` nem `Process`) — dono: frente 0 (real: A)
- [X] T029 `shell/services/qmldir`: registrar `Popups`, `Tray`, `Weather`, `BarStatus` (o `Telemetry` sai na frente A) — dono: frente 0
- [X] T030 `shell/hud/Hud.qml` partido em `HudLeft.qml`, `HudCenter.qml`, `HudRight.qml` com as vagas `// slot: weather (front D)`, `// slot: tray (front C)`, `// slot: status (front A)`; esqueletos `WeatherView.qml`, `TrayArea.qml`, `StatusIcons.qml` = `Item` vazio com a largura do contrato; o resto da barra igual à `main` — dono: frente 0 (depois: A)
- [X] T031 `shell/popup/contents/Registry.qml` com todos os `kind` da 021 (`date`, `update`, `tray`, `traymenu`) apontando pros arquivos de cada frente (esqueletos `DatePopup.qml`, `UpdatePopup.qml`, `TrayPopup.qml`, `TrayMenu.qml` com as propriedades do conteúdo) e um cartão simples `BarPopupLayer.qml` mínimo — dono: frente 0 (conteúdos: B/C)
- [X] T032 [P] `shell/strings/Strings.qml`: `Strings.bar.*`, `Strings.popup.*`, `Strings.tray.*`, `Strings.weather.*`, `Strings.settings.topbar.*` (inglês, finais revisados na junção) — dono: frente 0
- [X] T033 [P] `shell/ds/Tokens.qml`: `motion.popupStem 160/120`, `popupSlide 150`, `drawerOpen 200`, `drawerClose 135`, `drawerStagger 33`, `drawerHover 150`, `drawerGrace 300`; tamanhos (`trayIconSize`, `statusIcon`, `arrow 11×16`, `popupWide 560`) com os valores medidos na G — dono: frente 0
- [X] T034 Catálogo `topbar` depois de `appearance` em `shell/fixtures/settings-default.json` ([contracts/catalogo.md](contracts/catalogo.md)); Appearance perde `bar-height` e `bar-contrast` (mesmas chaves); descrições de Volume, Mute e ajuda do DND sem "a barra mostra" — dono: frente 0
- [X] T035 `shell/services/Settings.qml`/`SettingsModel.qml`: chaves `bar.windowTitle`, `bar.tray`, `bar.trayIcons`, `bar.popupOpenOn`, `bar.popupTriangles`, `bar.popupPace`, `weather.enabled`, `weather.location`, `weather.units`; `openSystemAt(category, rowId)` — dono: frente 0
- [X] T036 `shell/settings/SettingsPage.qml`: ganchos `pane: "tray"` e `pane: "city"` no molde da 020, apontando pra `TrayAppsPane.qml` e `CityPane.qml` esqueletos — dono: frente 0 (painéis: C e D)
- [X] T037 [P] Schemas: `specs/001-yorha-base-hud/contracts/fixtures.schema.json` (domínios `tray`, `weather`, `status`) e `specs/003-settings-popup/contracts/settings.schema.json` (tipo `pane` com `"tray" | "city"`) — dono: frente 0
- [X] T038 [P] Fixtures `shell/fixtures/tray-{12,5,empty,attention,long-menu}.json`, `weather-{ok,stale,no-location,locating,f}.json`, `weather-8-shapes/`, `status-default.json`, `status-no-battery.json`, `status-states/`; `hud-default.json` inclui `status`, `tray-12`, `weather-ok` — dono: frente 0
- [X] T039 `shell/shell.qml`: `IpcHandler` `popup` (`toggle/open/close/dump`), `tray` (`dump/place/drawer`), `weather` (`dump/refresh/locate/search/choose`), `settings openAt`; `hud dump` com `layout`, `status`, `tags`, `tray`, `weather`, `popupOpen` ([contracts/ipc-dump-e-fixtures.md](contracts/ipc-dump-e-fixtures.md)); `readings`/`log` ficam até a frente A tirar — dono: frente 0
- [X] T040 `lab/check-021` esqueleto (`--only`, `--profile 1080|hidpi|both`, pasta, `summary.txt`, `sha256sum` do `hyprland.lua`, `log_check`) + `lab/021/block-contrato.sh` mínimo (o shell sobe com cada fixture nova, dump tem os campos novos) — dono: frente 0
- [X] T041 Congelar [contracts/janelinha.md](contracts/janelinha.md) (e servicos/ipc/catalogo) com o que as sondagens mudaram; marcar "congelado em <data>" — dono: frente 0
- [X] T042 (014 e 015 não rodadas, ver `sondagem.md`) Regressão com os esqueletos: check-003, 004, 007, 008, 013, 014, 015, settings-rapido nas duas versões (0.56/0.57), até 3× pra separar oscilação; `ui.log` 0 erros de QML; screenshots em `YoRHa-OS-private/central/spec-021/frente-0/` (não commitados) — dono: frente 0

**Checkpoint**: sondagem.md completa, contrato congelado, esqueletos verdes nas checks antigas → o coordenador lança A, B, C e D.

---

## Frente A [P] — barra e estado (US1, US6) — `YoRHa-OS-wt/021-a` / `021-a`, lab `lab-021-a`, VM `t-021-a`

**Objetivo**: a barra em três blocos com o centro fixo e os ícones de estado. **Teste independente**: `check-021 --only
layout,status` nos dois perfis; checks antigas ajustadas sem FAIL novo.

- [x] T050 [US1] `HudCenter.qml`: `x = snap(width/2 − w/2)`; caixa do relógio pelo texto mais largo (`8888.88.88` + `88:88:88`) na fonte e no `s`; vaga do clima com `weatherW` do contrato (data-model "Bloco do centro") — dono: A
- [x] T051 [US1] `HudLeft.qml`: abas + título alinhado à esquerda, reticências, some com menos de 18 px até o centro; Window title Off esconde (FR-004) — dono: A
- [x] T052 [US1] `HudRight.qml`: `UpdateTag`, vaga da bandeja, etiquetas, `StatusIcons`, ancorado à direita; a gaveta só cresce até `centro.x + w + vão` (FR-005, FR-040) — dono: A
- [x] T053 [US1] `Hud.qml`: só a conta do espaço; sai o `Repeater` de `ReadingView` e o `LogCounter`; `fitKey` com a gaveta **fechada** (FR-005, R1) — dono: A
- [x] T054 [US1] `hud dump`: tirar `readings` e `log`; preencher `layout` (caixas reais, `titleShown`, `widthFit`) e `texts` com `weather`/`status`/`tag` (FR-007) — dono: A
- [x] T055 [US1] Remover `shell/hud/LogCounter.qml`, `shell/services/Telemetry.qml` e o registro no `qmldir` (a frente A pede à junção o `qmldir` se a 0 já tiver fechado: só esta linha) (FR-008, FR-015) — dono: A *(LogCounter saiu; Telemetry + linha do qmldir: junção)*
- [x] T060 [P] [US6] `StatusGlyph.qml`: glifos 16 × 16 em `Shape`, coordenadas no pixel físico, cada estado da FR-010 (rede 4 níveis/off/sem conexão/cabo/avião; BT off/on/conectado; som 0/≤33/≤66/acima/mudo em `alert`; bateria 4 blocos/carregando/≤15% `alert`) — dono: A
- [x] T061 [US6] `BarStatus.qml` lado real: traduz `Audio`/`SysAudio`, `Network`, `Bluetooth`, `Battery`/`SysPower`, `SysNight`, Never sleep e `Compositor.keyboardLayouts` em `icons[]` (`kind` na ordem `layout, network, bluetooth, sound, battery`; `available` falso = não entra); `wheelStep = 5` (P1); se a E1 pedir, o vigia de evento no `Network` — dono: A
- [x] T062 [US6] `Battery.qml`: `timeToEmpty`/`timeToFull` de `UPower.displayDevice` (0 = não se sabe; sem UPower, 0) — dono: A
- [x] T063 [US6] `StatusIcons.qml`: `Repeater` com chave `kind`; hover (placa de repouso), aberto (placa de tinta + haste 160/120) (FR-013) — dono: A
- [x] T064 [US6] Dica: `HoverHandler` + `Timer` 500 ms, texto de `BarStatus.tooltip()` lido na hora, num `LazyLoader`; some ao abrir uma janelinha (FR-012, FR-073) — dono: A
- [x] T065 [US6] Clique: `Popups.toggle(kind)` se registrado, senão `shell.openSystemAt(category)`; `layout` sempre abre SYSTEM › Keyboard e não entra na `ring` (P3) — dono: A
- [x] T066 [US6] Roda só no som: soma `angleDelta.y`, um passo a cada 120, `SysAudio.setLevel("volume", v ± 5)` limitado a `rangeOf("volume")`; clique direito = mudo; a OSD da 008 aparece (P2) (FR-012, SC-015) — dono: A
- [x] T067 [US6] Etiquetas `■ AWAKE` e `■ NIGHT` no estilo do `UpdateTag`, antes dos ícones (FR-015) — dono: A
- [x] T068 [P] [US1] Galeria: barra nas quatro larguras (1366, 1920, 2048, 2560) e os glifos de estado (`shell/gallery/`) — dono: A *(glifos na página 8 da galeria; as quatro larguras ficaram nos screenshots da barra de verdade do `block-layout`)*
- [x] T069 [US1] `lab/021/block-layout.sh` (US1.1–US1.6, SC-001, SC-002) — dono: A
- [x] T070 [US6] `lab/021/block-status.sh` (US6.1–US6.6, SC-015; perfil sem bateria e sem BT) — dono: A
- [x] T071 [US1] Ajustar `lab/check-u1`, `check-004`, `check-008`, `check-013`, `lab/019/block-{reads,audio,appearance}.sh` pro layout novo (`layout.center` no lugar da posição do relógio; Bar contrast por SYSTEM › Top bar) (SC-009, R11) — dono: A

## Frente B [P] — a janelinha, DATE e UPDATE (US9; infraestrutura de US2/US3) — `021-b`, lab `lab-021-b`, VM `t-021-b`

**Objetivo**: a peça única que pendura da barra. **Teste independente**: `check-021 --only popup,robustez,date-update` com o
`click-catcher`, duas telas.

- [x] T075 [US9] `Popups.qml` lado real: fases `closed → opening → assembling → open → swapping → closing` (data-model), uma só em todas as telas, `ring` na ordem da barra (sem `layout`, P3), clique noutro gatilho durante `opening` vira troca depois dos triângulos, `Lock.covering`/menu de pausa → `closeNow()` — dono: B
- [x] T076 [US9] `popup/BarPopupLayer.qml`: `LazyLoader` + `Variants` de `PanelWindow` por tela, `Overlay`, `exclusionMode: Ignore`, namespace `yorha-bar-popup`, máscara = tela menos a faixa da barra, `keyboardFocus` pela J1 na tela da janelinha e `None` nas outras; se a J4 tiver passado de 450 ms, a saída que o coordenador escolher (FR-019, FR-021, FR-023) — dono: B
- [x] T077 [US9] `popup/BarPopupCard.qml`: faixa (título digitando, `summary`), corpo com teto, rolagem por linha inteira (teclado e roda), sombra dura, rodapé `openSystemAt`, pipa, Tab/Esc; `TriangleReveal` recortado; abrir 160 → 100 → 300 + montagem; trocar 133 + 67 + 150; fechar 230 + 120; `Tokens.instant` (FR-016, FR-018, FR-020, FR-022) — dono: B
- [x] T078 [US9] `popup/BarPopupStem.qml`: placa e haste do gatilho (160/120 ms) (FR-013) — dono: B
- [x] T079 [US9] Posição: centro do gatilho em coordenadas da tela do clique, 6 px abaixo, margem 10 px; DATE centrada; por IPC no `Compositor.focusedScreen` (FR-017) — dono: B
- [x] T080 [US10] Opções Popup triangles (Half 120 × 60 / Menu size 240 × 120), Popup pace (Proportional / Like the menu / Direct), Open on (Click / Hover 250 ms / 500 ms fora) ligadas às chaves da frente 0 (FR-018) — dono: B
- [x] T081 [US9] `contents/DatePopup.qml`: faixa com data e dia da semana, grade do mês (segunda primeiro, hoje em tinta), régua, previsão de 4 dias de `Weather.reading.daily`, condição e sensação; rodapé cidade ("by IP") e "updated HH:mm"; sem local `Set your city ▸` (FR-060) — dono: B
- [x] T082 [US9] `contents/UpdatePopup.qml` + clique do `UpdateTag.qml`: "You have X.", versão nova, até 3 linhas de notas, `Update now ▸` (mesma ação do menu, 014/015), `Notes ▸` (FR-062) — dono: B (U134: 0 linhas de notas, o canal não publica notas; ver frente-b-pedidos.md item 13)
- [x] T083 [US9] `shell.qml`: só a instância de `BarPopupLayer` — dono: B
- [x] T084 [P] [US9] Galeria da janelinha em cada fase (`shell/gallery/`) — dono: B
- [x] T085 [US9] `lab/021/block-popup.sh` (FR-016–FR-024, SC-012: papel ≤ 450 ms, troca ≤ 400 ms, nada escurece, Tab, Esc, clique fora noutra tela, Reduce motion, Hover) — dono: B
- [x] T086 [US9] `lab/021/block-robustez.sh` (SC-013: 500 ciclos alternando telas, `kill -9`, bloqueio) — dono: B
- [x] T087 [US9] `lab/021/block-date-update.sh` (US9.1, US9.2, US9.4) — dono: B

## Frente C [P] — bandeja e gaveta (US2, US3; Tray apps da US10) — `021-c`, lab `lab-021-c`, VM `t-021-c`

**Objetivo**: ícones dos apps, gaveta animada, TRAY e menu do app no estilo do jogo. **Teste independente**: `check-021 --only
tray,gaveta,menu` com o `sni-test`.

- [x] T090 [US2] `Tray.qml` lado real: `SystemTray.items` sem Passive, ordem `localeCompare` por `id`, `ListModel` sincronizado por `id` (nunca índice), estado `pinned|drawer|hidden` por `id` em `$XDG_STATE_HOME/yorha-shell/tray.json` (`{ version: 1, apps: { id: { state, title, seen } } }`, escrita atômica; padrão de app novo `drawer`); ocultos fora do ar listados a partir do arquivo (FR-025, FR-029, FR-035, FR-074) — dono: C
- [x] T091 [US2] `hud/TrayIcon.qml`: `AppIcon` Ink/Original color, `sourceSize` fixo, fallback com a inicial; cliques esquerdo/direito/meio/roda (FR-026, FR-033, FR-034) — dono: C
- [x] T092 [US2] Dica da bandeja: `Tray.tooltip(id)` lido quando o `Timer` de 500 ms dispara; nenhum binding em `tooltip*` (FR-031) — dono: C
- [x] T093 [US2] Marca de atenção: quadradinho `alert` embaixo do ícone; na gaveta fechada, na setinha; oculto não marca (FR-030) — dono: C
- [x] T094 [US3] `hud/TrayArea.qml`: setinha 11 × 16 + fixados; hover 150 ms abre em 200 ms (33 ms por ícone), folga 300 ms, recolhe em 135 ms; segura com o menu de um ícone dela aberto; mostra só os que cabem; clique esquerdo/direito na setinha → `Popups.toggle("tray")` (FR-036–FR-040) — dono: C
- [x] T095 [US2] `contents/TrayMenu.qml`: `QsMenuOpener` só com a janelinha aberta; separadores, caixas, rádios, apagadas, submenu como segunda janelinha do lado que couber (U135: abre no lugar, com `◂ <nome>`; ver `frente-c-pedidos.md`, item 10); anel com `children` vazio após 150 ms; "No answer from the app." em 3 s; app que some → `closeNow()`; seguir o resultado da T3 (FR-027, FR-028, FR-032) — dono: C
- [x] T096 [US3] `contents/TrayPopup.qml`: todos os apps (no ar + ocultos) com `◂ Pinned ▸`/`Drawer`/`Hidden`, Enter ativa, → ou clique direito abre o menu, rola por linha (FR-038) — dono: C
- [x] T097 [US10] `settings/TrayAppsPane.qml`: as mesmas linhas da TRAY em SYSTEM › Top bar › Tray apps (R10) — dono: C
- [x] T098 [P] [US3] Galeria da gaveta aberta/fechada e do menu do app (`shell/gallery/`) — dono: C · *junção: na página 8 (`GalleryBar`), sem página nova: a `TrayArea` presa fechada e aberta (`forced`) e o menu de um app (`TrayMenu.forItem`); a galeria passou a 8 páginas com a A, e as checks 004 (Tab ×6) e 007 (Tab ×5) foram ajustadas*
- [x] T099 [US2] `lab/021/block-tray.sh` (US2.1–US2.7, SC-003, reinício da FR-025) — dono: C
- [x] T100 [US3] `lab/021/block-gaveta.sh` (US3.1–US3.7, SC-014) — dono: C
- [x] T101 [US2] `lab/021/block-menu.sh` (FR-027–FR-032, SC-004, SC-008: 40 linhas, lento, morto, tela em x ≠ 0) — dono: C

## Frente D [P] — clima (US5; City/Location da US10) — `021-d`, lab `lab-021-d`, VM `t-021-d`

**Objetivo**: o clima no centro, por City ou pelo IP. **Teste independente**: `check-021 --only clima,local` com `weather-fake` e
`ipgeo-fake`.

- [X] T105 [US5] `Weather.qml` lado real: `curl -sS --proto =https --max-time 10 -A "YoRHa-Shell/<versão>" --fail-with-body` num `Process`, um por vez, nunca `-b`/`-c`/`-L`; URLs só das constantes ou de `YORHA_WEATHER_URL`/`YORHA_GEOCODING_URL`/`YORHA_IPGEO_URLS` (http só de 127.0.0.1); `YORHA_WEATHER_SCALE` (FR-050, FR-056, FR-057, R7) — dono: D
- [X] T106 [US5] Previsão: `current=temperature_2m,weather_code,is_day,apparent_temperature&daily=weather_code,temperature_2m_max,temperature_2m_min&forecast_days=4&timezone=auto&temperature_unit=…`; a cada 15 min e nos eventos da FR-050; código WMO → forma (data-model); `−0` → 0 (FR-049, FR-050, FR-054) — dono: D
- [X] T107 [US5] Falhas: espera 1, 2, 4, 8 min, depois 15; resposta estranha (JSON quebrado, campo faltando, temperatura fora de −90..60 °C) = falha; um `expected-warn` por sequência e uma linha quando volta; `stale` com 1 h (FR-053) — dono: D
- [X] T108 [US5] Automatic: cadeia na ordem que a W2 fechou, 5 s cada, um pedido por vez; leitor por serviço → `{ city, region, country, lat, lon, timezone }`; uma volta por partida, no `Locate again` e uma vez quando a rede volta se a última falhou (pela W4); `ipLocation` em `weather.json` só com resposta boa (FR-084, R8) — dono: D
- [X] T109 [US5] City: `search(name)` (`/v1/search?name=…&count=10&language=en&format=json`), `chooseCity(index)` grava `city` e passa Location pra City; cidade intocável por reset de outra linha, update e restart; escrita que falha aparece na linha (FR-051, FR-059, R9) — dono: D
- [X] T110 [US5] `hud/WeatherView.qml` + `hud/WeatherGlyph.qml`: glifo + temperatura em caixa fixa, traço (`locating`, `no-location`, `no-data`), quadradinho vazado e `ink2` em `stale`; dica (cidade, condição, hora); clique no traço → `openSystemAt("topbar", "city"|"location")`; clique com local → `Popups.toggle("date")` (FR-049, FR-052) — dono: D
- [x] T111 [US10] `settings/CityPane.qml`: campo de texto, Enter busca, `LiveList` de até 10 com o anel, sem som de digitação; linha Location mostra o local achado, Enter = Locate again (FR-051, FR-059, FR-071) — dono: D · *D: painel feito; junção: `host` no SettingsPage, Location com o lugar achado e Enter = Locate again, City com a cidade guardada (`frente-d-pedidos.md` 1 e 2)*
- [X] T112 [P] [US5] `CREDITS.md` (Open-Meteo CC BY 4.0 + serviços de IP com termos) e seção do clima no `README.md` (o que cada serviço recebe) (FR-058) — dono: D
- [X] T113 [US5] `lab/021/block-clima.sh` (US5.4–US5.11, SC-006, SC-007) — dono: D
- [X] T114 [US5] `lab/021/block-local.sh` (US5.1–US5.3, SC-020, FR-084) — dono: D

## Junção J (sequencial) — esta branch, lab `lab-021`, VMs `t-021-56`/`t-021-57`

- [x] T118 Merge de `021-a`…`021-d` na `021-bandeja-e-midia` e `lab-021-a`…`d` na `lab-021`; conflitos só em vagas marcadas — dono: J
- [x] T119 [US10] `lab/021/block-topbar.sh` (US10.1, US10.4–US10.6, FR-068) e `block-contrato.sh` completo (FR-007, FR-069) — dono: J
- [x] T120 README: `yorha ipc popup toggle <kind>` pra quem quiser ligar teclas (P4); Strings finais revisadas — dono: J
- [x] T121 `lab/021/block-visual.sh` (screenshots nas quatro larguras, cada janelinha, gaveta, Top bar, dois perfis) e `block-memoria.sh` (SC-011: 1 h, 500 ciclos, RSS ≤ +10% ou 20 MB) — dono: J
- [x] T122 Rodada inteira: `check-021` nos dois perfis e nas duas versões; check-003, 004, 007, 008, 013, 014, 015, 019, u1, settings-rapido sem FAIL novo (SC-009); `ui.log` limpo — dono: J
  - Feito em 06–07.12 (U137). `check-021`: 3 rodadas × 0.56.2 e 0.57.0 × 1080 e hidpi, a última 456–457 PASS e 0 FAIL fora do aviso do yorha falso (marcado no fim da check, lab c61e213). Checks antigas: só os FAIL conhecidos (004 "pasta criada depois" e 007 busca pela descrição, que estão na main e não nesta branch; 008 reduced e 013 tempos/kitty oscilam). 019 passou depois do `lab/019/audio-sinks` nas duas VMs (faltava a segunda saída persistente). 014 achou um bug da 021: o `ip monitor link` órfão segurava a trava do supervisor e o shell não voltava (81be2de); depois 91/0 nas duas versões. 015 116/0 (b-sign aceita a janelinha UPDATE, lab 3d5953f). qmllint limpo.
  - SC-011 (memória, 1 h): 0.56 passa (302 → 308 MB, pico 312); 0.57 falha por pouco duas vezes (300 → 333 MB, pico 337; teto ~330), quase tudo nas 100 primeiras voltas; numa sonda de 2000 voltas fica em 312–316 MB. Fica pro dono.
- [x] T123 Página de revisão do dono (artifact) com os screenshots do `visual` e o resumo dos `lab/perf` — dono: J
  - Página em `YoRHa-OS-private/central/spec-021/pagina/index.html` (19 imagens, sem CDN), com antes/depois da barra, bandeja, janelinhas, clima, Top bar e as decisões (a) a (j). O coordenador publica.

---

## Dependências

- Frente 0 bloqueia tudo. Dentro dela: T001–T006 → sondagens T007–T024 → **portões** (G1 na T009, J4 na T015, 0.3.1 na T024)
  → esqueletos T025–T040 → T041 (congelar) → T042 (regressão).
- A, B, C e D dependem só da frente 0 e são independentes entre si (arquivos separados, contrato congelado). C e D desenham os
  conteúdos (`TrayMenu`, `TrayPopup`, `DatePopup` usa `Weather`) contra o `Popups` esqueleto; a animação real chega na junção.
- B (DATE) lê `Weather.reading` pela interface; com fixture `weather-ok` não depende da D.
- J depende de A, B, C, D. A 023 começa o código depois da J (usa `Popups`, `Registry`, `BarStatus` e a fixture `status` reais).

## Paralelo

```text
Frente 0: T004, T005, T006 juntos (arquivos do lab diferentes); T026, T027, T028 juntos; T032, T033, T037, T038 juntos.
Frentes A | B | C | D: quatro agentes (Opus 5.5, esforço medium), cada um com worktree, branch de lab e VM próprios
(NIER_LAB_CPUS=4 NIER_LAB_MEM=4G; no máximo 4 VMs no total, contando a 022 se ela correr junto).
```

## Estratégia

MVP = frente 0 + A (barra nova com o centro fixo e os ícones de estado; clique abre o SYSTEM). Depois C (bandeja), D (clima) e B
(janelinha: TRAY, menu do app e DATE só ficam completos com ela). Se for preciso cortar, a US9 (DATE/UPDATE) é P3 e sai primeiro:
sem DATE o clique no relógio não faz nada; sem UPDATE o selo abre o menu como hoje.
