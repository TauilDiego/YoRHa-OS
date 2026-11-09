---
description: "Tarefas da 017: bloqueio, tempo sem uso e tampa"
---

# Tasks: bloqueio, tempo sem uso e tampa

**Input**: `specs/017-tela-de-bloqueio/` (`plan.md`, `research.md`, `data-model.md`, `contracts/`, `quickstart.md`)

**Testes:** pedidos pela spec, e a constituição exige evidência. Cada tarefa de teste nomeia a dela e roda dentro de
`lab/perf begin`/`end` (com `lab/perf status` logo depois do `begin`), com `NIER_LAB_CPUS=4 NIER_LAB_MEM=4G`, em 1080 e
1,25, e nas duas versões do Hyprland quando a tarefa diz `056+057`. Os caminhos `lab/…` são do repositório privado (branch
`lab-017` e as `lab-017-a` a `lab-017-c`). A senha de teste é trocada só na camada descartável e nunca aparece em log.

**Formato:** `[P]` roda em paralelo com as outras frentes; dentro de uma frente, em ordem. `[US#]` é a história da spec.
**TESTES-DO-DONO** marca o que só se prova em hardware: a tarefa escreve o item na lista da entrega e não se diz pronta por
ele (D11).

**Frentes (todas em Opus 5.5 high):** 0, A, B, C e J (`plan.md`). Cada agente commita só na própria branch; o repositório
privado não recebe push. Nenhuma tarefa roda na máquina do dono.

**As respostas do dono** (`plan.md`, Q1 a Q4, 09.11; D14 na spec): Q1 aceita, a opção de restaurar ligada (T005, T020); Q2
**rejeitada**, nenhum `yorha unlock` nem outro comando que destrave sem a senha: a T006 cai (o número fica), e a T020 prova o
caminho do TTY da FR-021; Q3 aceita, os pedidos do D-Bus fora da 0.1.0, com a linha nas notas e o vídeo no navegador na lista
do dono (T031, T033, T045); Q4 aceita, a frente C espera a 018 na `main`.

---

## Phase 1: Sondagens (feitas)

- [x] T001 Criar a worktree `YoRHa-OS-private-wt/lab-017` (branch `lab-017` da `lab-instalacao-dono`) e a camada `t-bloqueio-57` (`hypr-057`). **Feito; a camada foi apagada no fim.**
- [x] T002 Escrever os instrumentos `lab/017/sonda-ui/shell.qml`, `lab/017/sonda-inibe/shell.qml`, `lab/017/b4-matriz.guest` e `lab/017/tampa-falsa.py`, e rodar B1 a B9, B11, B12, B14 e B15 na 0.57, medidos. **Feito: sessão `2026-11-09T035548-vm-t-bloqueio-57-017-sondagens-do-plano-u46-lock-pam-fail` (pass); vereditos em `research.md`; cópias em `central/bloqueio-017/plano/`.**

**Checkpoint**: o dono respondeu Q1 a Q4 em 09.11 (princípio V).

---

## Phase 2: Frente 0, o contrato (sequencial)

**Goal**: os quatro serviços, a tela e o adaptador existem como esqueletos sobre fixtures; textos, catálogo, schemas e a
check estão congelados. **Independent Test**: com `lock-ready.json`, `yorha ipc lock dump` responde e SYSTEM › Power mostra as
9 linhas; com `YORHA_COMPOSITOR=none`, as linhas da 017 somem.

- [x] T003 Frente 0: escrever `lab/017/sondagens` (host) que repete B2 (queda, opção falsa e verdadeira), B4 (matriz), B6 (monitor recriado, Wayland, logind) e B8 (tampa falsa) numa camada, e rodar na `t-bloqueio-56` (`hypr-iso`, 0.56.2), medida. Diferença da 0.57 que mude o desenho volta pro dono antes da T014. **Evidência:** `results.txt` da 0.56.2 ao lado da 0.57 em `research.md`. **Feito (U56): `research.md`, "A 0.56.2 (T003)"; sessão `2026-11-09T151118-vm-t-bloqueio-56-017-frente-0-t003-sondagens-b2-b4-b6-b8-` (pass); nada muda o desenho; saídas em `central/bloqueio-017/frente-0/t003-056/`.**
- [x] T004 Frente 0: em `shell/services/compositor/HyprlandBackend.qml`, `NullBackend.qml` e `Compositor.qml`: capacidades `sessionLock`, `screenPower` e `lidSwitch` (esta falsa até a frente C), `lockRestore` (`getoption misc:allow_session_lock_restore` na subida e no `configreloaded`, antes de qualquer bloqueio), `setScreenPower`, `screenPowerStates`, `lidState` (`null` até a frente C), conforme `contracts/adaptador.md`. **Evidência:** `settings dump` com `backend`; `hyprctl` só em `shell/services/compositor/`; `YORHA_COMPOSITOR=none` dá as três falsas. **Feito (U56):** `check-017 --only contrato` (capacidades, `restoreAllowed` igual ao `getoption`, `none` dá as três falsas e esconde as 5 linhas; `hyprctl` só no adaptador). A 0.56.2 e a 0.57 respondem `bool` no `getoption`.
- [x] T005 Frente 0: `system/hypr/yorha-shell.lua`: o `pcall(hl.config, { misc = { allow_session_lock_restore = true, key_press_enables_dpms = true, mouse_move_enables_dpms = true } })` e o comentário do topo (`contracts/lado-do-compositor.md`). **Evidência:** na VM, `hyprctl getoption` das três dá `true`; com um `hyprland.lua` de teste pondo `false` depois do include, dá `false` (D2). **Feito (U56):** `contrato`: as três opções `true`; com o arquivo de teste pondo `false` depois do include, `false`, e o dump segue no `configreloaded` (D2); a cópia do `guest/hyprland.lua` do lab é igual ao bloco do produto.
- T006 **Caiu (Q2, rejeitada pelo dono em 09.11).** Era o `yorha unlock`. O produto não tem comando que destrave sem a senha; o caminho do TTY é a FR-021, provado na T020.
- [x] T007 Frente 0: esqueletos de `shell/services/Lock.qml`, `Idle.qml`, `Logind.qml` e `Lid.qml` com a interface de `contracts/servicos.md` e os campos de `data-model.md`, respondendo pelos fixtures `lock`, `idle`, `lid`, `sleep`; sem fixture, `Lock.lock()` só registra no log ("not implemented") e POWER › Lock continua com `loginctl lock-session`; registrar no `shell/services/qmldir`. **Evidência:** `qs` sobe sem erro de QML; `yorha ipc lock dump`, `idle dump`, `lid dump` respondem. **Feito (U56):** os quatro esqueletos respondem (`lock dump`, `idle dump`, `lid dump`); sem fixture, `Lock.lock("menu")` registra no log e roda o `loginctl lock-session` de antes. Acréscimos ao contrato em `contracts/servicos.md` (`locked`, `covering`, `preview`, `setSecure`, `Lid.note()`, `sleepDump()`, `Logind.lockedHint`).
- [x] T008 Frente 0: `shell/lock/LockScreen.qml` como esqueleto (um `WlSessionLock` ligado a `Lock.state`, uma superfície por tela com papel e o nome da tela; com fixture, as superfícies viram janelas `yorha-lock-preview` em vez de trancar, FR-071) e `shell/shell.qml` instanciando; ao trancar, fecha menu, diálogos e transmissões (FR-007). **Evidência:** com `lock-ready.json`, screenshot nos dois perfis, `LockedHint=no`, `journalctl` sem PAM. **Feito (U56):** com `lock-ready.json`, prévia `locked` numa janela `yorha-lock-preview` por tela, `LockedHint=no`, nenhuma conferência de PAM no `journalctl`; o menu fecha quando a tela cobre (FR-007); screenshots `contrato-lock-*` nos dois perfis.
- [x] T009 Frente 0: `shell/strings/Strings.qml`: `Strings.lock.*` ("LOCKED", "-Session", "YoRHa-Shell", "SESSION LOCKED", "Locked at %1", "%1 unread", "Authentication failed.", "Too many failed attempts. Try again in %1.", "Caps Lock is on.", "Locking in %1 s.", "Move the mouse or press a key to stay.", "The computer didn't sleep: %1 held it.", "Enter Unlock", "Esc Clear"), `Strings.settings.power.*` (as 9 linhas, as descrições, os valores, os textos de Lid closed: "Turn off this screen", "Suspend", "Hibernate", "Lock only", "Nothing", "Your config handles the lid.", "No lid on this machine.", o aviso de máquina acordada, o do `deep` com "test it on this machine first") e o motivo "hypridle is handling idle time." / "swayidle is handling idle time.". **Evidência:** `qs` sobe sem erro de QML; nenhum texto solto fora de `Strings.qml` (grep). **Feito (U56):** `Strings.lock` e `Strings.settings.power` (as linhas novas tiram texto, descrição e valores dali, como as das transmissões); o grep de texto solto nos arquivos novos dá vazio; `qs` sobe sem erro de QML.
- [x] T010 Frente 0 [US4]: `shell/fixtures/settings-default.json`, bloco `power`: Battery, Profile, Screen off after, Lock after, Suspend after, Lock before suspend, Lid closed (`sys.power.lid`, info), Lock clock, Lock information, com `requires` (`screenPower`, `sessionLock`); `shell/services/Settings.qml` `keys` com as seis chaves de `data-model.md` (valores, padrões, `config`) e o padrão de Suspend after decidido uma vez em `firstRun.power.suspendAfter` (FR-066: "15m" com bateria interna pelo UPower, "never" sem); `SettingsModel.retired` com `settings.power.{screen-off,suspend,lid}`; `SettingsModel` aceita o motivo "outra ferramenta" (emenda da 019 FR-004). **Evidência:** `settings dump`: 9 linhas em Power; numa VM sem bateria, Suspend after = Never; com o fixture `battery`, 15 min; `settings reset` volta as seis; `check-003` e `check-019 --only catalog` passam. **Feito (U56):** `contrato`: as 9 linhas em ordem; VM sem bateria → Never (gravado uma vez em `firstRun.power.suspendAfter`); fixture `battery` → 15 min; `settings reset` volta as seis e guarda o firstRun; o hypridle apaga as três linhas de tempo com o motivo; Lid closed por fixture (Suspend, Turn off this screen, Your config handles the lid., Lock only, o aviso de máquina acordada e o do `deep`). O `catalog` e o `adapter` da `check-019` passam (este com as 5 linhas da 017 na lista do `none`).
- [x] T011 Frente 0: schemas `specs/001-yorha-base-hud/contracts/fixtures.schema.json` (domínios `lock`, `idle`, `lid`, `sleep`) e `specs/003-settings-popup/contracts/settings.schema.json` (as chaves novas); fixtures `shell/fixtures/lock-{ready,typing,checking,failed,lockedout,caps,other-screen,idle-warning}.json` e `lid-{none,open,closed-other,closed-alone,lock-rule,person-bind}.json`, `sleep-{both,s2idle,deep,did-not-sleep}.json`. **Evidência:** todos validam num container do lab, 0 erros. **Feito (U56):** `lab/017/valida-schemas` num container: os 18 fixtures novos, todos os antigos e o `settings-default.json`, ERRORS 0 (sessão `2026-11-09T150625-container-017-frente-0-t011-schemas-e-fixtures-num`, pass).
- [x] T012 Frente 0: `shell/services/Session.qml`: POWER › Lock chama `Lock.lock("menu")` quando `sessionLock`; expõe `idleInhibitors` (os `idle`/`block` da lista que já lê) pro `Idle`. **Evidência:** `check-007 --only power` passa igual. **Feito (U56):** `contrato`: POWER › Lock sem fixture fecha o menu, registra a ação e chama `Lock.lock("menu")`; `idleInhibitors` e `refreshInhibitors()` expostos.
- [x] T013 Frente 0: criar `lab/check-017` no padrão da `check-019` (`--only`, `--profile`, `--hypr 056|057`, `results.txt`, `log_check`, `source` de `lab/017/block-*.sh`, os das frentes vazios), com os ajudantes `ldump` (`yorha ipc lock dump`), `tampa close|open` (a `tampa-falsa.py` por `sudo systemd-run`), `hold_lid on|off`, `vm_sleep_wake` (suspender e `system_wakeup` pelo QMP, nunca `s2idle`), `headless`/`unheadless`, `inhibit_list_every_1s`, `password_grep` (procura a senha de teste em `ui.log`, dumps, `~/.local/state`, `/proc/*/cmdline`), `shell_down`/`shell_up`; mais `lab/017/block-contrato.sh` (T004 a T012). Documentar em `lab/README.md`. **Evidência:** `lab/check-017 --only contrato` em `t-bloqueio-0`. **Feito (U56):** `lab/check-017` com todos os ajudantes da tarefa (mais `gsession`, `locked_hint`, `wait_lock`, `log_has`, `menu_cat`), `lab/017/block-contrato.sh` e os blocos das frentes vazios; documentado no `lab/README.md`.
- [x] T014 Frente 0: rodar `check-003`, `check-007`, `check-019 --only contract,adapter,catalog` e `check-017 --only contrato`, medidas; **congelar o contrato**: commitar na `017-tela-de-bloqueio` e na `lab-017`, escrever os ids aqui, criar `017-a`, `017-b`, `lab-017-a`, `lab-017-b`. **Evidência:** `results.txt` sem FAIL novo; `git worktree list`. **Feito (U56), na `t-bloqueio-0` (0.57), sessão `2026-11-09T171432-vm-t-bloqueio-0-017-frente-0-t014-contrato-check-003-007` (pass):
`check-017 --only contrato --hypr 057` 48/0 nos dois perfis; `check-019 --only contract,adapter,catalog` 88/0; `check-003` 20/5 e
`check-007` com os mesmos 5 FAIL que a `main` 08da116 dá na mesma VM (SC-001: a barra preta da 0.57 sem o quirk no `hyprland.lua` do
lab; SC-004, SC-005, SC-003 e FR-012: o kitty não abre janela na `hypr-057`, sem EGLConfig), então nenhum FAIL novo. Evidência em
`central/bloqueio-017/frente-0/t014-*` (`t014-base-main-*` é a base). Congelado: `lab-017` a7ef93f; `017-tela-de-bloqueio` 0384947. Worktrees das
frentes: `YoRHa-OS-wt/017-a` e `017-b` (de 0384947), `YoRHa-OS-private-wt/lab-017-a` e `lab-017-b` (de a7ef93f).

**Checkpoint**: contrato congelado. A e B começam juntas (2 VMs). C espera a 018 na `main`.

---

## Phase 3: Frente A, o bloqueio e a senha [P] (US1, US2, US3, US8, US10)

**Goal**: trancar de verdade, desbloquear pelo PAM, sobreviver à queda, duas telas, a cara do protótipo. **Independent Test**:
`lab/check-017 --only bloqueio,senha,queda,telas,visual` passa nas duas versões.

- [ ] T015 [P] [US1] Frente A: `Lock.qml` de verdade: `lock(source)` com a conferência de outro bloqueador (`pgrep -x hyprlock swaylock gtklock waylock`, `LockedHint` sem ter sido ele; achou: `heldByOther`, log, nada na tela, R6), a marca `lock.state` escrita no pedido por `mv`, `cardScreen` = `Compositor.focusedScreen`, `confirmed` do `secure`, `LockedHint` por `Logind.setLockedHint` (o esqueleto de B já tem), `unlockedBySystem`, `screenGone`. **Evidência:** `lock dump` em cada transição; `loginctl show-session -p LockedHint`.
- [ ] T016 [P] [US2] Frente A: a senha em `Lock.qml`: `PamContext { config: "login" }`, `submit` sem PAM com o campo vazio, a resposta dada uma vez e o texto zerado, `checking` trava teclas e Enter, as mensagens do PAM mapeadas ("locked due to" → `lockedOut`), `lockoutLeft` de `faillock --user $USER` + `unlock_time`/`deny` do `/etc/security/faillock.conf` (padrões 600 e 3), Caps Lock pelo estado do teclado. **Evidência:** `check-017 --only senha` (056+057): errada, travada com "Try again in m:ss" contando, a certa depois do tempo, Caps Lock, campo vazio sem linha no `journalctl`; `password_grep` vazio.
- [ ] T017 [P] [US1] Frente A: `shell/lock/{LockPaper,LockClock,StatusCard,AuthCard,PasswordSquares}.qml` e o `LockScreen` completo (direção A, réguas em y 48 e 1012, relógio grande/pequeno/nenhum por `lock.clock`, Status por `lock.info`, quadrados com "…", Backspace, Esc, a barra de teclas, o anel Loading_Circle, tamanho do jogo pela altura de cada tela, `Tokens.vline`), as outras telas só com papel, cabeçalho, relógio, data e marca (FR-008 a FR-013, FR-061, FR-064). **Evidência:** screenshots de cada estado por fixture, nos dois perfis.
- [ ] T018 [P] [US1] Frente A: a entrada e a saída: triângulos do menu de pausa só com `source = menu` (0,3 s), corte nos outros (papel no primeiro quadro, painéis em fade), saída com os painéis em 120 ms e triângulos de 0,23 s; Reduce motion só corte e fade (FR-005, FR-006, FR-013). Se os triângulos deixarem um quadro do desktop (B13), fica o corte e a tarefa registra. **Evidência:** `lab/burst` a cada 0,25 s nas duas entradas e na saída.
- [ ] T019 [P] [US2] Frente A: `shell/lock/Interference.qml` (as faixas do boot, 1 a 8 quadros, conteúdo deslocado, sem faixa com Reduce motion) e os sons de erro e de Enter por "Interface sounds"; nenhum som ao digitar (FR-016, FR-017). **Evidência:** `lab/burst`; o log de sons do `UiSound` só com `error` e `confirm`.
- [ ] T020 [P] [US3] Frente A: a volta depois da queda: ao subir, marca ∧ `Compositor.lockRestore` → `lock("restore")` com o campo vazio; marca ∧ opção falsa → não pede nada, `restoreBlocked`, uma linha no log; o README com o caminho do TTY da FR-021 (a volta sozinha em uns 2 s; senão TTY, `yorha shell restart` e a senha; senão `loginctl terminate-session <id>`), sem citar o comando de escape do Hyprland. **Evidência:** `check-017 --only queda` (056+057): `kill -9` e `kill -STOP` com a sessão trancada, 5 vezes cada, nenhum quadro do desktop e a tela de volta em até 10 s (SC-004); pedido e morte antes de trancar; o shell que não volta → `yorha shell restart` pelo TTY (`lab/key`) traz a tela de bloqueio de volta → a senha destrava, com `lab/burst` do começo ao fim e nenhum quadro do desktop em momento nenhum; a opção falsa no arquivo de teste sem laço de subidas (contar `start` no log por 30 s) e a sessão encerrada pelo TTY.
- [ ] T021 [P] [US8] Frente A: duas telas: as teclas de qualquer superfície vão pro estado do cartão (B14), o cartão não segue ponteiro nem clique, tela nova coberta desde o primeiro quadro, a tela do cartão saindo passa o cartão com os caracteres e o estado (FR-058 a FR-063). **Evidência:** `check-017 --only telas`: dump e screenshots das duas, `lab/click` na outra, `lab/key`, headless removida e recriada.
- [ ] T022 [P] [US1] Frente A: com a tela trancada, transmissões e OSD não aparecem e o Status conta as não lidas (FR-007, US1.6); bloquear duas vezes dá uma tela só; bloquear durante a contagem da DISPLAYS deixa o arranjo voltar (edge cases). **Evidência:** dump, screenshots, `notify-send` com a tela trancada.
- [ ] T023 [P] [US10] Frente A: `lab/017/block-{bloqueio,senha,queda,telas,visual}.sh` completos (US1, US2, US3, US8, US10, SC-001 a SC-004, SC-008, SC-010, SC-011), e a rodada da frente nas duas versões, medida. **Evidência:** `results.txt` sem FAIL; duas capturas iguais por estado (`lab/diffshot`).
- [ ] T024 [US1] Frente A: **TESTES-DO-DONO**, entrega A: a senha da conta dele, o `faillock` dele, o Caps Lock físico, notebook 1,25 + Dell 1 com o cartão na tela do foco, o atalho trocado pra `loginctl lock-session`. **Evidência:** a lista em `TESTES-DO-DONO.md` da branch.

---

## Phase 4: Frente B, o tempo sem uso e o sono [P] (US4, US5, US9)

**Goal**: aviso, bloquear, apagar e suspender sozinhos; suspender sempre já trancado; conviver com o hypridle.
**Independent Test**: `lab/check-017 --only sem-uso,sono,convivencia` passa nas duas versões.

- [ ] T025 [P] [US5] Frente B: `Logind.qml` de verdade: o `gdbus monitor` filtrado pela sessão e pelo manager, `Lock`/`Unlock` → `Lock.lock("logind")`/`Lock.unlockedBySystem()`, as propriedades da tampa e do sono por `busctl get-property` (e o `PropertiesChanged` de `LidClosed`), `setLockedHint`, `suspend()`, `sleepCount` de `/sys/power/suspend_stats/success`, e o atraso: filho `systemd-inhibit --what=sleep --mode=delay --who=YoRHa-Shell` vivo com Lock before suspend ligado e a sessão aberta, morto no `lockConfirmed` (ou na hora, já trancada, ou com outro bloqueador, FR-056), recriado no `PrepareForSleep(false)`. **Evidência:** `check-017 --only sono`: a ordem `PrepareForSleep` → `secure` → filho morto → `PM: suspend entry` pelo `journalctl -o short-unix` (medido em B11: 42 ms e 15 ms), 10 suspensões da VM, nunca `block` na lista a cada 1 s (SC-007).
- [ ] T026 [P] [US5] Frente B: o sono sem o shell: ao subir, `sleepCount` maior que o da marca, sem marca de bloqueio e com Lock before suspend → `Lock.lock("sleep")` (FR-040); o bloqueio que não confirma em 5 s deixa dormir e o log diz (FR-037). **Evidência:** suspender a VM com o shell parado (`kill -STOP` e depois `kill -9`), acordar, o dump trancado; um fixture que atrasa a confirmação.
- [ ] T027 [P] [US4] Frente B: `Idle.qml` de verdade: quatro `IdleMonitor` com `respectInhibitors: true` em `Loader`s, recriados a cada mudança (B6), parados com os inibidores `idle`/`block` do logind, com hypridle/swayidle (`pgrep -x` e o inibidor `who=hypridle`, B15) e com fixture; `YORHA_IDLE_SCALE` divide os tempos; bloquear antes de apagar quando vencem juntos; com a tela trancada, apagar e suspender continuam. **Evidência:** `check-017 --only sem-uso`: com a escala, cada ação no tempo com no máximo 5 s de erro (SC-005); a linha mudada vale na hora e o tempo recomeça (US4.7).
- [ ] T028 [P] [US4] Frente B: `shell/lock/IdleVeil.qml`: o véu a 60% em 1,5 s numa camada `yorha-idle`, sem desfoque, a transmissão "Locking in N s." com a linha de 3 px; cancela com tecla ou movimento em 170 ms, e a tecla chega no programa; sem aviso com a tela apagada (FR-033). **Evidência:** `lab/burst`; o arquivo criado pelo comando digitado no kitty.
- [ ] T029 [P] [US4] Frente B: apagar e acender pelo adaptador (`setScreenPower`), `screenOffByUs`, acender ao subir o que o shell apagou (FR-035). **Evidência:** `dpmsStatus` em `hyprctl monitors -j`; uma tecla acende com o shell parado (B7, opções do T005).
- [ ] T030 [P] [US4] Frente B: Suspend after pede `Logind.suspend()`; com a tela trancada à mão, apagar e suspender nos tempos de sempre (US4.5, US4.8). **Evidência:** dump, `journalctl`.
- [ ] T031 [P] [US9] Frente B: convivência: as três linhas apagadas com o motivo enquanto hypridle ou swayidle rodam, e de volta quando param; o outro bloqueador (segunda instância do Quickshell, porque o hyprlock aborta na VM) primeiro → `heldByOther` e o sono solto; o produto primeiro → o outro abre por cima sem ninguém morrer (opção ligada). As notas da release ganham o limite do D-Bus (Q3). **Evidência:** `check-017 --only convivencia`: dump, screenshot, contagem de ações do produto, `pgrep`.
- [ ] T032 [P] Frente B: `lab/017/block-{sem-uso,sono,convivencia}.sh` completos (US4, US5, US9, SC-005 a SC-007) e a rodada da frente nas duas versões, medida. **Evidência:** `results.txt` sem FAIL.
- [ ] T033 [US5] Frente B: **TESTES-DO-DONO**, entrega B: POWER › Suspend e acordar já trancado (o primeiro quadro, que a VM não mostra: B11), o vídeo no navegador, o padrão com a bateria de verdade, os tempos na sensação. **Evidência:** a lista em `TESTES-DO-DONO.md` da branch.

---

## Phase 5: Frente C, a tampa e o sono profundo (US6, US7; depois da 018 na `main`)

**Goal**: a regra do dono pra tampa, com o shell no ar ou não, e a linha Lid closed que explica e avisa. **Independent Test**:
`lab/check-017 --only tampa,deep` passa nas duas versões.

- [ ] T034 [US6] Frente C: trazer a `main` (com a 018) pra `017-c`; emendar `specs/018-monitores/contracts/lado-do-compositor.md` com a parte da tampa (`contracts/lado-do-compositor.md` desta spec), com o OK de quem coordena. **Evidência:** o diff do contrato.
- [ ] T035 [US6] Frente C: `system/hypr/yorha-displays.lua`: o switch por `hl.get_devices` com "Lid Switch" de reserva, o bind da pessoa anotado (FR-048), os binds `switch:on/off` registrados depois da leitura com `locked = true`, fechar com outra tela ligada (apaga a embutida sem gravar, `offByLid`), abrir (`disabled = false` e a restauração do conjunto), a exceção na guarda da FR-049, `status().lid`. **Evidência:** `check-017 --only tampa` (056+057), com o shell parado: `monitors all -j`, `workspaces -j`, `sha256sum` do estado da 018 igual.
- [ ] T036 [US6] Frente C: `lib/yorha/displays.sh`: o `yorha displays sync` lê `LidClosed` e o Lua aplica a regra na sessão que começa fechada (FR-045). **Evidência:** reiniciar o Hyprland da VM com a tampa falsa fechada e a headless: a embutida apagada logo depois do login.
- [ ] T037 [US6] Frente C: `HyprlandBackend.lidState` e `lidSwitch` verdadeira com o lado de lá presente; `Lid.qml`: `action` (FR-046, FR-047, FR-048), o pedido de suspensão quando o sono não vem em 5 s com a regra suspender/hibernar (FR-043), o "não dormiu" ao abrir (FR-052, por `sleepCount` e a lista do logind); `SysPower` chave `lid`. **Evidência:** dump e screenshot de cada variante por fixture; na VM, a tampa fechada sem outra tela com o logind segurado: o produto pede, o `journalctl` mostra.
- [ ] T038 [US7] Frente C: o card de Lid closed: os dois casos, o modo de sono de `/sys/power/mem_sleep`, o aviso e o comando do `deep` copiado no Enter (`contracts`/R9), a medida só com `last_hw_sleep` presente (FR-049 a FR-051). **Evidência:** fixtures `sleep-*`: screenshot, dump, a área de transferência da VM; `sha256sum` de `/etc` e `cat /sys/power/mem_sleep` iguais antes e depois (US7.5).
- [ ] T039 [US6] Frente C: o cartão passa pra outra tela quando a tampa fecha com a sessão trancada, com o que foi digitado (US6.7); a tampa fecha durante os triângulos (o corte vence); abrir e fechar em menos de 1 s (vale o último). **Evidência:** dump, screenshot, `lab/burst`.
- [ ] T040 [US7] Frente C: `lab/017/block-{tampa,deep}.sh` completos (US6, US7, SC-009) e a rodada da frente nas duas versões, medida. **Evidência:** `results.txt` sem FAIL.
- [ ] T041 [US6] Frente C: **TESTES-DO-DONO**, entrega C: fechar com o Dell e sem, desplugar o Dell com a tampa fechada, ligar e logar fechado, o `deep` (com o OK dele: o comando, a NVIDIA acordando, a mochila fria), o nome do switch de tampa dele no `lid dump`. **Evidência:** a lista em `TESTES-DO-DONO.md` da branch.

---

## Phase 6: Junção (sequencial)

- [ ] T042 Junção: merges de `017-a` e `017-b` (e de `017-c` quando vier) na `017-tela-de-bloqueio`; as mesmas nos `lab-017-*`. **Evidência:** `git log --first-parent`.
- [ ] T043 Junção: as emendas nas specs antigas: 018 FR-049, US5.7, SC-006 e FR-031 (a tampa); 019 FR-004 (o motivo "outra ferramenta"), FR-041 (as chaves), FR-006 (o reset), a tabela das 31 opções e o contrato do adaptador; 007 POWER › Lock; a 017 FR-014, FR-019 a FR-021, FR-031 e FR-055 reescritas como no `plan.md` ("As contradições, resolvidas"). **Evidência:** o diff.
- [ ] T044 Junção: rodada inteira: `check-017`, `003`, `007`, `008`, `018`, `019` em 1080 e 1,25, nas duas versões, em `t-juncao-17-1` (0.56.2) e `t-juncao-17-2` (0.57), cada uma medida; log sem WARN nem ERROR (SC-013). **Evidência:** `results.txt`, resumos do `lab/perf`.
- [ ] T045 Junção: o antes e depois de SYSTEM › Power e a tela de bloqueio contra o protótipo (SC-011) numa página de revisão; `TESTES-DO-DONO.md` com as três listas; as notas da release (o limite do D-Bus, o instante simultâneo de dois bloqueadores, o caminho do TTY sem comando que destrave). **Evidência:** o link da página.

---

## Dependências e ordem

- Phase 1 feita → **OK do dono** → Phase 2 (T003 primeiro; T014 congela).
- A e B em paralelo depois da T014. B usa `Lock.lock()` e `lockConfirmed` do contrato; A usa `Logind.setLockedHint` do contrato.
- C depois da T014 **e** da 018 na `main` (Q4).
- J depois de A e B; C entra na junção quando chegar (a 017 não se diz pronta sem ela).

## Exemplo de paralelo

```text
Depois da T014:
  agente A (017-a, t-bloqueio-a): T015 → T016 → … → T024
  agente B (017-b, t-bloqueio-b): T025 → T026 → … → T033
Com a 018 na main:
  agente C (017-c, t-bloqueio-c): T034 → … → T041
```

## Estratégia

MVP = frentes 0 e A: o bloqueio de verdade, com senha e queda (US1 a US3). O dono já troca o atalho e confere a lista A. Depois
B (tempo sem uso e sono) e, com a 018, C (tampa). Total: 44 tarefas (2 feitas; a T006 caiu): 11 na frente 0, 10 em A, 9 em B, 8 em C, 4 na junção.
