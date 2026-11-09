---
description: "Tarefas da 018: a aba DISPLAYS"
---

# Tasks: a aba DISPLAYS

**Input**: `specs/018-monitores/` (`plan.md`, `sondagens.md`, `data-model.md`, `contracts/`, `quickstart.md`)

**Testes:** pedidos pela spec, e a constituição exige evidência. Cada tarefa de teste nomeia a dela e roda dentro de
`lab/perf begin`/`end` (com `lab/perf status` logo depois do `begin`), com `NIER_LAB_CPUS=4 NIER_LAB_MEM=4G`, em 1080 e
1,25, e nas duas versões do Hyprland quando a tarefa diz `056+057`. Os caminhos `lab/…` são do repositório privado
(branch `lab-018` e as `lab-018-a` a `lab-018-c`).

**Formato:** `[P]` roda em paralelo com as outras frentes; dentro de uma frente, as tarefas vão em ordem. `[US#]` é a
história da spec; `US2.4` é o cenário 4 da história 2. **TESTES-DO-DONO** marca o que só se prova em hardware: a tarefa
escreve o item na lista do dono e não se diz pronta por ele (SC-009).

**Frentes (todas em Opus 5.5 high):** 0, A, B, C e J. Worktrees, VMs e arquivos de cada uma estão em `plan.md`. Cada
agente commita só na própria branch, nunca na `main`, e o repositório privado não recebe push. Nenhuma tarefa roda na
máquina do dono.

**Dependem das respostas do dono** (`plan.md`, Q1 a Q4): T004 e T005 assumem o estado em Lua (Q1), o ajudante
`yorha displays sync` (Q2) e a restauração do login no `hyprland.start` (Q3); T039 assume o Q4. Outra resposta muda essas
tarefas antes da T015.

---

## Phase 1: Sondagens (feitas)

**Purpose**: provar na VM, antes de qualquer código, o que a spec listou em "O que o plano precisa provar antes".

- [x] T001 Criar a worktree `YoRHa-OS-private-wt/lab-018` (branch `lab-018` da `lab-019`) e as camadas `t-displays-56` (`hypr-iso`) e `t-displays-57` (`hypr-057`). **Feito.**
- [x] T002 Escrever `lab/018/spike/yorha-displays.lua` (protótipo do lado de lá), `lab/018/sondagens`, `sondagens.guest` e `sondagens-extra.guest`, com um controle negativo por sondagem. **Feito.**
- [x] T003 Rodar S0 a S12 nas duas versões, medidas, e registrar em `sondagens.md`, com a cópia das evidências em `central/displays-018/sondagens/`. **Feito: `2026-11-07T001747-…-t-displays-56-…`, `2026-11-07T001759-…-t-displays-57-…` e as sessões da rodada extra; verdictos em `sondagens.md`. Nenhuma sondagem devolveu um requisito pro dono: FR-033, FR-036, FR-039 e FR-038 se provam como escritos.**

**Checkpoint**: o plano e estas tarefas esperam o OK do dono (princípio V), inclusive Q1 a Q4 do `plan.md`. **OK do dono
em 09.11.2026** ("manda bala"): o plano como está e as quatro recomendações (Q1 Lua, Q2 o ajudante, Q3 o `hyprland.start`,
Q4 `monitorSet`).

---

## Phase 2: Frente 0, o contrato (US1, US2, US8; sequencial)

**Goal**: o lado de lá, o adaptador, o serviço e a aba existem como esqueletos que funcionam sobre fixtures; a API Lua,
a interface do serviço, os textos e os schemas estão congelados. **Independent Test**: com o fixture `displays-default`,
o menu abre em DISPLAYS, lista as telas e o `displays dump` responde; sem o include, Apply apagado com o motivo.

### O lado de lá e o CLI

- [x] T004 Frente 0: criar `system/hypr/yorha-displays.lua` a partir do spike (só o modo `merge`, sem os contadores, o `log` e os modos `top`/`reloaded` da sondagem), com a API de `contracts/lado-do-compositor.md` (`version`, embrulho, estado em caixa, `status()`, `try`, `keep`, `revert`, `forget_set`, `sync`, restauração fundida na regra da pessoa, emissão por nome depois da reserva e no `config.reloaded`, `hyprland.start`, 1 s de espera no hotplug, recusa de `all off`, `version` no estado com a leitura de versões antigas convertendo na memória, FR-018, FR-021, FR-022, FR-024, FR-025, FR-032, FR-037, FR-038, FR-042, FR-045, FR-046); em `system/hypr/yorha-shell.lua`, o `pcall(dofile, here .. "/yorha-displays.lua")` e o comentário do topo dizendo que o único arquivo escrito é o estado de monitores. **Evidência:** na `t-displays-0`, `hyprctl repl 'return YORHA_DISPLAYS.version'` responde; `lab/018/sondagens --only guest` passa com o arquivo do produto no lugar do spike (0 FAIL, 056). **Feito (U45, 09.11):** `lab/018/sondagens t-displays-0 --only guest --produto` (0.56.2, VM em 1080) 43 PASS 0 FAIL, `YORHA_DISPLAYS.version` = 1; em hidpi o S4f dá 1,6 no lugar de 1,5 (escala sem pixel inteiro em 2560, não é do produto), e o S5/S8 do spike eram roteiro (corrigido). `central/displays-018/frente-0/sondagens-produto-056-boot1080/`.
- [x] T005 Frente 0: `lib/yorha/displays.sh` e `bin/yorha displays sync|forget|dump` (`contracts/ipc.md`, FR-028): o `sync` lê `configerrors -j` primeiro, depois `monitors all -j`, `workspacerules -j` e `getoption cursor:default_monitor`, e escreve `$XDG_RUNTIME_DIR/yorha-shell/displays-sync.lua` por `mv`; **nunca** chama `eval`, `repl` nem `dispatch`. **Evidência:** com o shell parado, `yorha displays sync` deixa o arquivo e `YORHA_DISPLAYS.set_key()` passa a ter a tela apagada (S12 com o produto); `yorha displays forget` renomeia pra `.bak`; `configerrors` continua com conteúdo depois de um `sync` com erro na config. **Feito:** `lab/018/prova-ajudante` 6 PASS 0 FAIL: o sync deixa o arquivo (31 a 67 ms), `set_key()` passa a ter a tela apagada depois do ajudante pedido pelo Lua (≤ 134 ms), o sync não chama eval/repl/dispatch, `forget` renomeia pra `.bak` sem compositor, `configerrors` continua com conteúdo. `t005-ajudante-056/`.

### O adaptador e o serviço

- [x] T006 Frente 0: em `shell/services/compositor/HyprlandBackend.qml`, `NullBackend.qml` e `Compositor.qml`: `monitorSet`, `displays`, `refreshDisplays`, `displaysRead`, `displaysTry/Keep/Revert/ForgetSet`, `displaysDone`, `focusMonitor`, o leitor do Lua serializado, a espera por uma leitura de config em andamento, e `mirrorOf` traduzido de id pra nome (`contracts/adaptador.md`). Fixtures `monitors` e `displays` ligam `monitorSet` e desligam toda escrita. **Evidência:** `settings dump` com `backend`; `hyprctl` citado só em `shell/services/compositor/`; `YORHA_COMPOSITOR=none` dá `monitorSet` falso. **Feito:** `check-018 --only lado`: `settings dump` com `backend`, `hyprctl` só em `shell/services/compositor/` (fora só em comentários), `none` dá `monitorSet` falso; um Apply pelo shell vira tentativa no compositor e o Revert volta. **Mudou do plano:** `monitorSet` é do backend e `displays.available` diz se o lado de lá responde; `status()` em JSON (sem leitor de Lua serializado); ver `contracts/`.
- [x] T007 Frente 0: `shell/services/Displays.qml` como esqueleto com a interface congelada (`screens`, `draft`, `set`, `apply`, `keep`, `revert`, `discard`, `forgetSet`, `identify`, `messages`, `dirty`, `trial`, `drift`, `dump`), lendo `Compositor.displays` e numerando as telas (embutida primeiro, depois por descrição, FR-004; `embedded` = nome começando com `eDP-`, `LVDS-` ou `DSI-`), mais os comandos de teste `yorha ipc displays open|set|apply|keep|revert|discard|identify` como esqueleto (`contracts/ipc.md`, FR-064); registrar no `qmldir`. **Evidência:** `yorha ipc displays dump` responde com o fixture. **Feito:** `yorha ipc displays dump` responde com `displays-two` (2 telas, CONFIG, `saved`), e a tentativa do fixture conta, mantém e salva só na memória (Hyprland igual). `fixtures/`. O conjunto da interface é `screenSet` (o nome `set` é a função).
- [x] T008 Frente 0: `shell/pause/PauseMenu.qml` ganha a aba `displays` depois de `windows` (FR-001), `hiddenTabs` no `dump` sem `monitorSet`, e `pause open displays`; `shell/pause/DisplaysPage.qml` como esqueleto da página B (lista e mapa vazios com o cabeçalho do conjunto). **Evidência:** `pause dump` lista 6 abas; com `none`, `hiddenTabs: ["displays"]`; screenshot nas duas telas com as abas cabendo nos 214 px. **Feito:** `pause dump` com 6 abas (214 px de jogo cada, 1080 e hidpi), `hiddenTabs: ["displays"]` com `none` e 5 abas; screenshots `aba-displays-two-{1080,hidpi}.png`. `pause open displays` vira `pause tab displays` (o IPC do Quickshell não tem argumento opcional).
- [x] T009 Frente 0: `shell/strings/Strings.qml`: `Strings.pause.tabs.displays`, `Strings.displays.*` (as 7 linhas e o grupo ALL SCREENS, as marcas, as mensagens da FR-014, FR-020, FR-026, FR-027, FR-030, FR-040, FR-044, FR-048, FR-051, o diálogo Keep, "The last screen on can't be turned off.", "Brightness and night light. Arranging your displays has its own tab.") em inglês; nada de texto solto em outros arquivos. **Evidência:** `qs` sobe sem erro de QML. **Feito:** `Strings.displays` com os textos do protótipo (1794017700-da09) e os das FRs que ele não tinha; `qs` sobe sem WARN/ERROR (`log_check` da `check-018`, `check-003`, `check-007`).
- [x] T010 Frente 0: `specs/001-yorha-base-hud/contracts/fixtures.schema.json` (domínios `monitors` ampliado e `displays`, `data-model.md`) e `specs/003-settings-popup/contracts/settings.schema.json` (a ação `pause-tab` com `tab`); criar `shell/fixtures/displays-default.json`, `displays-two.json` (notebook + externa), `displays-twins.json`, `displays-refused.json`, `displays-mode-gone.json`, `displays-no-include.json`, `displays-unreadable.json` (FR-062). **Evidência:** todos os JSON de `shell/fixtures/` validam contra os schemas num container do lab, 0 erros. **Feito:** `lab/018/valida-fixtures` (container `archlinux` + `python-jsonschema`): 38 arquivos, 0 erros, e 3 controles negativos recusados. `t010/`.
- [x] T011 Frente 0 [US8]: `shell/fixtures/settings-default.json`, bloco `display`: saem Resolution, Refresh rate e Scale; entra `Arrange displays…` (`type: action`, `action: "pause-tab"`, `tab: "displays"`, `requires: "monitorSet"`); o `about` novo (FR-058). `SettingsModel` ganha a ação `pause-tab` (abre o menu de pausa na aba, pelo `shell.qml`), e `retired` continua com as três chaves (FR-059). **Evidência:** `settings dump`: Display com 3 linhas; Enter em Arrange displays… abre DISPLAYS (dump); `check-003` passa igual. **Feito:** `settings dump`: Display com `brightness`, `night`, `arrange`; Enter em Arrange displays… abre DISPLAYS (teclas reais, bloco `lado`); `check-003` 25/0 em 1080 e em hidpi; `retired` igual.

### A check

- [x] T012 Frente 0: criar `lab/check-018` no padrão da `check-019` (`--only`, `--profile`, `--hypr 056|057`, `results.txt`, `log_check`), que faz `source` de `lab/018/block-{lado,tentativa,arquivo,conjuntos,aba,mapa,visual,telas,principal,avisar,display}.sh` (os das frentes começam vazios), com `--hypr 056|057` só rotulando a pasta e o `results.txt` (a camada é a `NIER_LAB_VM`), e com os ajudantes `hcall` (`hyprctl repl 'return YORHA_DISPLAYS…'`), `headless <nome>`/`unheadless`, `set_wait <tela> <scale> [ms]`, `poll_transitions`, `state_sha`, `cfg_write` (um `hyprland.lua` de teste com o include do produto), `shell_down`/`shell_up`, e o reboot da VM se o Hyprland travar (como a `prova-base`). Documentar em `lab/README.md`. **Evidência:** `lab/check-018 --only lado` roda em `t-displays-0`. **Feito:** `lab/check-018` (lab-018-f0) com os ajudantes e os 11 blocos (os de A, B e C vazios, uma linha INFO); `lab/README.md`. `check-018 --only lado` roda em `t-displays-ui`.
- [x] T013 Frente 0: `lab/018/block-lado.sh`: FR-027 (sem o include: Apply apagado com o motivo, dump; include de outra `version`: idem), FR-061 (`YORHA_COMPOSITOR=none`: aba e atalho somem, `hiddenTabs`), US2.12, `yorha displays dump` com o shell parado, e a busca de `hyprctl` fora do adaptador. **Evidência:** `results.txt`, screenshots. **Feito:** `lab/018/block-lado.sh`: 29 PASS 0 FAIL em 1080 e hidpi (`check-018-lado-056/`, screenshots `lado-*`).
- [x] T014 Frente 0: ajustar `lab/check-007` (a lista de 6 abas, o bloco `gallery` contando `Tab`) e rodar `check-003`, `check-007` e `check-019 --only contract,adapter` em `t-displays-0`, medidas. **Evidência:** `results.txt`/`summary.txt` sem FAIL novo em relação à `019-sistema-real`. **Feito:** `check-007` com 6 abas 77/0; `check-003` 25/0 e 25/0; `check-019 --only contract,adapter` 42/2: os 2 FAIL são o US7.1, cujo `want` em `lab/019/block-adapter.sh` ainda lista as 3 linhas que a FR-058 tirou (o `hidden` traz `display.arrange`, como a spec diz); a troca é da T036 (frente C, dona da `check-019`). `check-014 --only install,encaixe` 20/0 com a `018-monitores` instalada, e na máquina instalada `YORHA_DISPLAYS.version` = 1 pelo `yorha-shell.lua`. O bloco `gallery` não muda: a galeria tem a lista de abas dela, fixa.
- [x] T015 Frente 0: **congelar o contrato:** commitar na `018-monitores` e na `lab-018`, escrever os dois ids aqui, e criar as worktrees `018-a`, `018-b`, `018-c` e `lab-018-a` a `lab-018-c` a partir deles. **Evidência:** `git worktree list`. Depois disso, a API Lua, a interface de `Displays.qml`, `Strings`, `qmldir`, schemas, `PauseMenu` e o bloco `display` não mudam mais no paralelo. **Feito (09.11):** contrato congelado em `018-monitores` 3f61d55 (o código e as marcas; este registro é o commit seguinte) e `lab-018-f0` 533fb78 (a `lab-018` da frente 0, por pedido de quem coordena: saiu da `lab-instalacao-dono` + `lab-018`). As worktrees `YoRHa-OS-wt/018-a`, `018-b`, `018-c` saem do commit deste registro, e `YoRHa-OS-private-wt/lab-018-a`, `lab-018-b`, `lab-018-c` da `lab-018-f0`; `git worktree list` em `central/displays-018/frente-0/worktrees.txt`.

**Checkpoint**: contrato congelado. As três frentes começam juntas (3 VMs; a quarta fica livre pro dono ou pra outra spec).

---

## Phase 3: Frente A, o lado de lá de verdade (US2, US4, US5)

**Goal**: a tentativa, a regra do arquivo e os conjuntos valem com o shell no ar, parado, morto e ausente, nas duas
versões. **Independent Test**: com o shell em `kill -STOP`, Apply volta sozinho; editar a linha e recarregar faz valer o
arquivo; a headless entra e sai e cada conjunto volta. VM: `t-displays-a` (0.56.2), depois `t-displays-a57`.

- [x] T016 [P] [US2] Frente A: `yorha-displays.lua`, a tentativa completa: snapshot com o último `monitors all -j` do ajudante (apagadas e espelhos), FR-049 na recusa e na volta, releitura 1 s depois pra FR-026 (o modo que não pegou volta na hora, com tela e modo na resposta), `forget_set` (FR-029), `status()` com `trial` e `remaining_ms`. **Evidência:** a T019. **Feito (U50, 09.11):** releitura 1 s depois do Apply (o `hl.monitor` em tempo de execução aplica no ciclo seguinte): o modo que não pegou volta a tentativa inteira com `lastRevert.refused` (tela, modo pedido e o que veio); releitura 1 s depois de voltar (`lastRevert.diff`, e a FR-049); snapshot com apagadas e espelhos; `forget_set`. Evidência na T019. A tela principal é da seção da frente C (embrulha `try`/`revert`/`keep`/`restore` por fora); aqui só `set.main` e as portas no Keep.
- [x] T017 [P] [US4] Frente A: a comparação (FR-033 a FR-036, FR-040): base por seletor no estado, comparação só quando o ajudante diz que não há erro de config (FR-035), esquecer por seletor em todos os conjuntos e reemitir a regra da pessoa (FR-034), reserva `""` contando pras telas sem regra (FR-034), porta fora da comparação, `fileRule` por tela no `status()`. **Evidência:** a T020. **Feito:** `base.monitors` no estado (primeiro Keep e todo reload/login sem erro que a mude); um seletor diferente esquece, em todos os conjuntos, as telas que pega (a reserva pras sem regra própria; `sets[*].ports` acha as de outros conjuntos; a porta atual fora); durante a leitura a regra que já difere da base vai como a pessoa escreveu; com erro de config nada é comparado e o valor do menu volta; no login a comparação vem antes da restauração; `fileRule` e `compare` no `status()`. Evidência na T020.
- [x] T018 [P] [US5] Frente A: os conjuntos (FR-043 a FR-050): `last_set`, a tela apagada pelo produto fica no conjunto, chave `<descrição>@<porta>` pra telas iguais (FR-044), conjunto nunca visto (FR-047), modo que sumiu (FR-048, por `available_modes`), espelho cuja fonte saiu (FR-050), `cursor.default_monitor` e a regra de workspace do principal na restauração (FR-054, FR-055). **Evidência:** a T021. **Feito:** conjunto nunca visto (herda do mantido por último, `sets[*].at`, a nova colada à direita, nada gravado), modo que sumiu (`substitute`, as vizinhas recoladas, o salvo fica), espelho sem fonte, FR-049 em toda restauração, restauração que só emite o que difere, `FALLBACK` fora do conjunto, a regra da pessoa por nome pra tela que sai (as regras velhas por porta sobrepunham a tela replugada: SC-006), um ajudante por vez. `cursor.default_monitor` e o workspace 1 da principal ficam na seção da frente C. Evidência na T021.
- [x] T019 [P] [US2] Frente A: `lab/018/block-tentativa.sh`: US2.1, US2.4 a US2.9, US2.11, US2.13; SC-002 com 20 rodadas por caso (shell normal, `kill -STOP`, `kill -9`), tempo medido, tudo de volta em até 18 s; SC-003 (VM desligada à força: `sha256sum` do estado antes e depois, `monitors all -j` depois do login); o reload e a tela saindo durante a contagem. **Evidência:** `results.txt` com os tempos, `sha256sum`. **TESTES-DO-DONO:** a tela que apagou de verdade, o painel recusando um modo sem sinal. **Feito:** `lab/018/block-tentativa.sh` (+ `lab/018/frente-a.sh`, `frente-a.guest`): 0.56.2 (`t-displays-a`) e 0.57.0 (`t-displays-a57`), 1080 e hidpi, 20 rodadas por caso: tudo de volta em 15,1 s do Apply (ver T022); US2.4 estado igual depois de 60 tentativas; US2.11 com `9000x9000@60` (o Hyprland cai em `5120x2160@50`); SC-003 com a energia cortada por QMP. O TESTES-DO-DONO fica pra lista da junção.
- [x] T020 [P] [US4] Frente A: `lab/018/block-arquivo.sh`: US4.1 a US4.10 com um `hyprland.lua` de teste (por nome, por `desc:`, só reserva, a regra acrescentada, a apagada, o comentário, outra opção, a porta trocando com a headless, o erro de config, o `hl.on` que chama `hl.monitor`, o shell parado); SC-004 (`sha256sum` do `hyprland.lua` igual); FR-039 por `poll_transitions` (0 transições num reload sem edição, 056 e 057). **Evidência:** `results.txt`, o arquivo de estado depois de cada passo. **Feito:** `lab/018/block-arquivo.sh`: US4.1 a US4.10, FR-039 0 transições (porta, `desc:`, só a reserva) nas duas versões, SC-004 19/19 conferências do `sha256sum`; o estado de cada passo em `estado-arquivo-*.lua`.
- [x] T021 [P] [US5] Frente A: `lab/018/block-conjuntos.sh`: US5.1, US5.2, US5.3 (a headless com outro nome), US5.5 a US5.9, US5.11; SC-005 com 20 trocas e o shell parado (`pgrep`), cada uma em até 3 s; SC-006 (um verificador lendo `monitors all -j` durante a rodada: nunca todas apagadas nem sobrepostas). **Evidência:** `results.txt` com os tempos. **TESTES-DO-DONO:** cabo de verdade, Dell de DP-1 pra DP-2, dock, suspender e voltar, duas telas iguais de verdade. **Feito:** `lab/018/block-conjuntos.sh`: SC-005 20/20 trocas com o shell parado em ~1,2 s, SC-006 sem nenhuma leitura com tudo apagado ou sobreposto, US5.1, US5.3 (a headless não tem descrição: outra porta é outra tela na VM; pela descrição fica com o dono), US5.5 a US5.9, US5.11.
- [x] T022 [P] Frente A: rodar `lab/check-018 --only lado,tentativa,arquivo,conjuntos --profile both` em `t-displays-a` e `--hypr 057` em `t-displays-a57` (uma por vez, pra não passar de 4 VMs), medidas; commitar em `018-a` e `lab-018-a`. **Evidência:** `results.txt` das duas versões, resumo do `lab/perf`. **Feito (U50, 09.11):** 0.56.2 em `t-displays-a` (`hypr-iso`) **117 PASS 0 FAIL** e 0.57.0 em `t-displays-a57` (`hypr-057`) **117 PASS 0 FAIL**, os dois com `--profile both`, `018-a` d708153 + `lab-018-a` ca280a9. SC-002 20/20 por caso, perfil e versão, de volta em 15077 a 15162 ms do Apply; SC-005 20/20 em 1145 a 1274 ms; SC-006 sem violação; FR-039 0 transições; SC-003 sha256 igual. `lab/perf`: `2026-11-09T070224-vm-t-displays-a-018-frente-a-t022-check-018-lado-tentati` (pass, CPU 3092,4 s, RSS máx. 3719,6 MB) e `2026-11-09T083439-vm-t-displays-a57-018-frente-a-t022-check-018-lado-tentati` (pass, CPU 2091,0 s, RSS máx. 4111,7 MB). Prévia da junção A+C (merge local descartado, 1080, rodadas curtas): 45/0. `central/displays-018/frente-a/` (`notas.txt`).

**Checkpoint**: o lado de lá pronto na VM. O hardware fica na lista do dono.

---

## Phase 4: Frente B, a aba (US1, US3, US9)

**Goal**: a página B do protótipo, com o mapa, as teclas e o movimento aprovados, sobre o serviço (fixtures primeiro, o
lado de lá depois da junção). **Independent Test**: com `displays-two`, mudar a escala de uma tela e ver a outra colar;
arrastar um cartão e medir o 1:1; Reduce motion parado. VM: `t-displays-b`.

- [ ] T023 [P] [US1] Frente B: `DisplaysPage.qml` e `shell/pause/displays/ScreenList.qml`, `ScreenOptions.qml`: a lista das telas (ligadas, área OFF, espelho), Enter troca a lista pelas opções (FR-002), as 7 linhas e o grupo ALL SCREENS (FR-005), a linha Mirror apagada numa tela que é espelhada (FR-013), com só o que a tela lista (FR-006 a FR-010: taxas da resolução, escalas inteiras, `1.40×` fora da lista como está, Orientation com os 4 valores, a última ligada apagada com o motivo), o grupo ALL SCREENS, Z e Esc com o diálogo Apply/Discard/Stay (FR-017), `displays dump` com `focus`, `dimmed`, `geometry`; a marca CONFIG e a frase das opções pra tela com regra própria (FR-040). **Evidência:** a T026.
- [ ] T024 [P] [US3] Frente B: `ArrangeMap.qml` e `ScreenCard.qml`: cartões no papel pontilhado com cabeçalho de tinta, número, nome, modelo, modo, marcas MAIN, rotação, CONFIG e a posição (FR-003); arrasto 1:1 com encaixe deslizando (FR-067), M e as setas, S troca de lado (FR-014, FR-016), o espelho tracejado sobre a fonte, Identify (o número grande que some sozinho). **Evidência:** a T027.
- [ ] T025 [P] [US9] Frente B: o movimento: camadas separadas, 280 ms ease-out, texto por fade (FR-066), Reduce motion sem movimento com a contagem mudando de número e a barra andando por segundo (FR-068); colchetes que empurram o conteúdo, marcador da altura do cartão, cartão em pé empilhando (FR-065); `KeepDialog.qml` em toda tela ligada, com a contagem lida do compositor e a tecla segurada ignorada (FR-020); o anel Loading_Circle e `Applying…` no rodapé (FR-019); a placa `N CHANGES NOT APPLIED` sem corte. **Evidência:** a T028.
- [ ] T026 [P] [US1] Frente B: `lab/018/block-aba.sh`, com fixtures: US1.2 a US1.6, US1.8 (a busca por VRR, Adaptive sync e Flip, e por "Your config wins", "This menu wins" e "Lines for my config", no código e no dump: FR-011, FR-041), US2.1 a US2.3, US2.10 (`lab/key` segurando Enter), US2.12, US4.11 (fixture com `fileRule`: CONFIG no cartão e a frase nas opções), US5.4 (`displays-twins`: cada uma com o seu valor e o aviso da porta, FR-044); SC-001 (cada valor igual ao fixture ou apagado com motivo). **Evidência:** `results.txt`, dumps, screenshots nas duas telas.
- [ ] T027 [P] [US3] Frente B: `lab/018/block-mapa.sh`: US3.1 a US3.10 sobre o rascunho (as contas da colagem em px lógicos conferidas no dump), o arrasto com `lab/click` e `lab/burst`, uma sobreposição vinda do fixture recusada no Apply (FR-014). **Evidência:** `results.txt`, rajadas. **TESTES-DO-DONO:** o ponteiro passando de uma tela pra outra, o arrasto no notebook.
- [ ] T028 [P] [US9] Frente B: `lab/018/block-visual.sh`: US9.1 a US9.6 (`geometry`, `lost` vazio, `lab/burst` com 280 ms, Reduce motion com `lab/diffshot`, a placa com `10 CHANGES NOT APPLIED`, o contraste 4,5:1 da check-004); as regras da FR-069 (nenhum som novo, `Tokens.vline`, colunas que rolam por linhas inteiras e na roda). **Evidência:** `results.txt`, screenshots nas duas telas.
- [ ] T029 [P] Frente B: rodar `lab/check-018 --only aba,mapa,visual --profile both` em `t-displays-b`, medida, e `check-007`, `check-013 --only open`; commitar em `018-b` e `lab-018-b`. **Evidência:** `results.txt`, `ui.log` sem WARN/ERROR, resumo do `lab/perf`.

**Checkpoint**: a aba pronta sobre fixtures. O olhar no notebook e no Dell fica com o dono.

---

## Phase 5: Frente C, o serviço, a principal, o aviso e SYSTEM › Display (US1, US6, US7, US8)

**Goal**: `Displays.qml` de verdade sobre o adaptador, a tela principal, o aviso de deslocamento sem laço, e SYSTEM ›
Display migrado. **Independent Test**: sem fixture, com a headless, mudar a escala pela aba (teclas reais) e conferir no
`hyprctl`; escolher a headless como principal e ver o workspace 1 lá; um `hl.on` que re-cola faz a aba avisar.
VM: `t-displays-c`.

- [ ] T030 [P] [US1] Frente C: `Displays.qml` de verdade: `screens` do adaptador com modos, escalas válidas, substituto da FR-048 e `fileRule`; o rascunho e a colagem (FR-015); só estender e espelhar, sem cadeia, a fonte apagada devolve o espelho a tela normal colada (FR-012, FR-013); os comandos de teste `yorha ipc displays …` de verdade; `apply` como `try` do arranjo inteiro (FR-018) com a releitura em 1 s (FR-026); `keep`, `revert`, `discard`, `forgetSet`; tela que entra ou sai e mudança de fora com a aba à vista (FR-051, FR-052, releitura a cada 1 s só com a aba à vista); barra, papel de parede e notificações seguem (US1.7). **Evidência:** a T033.
- [ ] T031 [P] [US6] Frente C: a tela principal (FR-053 a FR-056): a linha Main screen, só uma, nunca espelho nem apagada; `main` no `try`; o lado de lá move o workspace 1 pelo dispatcher achado na S8x e grava a regra de workspace e `cursor.default_monitor` por `hl.config`; a base das duas pelo embrulho e pelo ajudante; editou: vale o arquivo e o menu esquece a principal. **Evidência:** a T034.
- [ ] T032 [P] [US7] Frente C: `drift` (FR-030): comparar pedido e valendo com as tolerâncias (0,1 Hz, 1/240, 0 px), mensagem com tela e de–pra, sem dizer quem; nunca reaplicar por mudança de fora (FR-031). `SysDisplay.qml` perde `monitorText`, `isMonitorKey` e o timer (FR-058); `Compositor.focusedMonitorInfo` e `monitorInfo` saem se a busca não achar uso. **Evidência:** a T035.
- [ ] T033 [P] [US1] Frente C: `lab/018/block-telas.sh` (sem fixture; o `block-aba.sh` é da frente B): US1.1, US1.2, US1.5, US1.6, US1.7, US1.9 com a headless e teclas reais, contra `monitors all -j`, `workspaces -j` e `getoption`; US5.10 (a aba aberta com mudanças não aplicadas quando uma tela entra: mapa redesenhado, foco numa tela que existe, a mensagem; FR-051); SC-001 sem fixture. **Evidência:** `results.txt`, screenshots nas duas telas. **TESTES-DO-DONO:** painel de 240 Hz e Dell de 100 Hz trocando de modo, NVIDIA com escala fracionária e rotação, pra que lado o 90° gira, `vrr` e `bitdepth` carregados.
- [ ] T034 [P] [US6] Frente C: `lab/018/block-principal.sh`: US6.1 a US6.5 (`workspaces -j`, `clients -j`, `cursorpos` depois de um login novo com `hl.dsp.exit()`, os dois conjuntos, o arquivo que define o workspace 1 editado). **Evidência:** `results.txt`. **TESTES-DO-DONO:** o ponteiro ao logar nas telas do dono.
- [ ] T035 [P] [US7] Frente C: `lab/018/block-avisar.sh`: US7.1 a US7.3 com um `hl.on("monitor.layout_changed", …)` de teste que re-cola as telas, como o `monitors.lua` do dono; SC-007 (30 s: nenhum pedido além do Apply, contando `layout_changed` e as chamadas do produto). **Evidência:** `results.txt`, dump, screenshot. **TESTES-DO-DONO:** o próprio `monitors.lua`.
- [ ] T036 [P] [US8] Frente C: `lab/018/block-display.sh`: US8.1 a US8.4 (Display com 3 linhas, Arrange displays… abre DISPLAYS, `none` esconde os dois, `check-003` igual), `settings reset` com um arranjo salvo (o `sha256sum` de `displays.lua` não muda e as telas ficam, FR-037), e a tabela "o que o catálogo e a check-019 perdem" (FR-060): em `lab/019/block-reads.sh` saem T032 (os 3 itens de `live`), US3.5, US3.6, R5 e US3.7 e o fixture `monitors` antigo; em `block-catalog.sh`, 3 `cat_cmp` e `rows` de 15 pra 12; `block-adapter.sh` ganha `display.arrange` em `want`. **Evidência:** `check-019 --only reads,catalog,adapter` passa com os blocos mudados; `results.txt` do `display`.
- [ ] T037 [P] Frente C: rodar `lab/check-018 --only telas,principal,avisar,display --profile both` em `t-displays-c` e `check-019 --only reads,catalog,adapter`, medidas; commitar em `018-c` e `lab-018-c`. **Evidência:** `results.txt`, `ui.log`, resumo do `lab/perf`.

**Checkpoint**: serviço, principal, aviso e SYSTEM › Display prontos na VM.

---

## Phase 6: Junção (Frente J, sequencial)

**Purpose**: juntar as frentes, fazer as edições na 019 que a spec deferiu pra aqui, a rodada inteira nas duas versões, o
antes e depois e a lista do dono. Merge na `018-monitores` e na `lab-018`; **não** na `main`, que é do dono.

- [ ] T038 Frente J: mesclar `018-a`, `018-b`, `018-c` em `018-monitores` e `lab-018-a` a `lab-018-c` em `lab-018`. Um conflito em arquivo que outra frente não devia tocar é registrado como contrato furado. **Evidência:** `git log --merges`; `lab/018/sondagens --only guest` com o include do produto, 0 FAIL, 056 e 057.
- [ ] T039 Frente J: as edições na 019, nesta branch: em `specs/019-sistema-real/spec.md`, a FR-044 ganha a exceção da FR-061 desta spec (as garantias sem shell moram no compositor; cada backend tem o seu lado de lá); a FR-023, a D5 e os cenários US3.5 a US3.7 ganham a nota "saem com a 018: Display fica com Brightness, Night light e Arrange displays…; o que provavam está na `check-018`"; o limite "reload com o arquivo editado e o shell desligado" ganha "não vale pros monitores (018 FR-036)"; a tabela das 31 opções conta as três como reais pela DISPLAYS (FR-012, SC-008). Em `specs/019-sistema-real/contracts/compositor-adapter.md`, `monitorSet` descrito e `monitorInfo` retirado (Q4). Em `specs/007-menu-de-pausa/spec.md`, a lista de abas ganha `displays`. **Evidência:** `git diff` só nesses pontos.
- [ ] T040 Frente J: `system/hypr/yorha-shell.lua`: conferir o comentário do topo (a T004 o mudou) e o `dofile` com `pcall`; `yorha update` leva o arquivo novo (está em `system/hypr/`, dentro do `current/`); `check-014 --only update` numa `t-juncao-18-2` (`lab/015/prep`). **Evidência:** `results.txt` da 014 e o include lido na VM atualizada (`hyprctl repl 'return YORHA_DISPLAYS.version'`).
- [ ] T041 Frente J: rodar a rodada inteira do `quickstart.md` em `t-juncao-18-1` (0.56.2) e, uma por vez, numa camada de `hypr-057`: `check-003`, `004`, `007`, `008`, `013`, `014`, `015`, `019` e `018`, em 1080 e 1,25, cada uma medida (SC-008, FR-063); `system/deps` igual à base (FR-070, o bloco `catalog` da 019 já confere). **Evidência:** `results.txt`/`summary.txt` sem FAIL, `ui.log` sem WARN/ERROR fora dos marcados, resumo do `lab/perf`.
- [ ] T042 Frente J: `central/displays-018/antes-depois/`: cada estado da aba (lista, opções, mapa, diálogo, OFF, espelho, CONFIG, aviso, Reduce motion) e SYSTEM › Display, antes (`2a888c8`) e depois, nas duas telas, nas duas versões (SC-010); `TESTES-DO-DONO.md` com todos os itens marcados **TESTES-DO-DONO** acima, como dele e não feitos (SC-009, P1 da spec). Quem abre no Chrome do dono é quem coordena. **Evidência:** a pasta e a lista, citadas no relatório.
- [ ] T043 Frente J: documentar a `check-018`, o `lab/018/sondagens` e as lições (o `eval` que só imprime `ok`, o `repl` que zera o `configerrors`, a saída apagada que `output remove` ignora) em `lab/README.md`; anotar em `specs/018-monitores/sondagens.md` qualquer sondagem rerodada com o produto; atualizar a Central e o Mapa do projeto. **Evidência:** `git diff`.

**Checkpoint**: a 018 pronta na branch. A 0.1.0 espera a etapa 3 da 019 e a lista do dono marcada.

---

## Dependencies

```text
T001 → T002 → T003 (feitas) → OK do dono → T004 … T015 (congelamento)
                                              ├─→ A: T016 … T022 ┐
                                              ├─→ B: T023 … T029 ├─→ J: T038 … T043
                                              └─→ C: T030 … T037 ┘
```

- Nenhuma frente depende de outra. Toda frente depende da T015.
- B trabalha sobre fixtures: só na junção a aba fala com o lado de lá de verdade (T038 e T041 provam).
- C precisa da API Lua da T004 pra `main` e `drift`; a frente A a implementa de verdade, e o esqueleto da T004 já responde.
- As tarefas marcadas **TESTES-DO-DONO** escrevem na lista; só o dono marca.

## Parallel Example

```text
Depois da T015, três agentes, cada um com worktree e VM próprios (3 das 4 VMs):
  A: 018-a, lab-018-a, t-displays-a (depois t-displays-a57)
  B: 018-b, lab-018-b, t-displays-b
  C: 018-c, lab-018-c, t-displays-c
```

A `t-displays-a57` da T022 sobe só depois de `t-displays-a` desligar.

## Implementation Strategy

1. **Sondagens primeiro** (feitas): o desenho vem delas, e nenhuma devolveu um requisito pro dono.
2. **Contrato:** T004 a T015, num agente só, com o lado de lá e o adaptador já reais (eles são o risco).
3. **Paralelo:** A (o que vale sem shell), B (o que a pessoa vê), C (o serviço e a migração do SYSTEM).
4. **Junção:** T038 a T043, com as edições na 019 e a rodada inteira nas duas versões.
5. **Depois:** o dono vê o antes e depois, instala o candidato ao lado do Serpantinum e marca a lista (P1).
