---
description: "Tarefas da 015: primeira release pública"
---

# Tasks: Primeira release pública

**Input**: `specs/015-primeira-release/` (spec.md, plan.md, research.md, data-model.md, contracts/,
quickstart.md)

**Status**: geradas em 02.11, depois da aprovação do plano pelo dono ("aprovadoooo").

**Tests**: sem testes automatizados de código. A prova de cada tarefa é a evidência da VM (princípio
IV): a saída dos comandos, o `dump` do IPC, screenshots e o log de QML sem erro, sempre dentro do
`lab/perf begin/end`. Os cenários numerados são os do `quickstart.md`.

**Quem executa** (research R11): cada fase ou frente vai pra um agente. A sessão principal só
planeja, escreve os briefings e confere a evidência. O modelo e o esforço estão no título de cada
fase.

**Caminhos**:
- `install.sh`, `bin/…`, `lib/…`, `system/…`, `shell/…`, `docs/…`, `README.md`, `.specify/…` = repo
  público. A base é a branch `015-primeira-release` (`YoRHa-OS-wt/spec015`), e cada frente tem uma
  branch própria saindo dela (`015-a`, `015-b`, `015-c`, `015-d`, em `YoRHa-OS-wt/015-<x>`).
- `lab/…` = repo privado. A base é a branch `lab-015` (`YoRHa-OS-private-wt/lab-015/lab/`), e cada
  frente tem uma branch própria saindo dela (`lab-015-<x>`).
- Tudo termina mesclado nas duas `main` e apagado.

**VMs**: no máximo 4 ao mesmo tempo, cada uma com `NIER_LAB_CPUS=4 NIER_LAB_MEM=4G` e
`--audio-capture`.
- **Setup e fundação:** `t015`, uma camada da `hypr-iso` com um `hyprland.lua` comum.
- **Frentes:** `t015-a`, `t015-b`, `t015-c` e `t015-d`.

**Canal por frente**: cada uma tem a pasta de releases e as portas próprias. O canal e o `release`
aceitam `--dir`, e assim os números `0.0.N` de uma frente não colidem com os de outra:

| Quem | Portas |
|---|---|
| Fundação | 8714 e 8715 |
| A | 8721 e 8722 |
| B | 8731 |
| C | 8741 |

## Formato: `[ID] [P?] [Story] Descrição`

- **[P]**: pode ir pra um agente paralelo, com worktree e VM próprios. Dentro de uma frente, a ordem é
  a dos IDs.
- **[Story]**: história da spec (US1–US6).

## Phase 1: Setup (agente S · Opus 5.5 · médio)

- [X] T001 Criar a `lab-015` a partir da `main` privada e o worktree `YoRHa-OS-private-wt/lab-015`
- [X] T002 `lab/015/canal`, em python só com a biblioteca padrão (contracts/canal-publico.md):
  - `start [--port N] [--dir D]`, `stop [--port N]`, `status`, `log [--port N]` e `corrupt <v>|off`;
  - os caminhos do GitHub: `releases/latest/download/<arquivo>`, `releases/download/v<v>/<arquivo>`
    e `releases.atom`, gerado do `index.json`;
  - um log JSON por porta
- [X] T003 `lab/015/release`: `build`, `list` e `check` (contracts/release.md e contracts/nome.md),
  com `--dir`:
  - o pacote pelo `git archive --add-virtual-file` (prefixo `<YORHA_NAME>-<v>/`, lido do `name.sh` da
    ref);
  - o `.sha256`, o `latest` e o `NOTES.md` (o rascunho pelos commits, ou `--notes`);
  - o `install.sh` gravado. O bloco entre `# @@channel-core-begin` e `# @@channel-core-end` recebe o
    `lib/yorha/channel.sh` da ref, e a linha `YORHA_DEFAULT_ORIGINS=` recebe o `YORHA_ORIGINS` do
    `name.sh` da ref. Sem os marcadores (antes da T009), o `install.sh` vai como está;
  - as quatro recusas e as regras de arquivo proibido e de nome provisório;
  - `--allow-old-name`, que só vale junto com `--lab-only` e serve pra montar antes da troca do nome
    (T006)
- [X] T004 A camada `t015` (`lab/new t015 --from hypr-iso`) e o `lab/015/prep`, levado do
  `lab/014/prep`, com o `hyprland-limpo.lua` (sem o `nier-ui-run` nem o `~/nier/ui`)
- [X] T005 O `lab/check-015`, que roda os blocos de `lab/015/check.d/` em ordem, no padrão do
  `check-013`, e a seção da 015 no `lab/README.md`. Validar, medido:
  - `release build 0.0.1 --ref 015-primeira-release --lab-only --allow-old-name`;
  - `canal start`;
  - de dentro da `t015`, `curl -fsSL 10.0.2.2:8714/releases/latest/download/latest` responde `0.0.1`,
    e o `releases.atom` lista a versão

Feito em 02.11 (lab-015 36d0b62…adb01f1; perf `2026-11-02T175317-vm-t015-…`, pass, 61 s): da `t015`,
o `latest`, o feed, o pacote e o checksum respondem pelo canal, e o `check-015` deu 4 PASS. O canal
redireciona o `latest/download` com 302, como o GitHub; `stop` sem `--port` para só a 8714.

## Phase 2: Foundational (sequencial; bloqueia as frentes)

### F1, a troca do nome (agente N · Haiku · baixo)

- [X] T006 No repo público (branch `015-primeira-release`), aplicar a tabela do contracts/nome.md:
  - `git mv` das pastas e dos arquivos com `yorha-os` no nome;
  - a troca no conteúdo, fora da lista de histórico;
  - `YORHA_OS_<X>` vira `YORHA_<X>`, e o `YORHA_OS_CHANNEL` fica pra T009.

  Conferir com `git grep -n -i -E 'yorha[-_]?os'`: só sobram arquivos da lista de histórico. Commit
  único

  Feito em 02.11 (f64d048, Haiku): 270 caminhos e 66 arquivos. Um falso positivo foi corrigido na
  conferência (`yorha-osd`, o OSD, tinha virado `yorha-shelld`; b10960f). Ficaram pra outras tarefas:
  - a fonte do boot (T008);
  - o `YORHA_OS_CHANNEL` (T009);
  - pra frente D: as URLs `TauilDiego/YoRHa-OS` (PLAN, `metadata.desktop`) e as linhas do PLAN que
    agora dizem "o YoRHa-Shell é provisório".

  O id de voz `yorhaos` é uma chave das opções salvas e fica.
- [X] T007 No repo privado (branch `lab-015`), a mesma tabela nos roteiros ativos:
  - `check-003` a `check-014`, `guest/`, `011/`, `014/`, `lib.sh`, `README.md` e `provision`;
  - nunca em `u2/`, `009/` ou `mockups/`.

  Mesma conferência. Commit único

### F2, a fonte, a regressão e o núcleo (agente F · Opus 5.5 · médio)

- [X] T008 Regerar a fonte do boot como "YoRHa-Shell Boot" (`YoRHaShellBoot.ttf`) pelo
  `system/boot/plymouth/yorha-shell/gen/assets.py`, **dentro da `t015`**:
  - trocar as referências;
  - atualizar a linha do `CREDITS.md`;
  - conferir que o tema do Plymouth acha a fonte (`plymouth --show-splash` não é preciso: basta a
    conferência de arquivos do `check-011`, sem o boot)
- [X] T009 O núcleo do canal (contracts/cli.md):
  - `lib/yorha/name.sh` com `YORHA_ORIGINS`;
  - `lib/yorha/channel.sh` com `yorha_origins`, `yorha_channel`, `yorha_latest` e
    `yorha_fetch_release`, sempre `curl -fsSL`;
  - o `install.sh` com os marcadores da T003 e o `YORHA_DEFAULT_ORIGINS=`;
  - o `.gitattributes` com o `export-ignore` de `specs/`, `.specify/`, `.claude/` e `.github/`;
  - no `bin/yorha`, separar o update em `update_check`, `update_fetch` (pelo `channel.sh`) e
    `update_finish`, sem mudar o comportamento da 014. É pra que a frente A e a frente C mexam em
    funções diferentes
- [X] T010 `shell/services/Product.qml`:
  - o nome, o nome bonito, a pasta de estado e a de runtime, lendo `YORHA_NAME`, com `yorha-shell`
    quando o shell roda direto do repositório;
  - trocar os `yorha-shell` escritos à mão no QML (`Updater`, `Sounds` e os outros que a busca
    mostrar);
  - o supervisor (`yorha shell start`) exporta `YORHA_NAME` e `YORHA_ROOT`
- [X] T011 Validar a fundação na `t015`, medido:
  - `release build 0.0.2 --ref 015-primeira-release --lab-only`, já sem `--allow-old-name`: o
    `check` passa (cenário 9, parte do pacote);
  - instalar com `YORHA_ORIGIN=http://10.0.2.2:8714`;
  - o shell sobe pela linha do `hyprland.lua`;
  - `yorha status` responde;
  - o `shell.log` sem erro de QML;
  - `check-003`, `004`, `007`, `008` e `013` passam com o nome novo

Feito em 02.11:
- **T007:** lab-015 e9924af, pelo Haiku; o resto do nome no lab foi pro 653057e.
- **T008–T011:** público f293924…b06b08a, e depois o `manifest` (a0c54c9 nos contratos, 810f222 no
  código, lab ad3d4ba).
- **Medições:** `…175854…` (a fonte), `…180354…` (instalar, atualizar e voltar pelo canal) e
  `…192825…` (o manifest), todas pass.
- **Regressão:** 003, 004, 008 e 013 passaram. O 007 tem 1 FAIL do ambiente: o R9 espera nada apagado
  no POWER, mas a `t015` não hiberna (só zram). A junção adapta o R9 às respostas do logind.

**Checkpoint:** o contrato (`channel.sh`, as funções do update, o `Product.qml`) fica estável. As
frentes saem daqui.

## Phase 3: US1, instalar pelo endereço público (P1) 🎯 MVP · frente A (Opus 5.5 · médio, `t015-a`, portas 8721/8722)

**Goal**: o comando do README instala a estável mais nova, sem nenhuma variável.

**Independent Test**: cenários 1 e 2.

- [X] T012 [P] [US1] O `install.sh`:
  - as origens pelo bloco gravado (`YORHA_ORIGIN`, ou `YORHA_DEFAULT_ORIGINS`);
  - o canal pelo `YORHA_CHANNEL`;
  - escreve `origins` e `channel` em `$YORHA_HOME`;
  - as saídas 0–4 da 014, com a 1 cobrindo "nenhuma origem respondeu"
- [X] T013 [US1] `yorha status` mostra o canal e as origens. O `lab/015/check.d/a-install` cobre os
  cenários 1 e 2, com o `canal corrupt`

## Phase 4: US2, uma versão nova publicada chega pelo update (P1) · frente A

**Goal**: a máquina descobre a versão nova pelo canal dela. O canal de teste recebe as pré-releases,
e o update nunca volta versão.

**Independent Test**: cenários 3, 4, 5 e 6.

- [X] T014 [US2] O `update_check` pelo `yorha_latest`:
  - o `stable` lê o `latest`, e o `testing` lê o `releases.atom`;
  - a regex `^[0-9]+\.[0-9]+\.[0-9]+$`;
  - o JSON com `channel` e `origin`;
  - nunca oferece versão menor
- [X] T015 [US2] `yorha channel` e `yorha channel stable|testing` (contracts/cli.md)
- [X] T016 [US2] O espelho (FR-018): o `yorha_fetch_release` tenta as origens em ordem, e os arquivos
  de uma versão vêm da mesma origem
- [X] T017 [US2] O `lab/015/check.d/a-update` cobre os cenários 3, 4, 5 e 6. No cenário 4, como as
  quatro frentes ocupam as 4 VMs, a mesma VM confere nos dois canais: no `stable`, `up-to-date`; no
  `testing`, a versão de teste, que ela instala e desfaz pelo rollback. O teste com duas VMs de
  verdade é o da T044

## Phase 5: US3, montar e publicar com um comando (P1) · frente A

**Goal**: montar, recusar o que não pode, publicar o mesmo arquivo testado.

**Independent Test**: cenário 8; o `publish --dry-run`.

- [X] T018 [US3] O `lab/015/check.d/a-release`, que roda no host e cobre o cenário 8. As quatro
  recusas, com uma branch de teste descartável (`t015-recusa`) pro arquivo proibido
- [X] T019 [US3] `lab/015/release publish` e `promote` (contracts/release.md):
  - o rascunho primeiro, a conferência por download e só então público;
  - `--dry-run`;
  - as recusas.

  Validar só com `--dry-run`: nada vai pro GitHub nesta tarefa

Feito em 02.11 pela frente A (015-a; lab-015-a), na `t015-a`, portas 8721/8722:
- **Código:** `YORHA_ORIGIN` aceita várias origens separadas por espaço (a principal primeiro), o que
  dá o cenário 6 sem mudar o `name.sh`. A regra do espelho: o `yorha_fetch_release` ganhou um quarto
  argumento, a origem que respondeu o `latest`. O download começa por ela e segue as outras na ordem
  do `origins`, e todos os arquivos de uma versão vêm de uma origem só. Um checksum errado sai 4, sem
  tentar a próxima. O `update_fetch` lê o `origin` de quem chama, e o `cmd_update` ficou como a
  fundação deixou. O `yorha status` mostra `channel:` e `origins:` (com a variável, quando é ela que
  vale), e o `yorha channel [stable|testing]` sai 2 com valor errado. O `shellcheck` do `install.sh`
  e do `channel.sh` está limpo dentro da VM.
- **Lab:** o `check-015 --only a-install,a-release,a-update` deu 44 PASS e 0 FAIL (perf
  `2026-11-02T194031-vm-t015-a-…`, pass, 107 s). O `release publish`/`promote` só foi validado com
  `--dry-run`: nada foi pro GitHub. Na publicação, a estável sai do rascunho com `--latest`. O
  `check-014` usa o canal da 015 e as versões `0.0.N` do `release`.

## Phase 6: US4, o nome público e a troca de nome pelo update (P1) · frente C (Opus 5.5 · médio, `t015-c`, porta 8741)

**Goal**: a troca do nome já está feita (T006–T008). Aqui a 0.1.0 aprende a trocar de nome num
update futuro (FR-017).

**Independent Test**: cenário 10 (SC-009), e o cenário 9 nas pastas instaladas e nos textos da UI.

- [x] T020 [P] [US4] `bin/yorha`:
  - o `update` entrega o fim pra versão nova (`<nova>/bin/<cmd> _finish-update --from <v>
    --from-home <pasta>`);
  - o `_finish-update` faz o que o `update_finish` faz quando os nomes são iguais (research R6)
- [x] T021 [US4] `lib/yorha/rename.sh`, a troca nos dois sentidos (data-model.md, "Depois de uma troca
  de nome"):
  - move `share`, `state` e `config`;
  - deixa links no `state` e no `config`;
  - a pasta de compatibilidade com o `<antigo>.lua` de uma linha;
  - o `renamed-to` e o `renamed-from`;
  - o atalho do comando
- [x] T022 [US4] O resto do `bin/yorha` e o aviso:
  - o supervisor segue o `renamed-to`;
  - o `rollback` desfaz a troca;
  - o `uninstall` limpa o atalho, os links e a pasta antiga;
  - o `status` mostra a linha nova;
  - um singleton pequeno, `shell/services/NameChange.qml`, que manda uma vez a transmissão com a
    linha nova quando existe `renamed-from` sem aviso dado
- [x] T023 [US4] A versão de mentira:
  - o worktree descartável `YoRHa-OS-wt/t015-fake` (branch `t015-fake`, saindo da `015-c`), com o
    `name.sh` em `fake-shell`, `fakecmd` e `Fake-Shell`;
  - `release build 0.0.N --lab-only --ref t015-fake`;
  - o `lab/015/check.d/c-rename` cobre o cenário 10, de ida e volta, com screenshots nas duas pontas

Feito em 02.11 (frente C; 015-c a3a1b06, ab79fb1; lab-015-c ac6b495; perf
`2026-11-02T194921-vm-t015-c-…-3a-roda`, pass, 153 s): o `c-rename` passa com 46 PASS e 0 FAIL. A
versão de mentira é montada pelo próprio bloco, num `YoRHa-OS-wt/t015-fake` que ele apaga no fim, e
ele roda de novo sem preparo (`C_REF=<branch>`, padrão `015-primeira-release`). Uma decisão fora do R6:
o rollback faz a mesma troca no sentido contrário, em vez de só desfazer. A pasta do nome novo vira a
de compatibilidade, e assim as teclas e uma linha do nome novo continuam valendo até o próximo login.

## Phase 7: US5, o aviso que fica (P2) · frente B (Opus 5.5 · médio, `t015-b`, porta 8731)

**Goal**: o sinal de versão nova fica na tela até o update, em cinco formas, e a conferência
automática pode ser desligada.

**Independent Test**: cenários 7 e 11.

- [X] T024 [P] [US5] O catálogo e os textos:
  - `sign` e `auto-check` na categoria `updates` de `shell/fixtures/settings-default.json`;
  - os textos de ajuda do contracts/sinal.md;
  - em `shell/strings/Strings.qml`, o `UPDATE` e os rótulos das formas
- [X] T025 [US5] `shell/services/Updater.qml`:
  - `sign` e `autoCheck` lidos das opções;
  - os timers só com `installed && autoCheck`;
  - o `check()` ao abrir SYSTEM › Updates com a conferência desligada;
  - a forma `login`, pela trava `update-reminded-<latest>` (como o `Sounds.sessionStart`);
  - os campos novos do `dump`
- [X] T026 [US5] `shell/hud/UpdateTag.qml`, no molde do `LogCounter`:
  - o tom e a placa da barra;
  - o clique emite o `Updater.showUpdates`.

  Ligar no `shell/hud/Hud.qml`, antes do LOG
- [X] T027 [US5] O menu:
  - `shell/ds/composites/TabBar.qml` aceita uma `tag` por aba;
  - a aba SYSTEM e a linha da categoria Updates recebem a `Tag` "NEW" com a forma `menu` ou `both`.

  Toda lista continua cabendo e rolando por linhas inteiras
- [X] T028 [US5] O `lab/015/check.d/b-sign` cobre os cenários 7 e 11:
  - screenshots das cinco formas, trocadas com o shell aberto;
  - o clique no `UPDATE`;
  - depois do update, nada;
  - os screenshots de antes e depois guardados pra página de revisão

Feito em 02.11 (frente B, 015-b 183df24…1d8dd94, lab-015-b c1a94a6; perf `…193938…` pass): `b-sign` 20
de 20, as cinco formas trocando ao vivo, zero pedidos em 3 min com a conferência desligada. O NEW da aba
SYSTEM fica acima dela (dentro, encostava no texto). A página de antes e depois:
https://claude.ai/artifact/AZ4z2gCncH8mwbWnaobiPD (o dono ainda vai olhar o lugar do NEW e o texto de ajuda
do "Check automatically").

## Phase 8: US6, o repositório público em ordem (P3) · frente D (Opus 5.5 · médio, `t015-d`)

**Goal**: o README, a constituição, o PLAN, o lint e a auditoria prontos pro push. O push mesmo fica
pra Phase 10.

**Independent Test**: cenário 13; a auditoria sem achados (ou com os achados explicados).

- [X] T029 [P] [US6] `README.md` (FR-013):
  - o comando público;
  - o estado (antes da 1.0, testado em VM, pode quebrar entre versões);
  - os requisitos;
  - instalar, `status`, `update`, `channel`, `rollback`, `boot-login` e `uninstall`;
  - o aviso de projeto de fã (sem ligação com a Square Enix; NieR e YoRHa são marcas dela);
  - "sem telemetria: o shell só pergunta qual é a versão mais nova".

  Nada de detalhe do lab
- [X] T030 [US6] A emenda 2.1.0 em `.specify/memory/constitution.md`, com o texto exato do plan.md e
  a entrada no Sync Impact Report. Também:
  - os `CLAUDE.md` (o da YoRHa-OS e o da pasta do projeto, que é privado: só o texto do nome);
  - o `PLAN.md`: S3 e S4 com o canal público; nas decisões de 02.11, o nome, a assinatura antes da
    1.0, a telemetria adiada e a VPS na 016;
  - o `docs/design-system.md`, com o `UPDATE` da barra
- [X] T031 [US6] `.github/workflows/lint.yml` ganha o `workflow_dispatch`. Rodar o `shellcheck` e o
  `qmllint` do jeito do workflow **dentro da `t015-d`** (cenário 13) e corrigir o que aparecer, no
  arquivo da frente dona ou anotado pra junção
- [X] T032 [US6] `lab/015/audit`, que só lê o histórico que vai subir (`origin/main..015`):
  - caminhos do repositório privado;
  - padrões de token e chave;
  - binários acima de 8 MB;
  - extensões do jogo.

  Rodar e trazer o relatório

Feito em 02.11 (frente D, 015-d 09135e8, 8e50ba8, d12eb8c; lab-015-d 54ce9e8): README, constituição
2.1.0, CLAUDE.md, PLAN e design system. A auditoria não achou vazamento real: 71 menções a caminhos
privados no que vai subir, todas só nomes e caminhos. O lint ficou verde na junção (T033).

## Phase 9: Junção (agente J · Opus 5.5 · médio, até 2 VMs)

- [X] T033 Mesclar as frentes na `015-primeira-release` e as `lab-015-<x>` na `lab-015`, resolvendo os
  conflitos (`Strings.qml`, `bin/yorha`). O `check-015` inteiro e a regressão (cenário 12), medidos

  Feito em 02.11 (agente J):
  - **Merges** (D, A, C, B, nos dois repositórios), sem conflito de texto. Conferido à mão: o
    `cmd_status` tem as linhas da A (canal, origens) e a linha separada da C; o `cmd_update` termina
    no `update_handover`; o `shell.qml` tem o `NameChange`.
  - **Pontas soltas:** o `name.sh` (nome decidido, SC2034); os `# shellcheck source=` do `bin/yorha`;
    o lint também nos 5 scripts sem extensão (pelo shebang, com `-x`) e com o `qt6-multimedia`, e o
    `UiSound` de volta no `SoundEffect.Ready/Error`. O R9 do `check-007` compara o apagado com o
    logind. O `publish` e o `promote` recusam um `YORHA_ORIGINS[0]` diferente do remote (hoje recusam:
    `TauilDiego/YoRHa-Shell` ≠ `TauilDiego/YoRHa-OS`, até a T039).
  - **Lint** na `t015-d`, com o `qt6-multimedia` (`…200606…`): shellcheck 0 achados em 13 arquivos;
    qmllint só com os falsos positivos do filtro.
  - **`release build 0.0.1 --ref 015-primeira-release --lab-only` + `check --strict`** (`…201118…`): ok.
  - **`check-015` inteiro** na `t015-a` (`…201153…`): 115 PASS, 0 FAIL.
  - **Regressão:** 003 25/0 e 004 63/0 (`…204735…`), 007 76/0 (`…201213…`, o R9 novo: só o
    hibernate apagado, `na` no logind), 008 110/0 (`…202356…`), 013 173/0 (`…203414…`), 014 67/0
    (`…203547…`, 3ª rodada). As duas primeiras do 014 falharam pelo ambiente, não pelo merge: a 1ª
    (`…202041…`, 58/9) usou a pasta do `check-015`, onde a release falsa do `c-rename` (`fake-shell`)
    fica como a mais nova; a 2ª (`…202915…`, 65/2) achou o `hyprland.lua` com a linha que as rodadas
    anteriores deixaram. Com a `t015-a` refeita pelo `prep` e uma pasta própria, passou.

  Depois, 03.11: a `main` trazida de novo (merge 81e9041, o `fix-som-boot`: `system/boot-login/deps`
  com o `alsa-utils` opcional, oferecido pelo `yorha boot-login install`, o `can play` no status e o
  aviso no journal). Os 2 conflitos ficaram com o texto da `main` e o `/run/yorha-shell`; o merge não
  trouxe nenhum nome antigo. Medido em camadas `t-port-*` do 0.56, canal 8771/8772:
  - `release build 0.0.1 --lab-only` + `check --strict` (`…023739…`): ok, com o `deps` no pacote.
  - `check-015` inteiro (`…023829…`): 116/0. `check-014` (`…024820…`): 67/0.
  - `check-011 undo` inteiro na `boot-iso` (`…025422…`): 95/0.
  - Som de boot pelo `yorha boot-login install` (`…030700…`, WAVs a -60 dB em `…031302…`): com o
    `alsa-utils` recusado, os temas entram, o status diz `can play  no`, o journal diz que falta o
    `aplay` e o WAV só tem a intro do login (598 ms); com o sim, o `alsa-utils` 1.2.16 entra, o journal
    diz que tocou o `boot-start-30` e o WAV tem o boot (1013 ms) e depois a intro. O critério do
    roteiro (ataque de mais de 800 ms no limiar padrão de -40 dB) deu 1 FAIL falso; a -60 dB, como no
    teste do fix, bate. A 1ª rodada (`…025709…`) falhou porque o `sudo` jogava fora as respostas
    digitadas antes do prompt.
  - `check-014 --only boot-login` (`…030944…`): 5/0. A 1ª rodada (`…030519…`, 4/1) foi numa VM sem
    os temas, e o bloco começa pelo `uninstall`; o `install` dela já ofereceu e instalou o `alsa-utils`.
  - Lint (`…031203…`): shellcheck 0 achados; qmllint só os falsos positivos do filtro. As 2 primeiras
    rodadas falharam pelo script do lab (a pasta `src` e o `git archive`, que deixa o `.github` de fora).
- [X] T034 O Central (comandos novos: `yorha channel`, `lab/015/canal`, `release` e `audit`) e o Mapa
  do projeto (015 em junção)

  Feito em 02.11: o Central (v1793664304, com o `ver`, o publish, a auditoria e a página do aviso) e o
  Mapa (v1793664313, a 015 com a junção feita). Também entrou o `lab/ver` (lab-015 55a6f81), pedido do
  dono pra ensaiar a migração: o atalho `~/.local/bin/ver`, e a sessão do dono (T035) usa ele.
- [ ] T035 A sessão do dono numa janela da VM:
  - instalar;
  - ver o `UPDATE` de uma versão nova e atualizar por ele;
  - trocar a forma do sinal.

  Também: as fotos de antes e depois no Chrome dele e o `specs/015-primeira-release/relatorio.md`

  Em andamento 02.11 ~21:24: o dono abriu o `ver --hidpi` (a 0.0.1 do lab, de 76b696d, instalada do zero
  em 56 s, perf `2026-11-02T212353-vm-ver-…`). Este commit é a versão nova pro teste do aviso
  (`ver --hidpi --no-update`).
  Correções da auditoria de UX (U13, 03.11, branch `015-correcoes`, ainda NÃO mesclada aqui: decisão
  do dono, a `check-013` não ficou toda verde; lab `lab-015-correcoes`; evidência em `YoRHa-OS-private/central/correcoes-015/`):
  - os selos aprovados: `015-selo-posicao` (NEW 2 px de jogo pra dentro da borda direita da aba,
    TagAbove) e `015-selo-centro` (texto centrado pela tinta, contorno pelo `Tokens.vline`);
  - D-02: Reduce motion, Vignette e Background motion viraram chaves vivas (`shell.reduceMotion`,
    `shell.vignette`, `shell.wallpaperMotion`); o Reduce motion liga o `Tokens.instant` (013 FR-016);
  - D-04/D-05: SUPER+Escape e SUPER+I são atalhos globais (`yorha:pause`, `yorha:settings`); o menu é
    feito escondido 1,5 s depois do start e só aparece; abrir põe o Hyprland no submapa `yorha-menu`
    até o menu ter o teclado (as teclas vão pro shell como `yorha:key-<k>` e o resto é engolido; acaba
    sozinho em 1,5 s), e o shell entrega essas teclas ao menu. Primeiro quadro ~120 ms depois da tecla
    na VM (antes ~250); `kitty`+Enter digitado junto com o atalho abre o kitty, nada chega na janela;
    **Emenda U124 (04.12, `fix-atalho-menu`):** a captura é um bind próprio na tecla do menu, ao lado do
    `global` puro, e decide pela camada `yorha-popup` no aperto (sem camada, a tecla abre). Antes era uma
    função só, que mandava o `global` e decidia depois; o Hyprland (0.56.2 e 0.57.0) chama essa função de
    novo na soltura da tecla (pra o `global` ter o release), quando o menu já fechou, e o atalho que fecha
    começava outra captura: o que se digitava em até 1,5 s sumia (`check-003` SC-004, `check-007` SC-005);
  - D-06: o número do OSD numa coluna própria (a faixa foi de 600 pra 672, o medidor fica em 300);
  - D-07: rodapé do painel vazio com o diálogo do POWER aberto (010 item B);
  - D-08: sem janela em foco a barra não mostra título;
  - D-09/D-10: o texto do Check automatically da decisão (5) e o card sem crases;
  - D-11: o rótulo da lista ocupa todo o espaço (só recorta e rola quando passa de verdade);
  - D-12: as faixas da lista viram barra de rolagem quando a coluna rola, e um NEW fora da vista
    aparece debaixo da coluna (▼ NEW);
  - D-13: toda linha fina desenhada pelo `Tokens.vline` (trilhos 3/3, régua do Options 3, borda da
    faixa e mapa 2, em 1,25);
  - D-14: APPS diz "Running: 1 window" de um app aberto fora do menu.
  Testes (perf em `YoRHa-OS-relatorios/runs/`, lista em `correcoes-015/results.txt`):
  - na ref final (b61bcc9): `check-003` 25/0 (`…175931…`), `check-007` 76/0 (`…144306…`), `check-013`
    169/4 (`…142934…`) e `--only motion,open` 28/1 (`…145550…`);
  - antes das duas últimas correções (o `var` do PopupWindow e o relógio da abertura), sem repetir:
    `check-004` 63/0 (`…133922…`), `check-008` 110/0 (`…140244…`), `check-015` 116/0 com o `b-sign` 20/0
    (`…133636…`), `check-014` 68/0 (`…134502…`); a `check-013` ali deu 172/1 (`…141305…`);
  - os FAIL da `check-013` são de tempo: FR-009 (grade e triângulos), FR-004 e FR-008, e mudam de uma
    rodada pra outra. No A/B do `--only open` (`…150118…`, 3 rodadas de cada), a a301e8a e a final falham
    o FR-009 de forma intermitente; a amostra é pequena e não prova que as duas são iguais.
  U24 (05–06.11, ainda NÃO mesclada; evidência em `YoRHa-OS-private/central/correcoes-015/u24/`): os FAIL de tempo da
  `check-013` eram da medida, não do produto, e o roteiro mudou (`lab-015-correcoes`, nenhum limite mudou): FR-009
  triângulos pela janela ajustada à lei do shader, 16 aberturas; FR-008 sem o quadro dos triângulos na janela (o caso
  dos 1555 ms); FR-004, FR-009 e FR-010 por mediana de várias rodadas. Produto: as opções antigas de Appearance
  (`settings.appearance.*`) migram uma vez pras chaves vivas. O segundo tique do relógio da abertura (3d83fa2) foi
  desfeito (5750057): não encurtou a grade. O motivo sobre os triângulos no commit 5750057 não se confirmou na
  rodada de controle com a ordem trocada. A inundação `QSocketNotifier` ao abrir apps (U25) também derruba a `check-013`.
- [ ] T036 Com o OK do dono: o merge da 015 e da `lab-015` nas duas `main`, e as branches e os
  worktrees apagados

## Phase 10: A release de verdade (sessão principal, cada passo com o OK do dono)

- [ ] T037 `release build 0.1.0` da `main`, com as notas escritas à mão. Os cenários 1, 3 e 11 com
  esse mesmo arquivo servido pelo canal. A página da release pro dono (notas, checksum, evidência):
  SC-008
- [ ] T038 A auditoria (T032) na `main` e o push da `main` (OK)
- [ ] T039 `gh repo rename YoRHa-Shell` e o `git remote set-url` local (OK)
- [ ] T040 Apagar as 13 branches velhas do GitHub (OK)
- [ ] T041 O lint verde no GitHub: o push dispara, ou o `workflow_dispatch`. Se não rodar, investigar
  o motivo (as Actions do repositório ou da conta)
- [ ] T042 `release publish 0.1.0` (OK): o checksum baixado de volta bate (SC-003)
- [ ] T043 Numa VM limpa, o comando do README sem variável nenhuma (SC-001 com o GitHub de verdade).
  Agente · Opus 5.5 · médio
- [ ] T044 `build 0.1.1 --pre`, o teste no lab, `publish 0.1.1` (OK). A VM no canal de teste recebe a
  versão e volta pelo rollback, e a estável não é avisada (SC-002). O `promote 0.1.1` fica pra quando
  o dono quiser
- [ ] T045 O PLAN, o Mapa, o Central e a memória do projeto com a 015 concluída

## Dependencies & Execution Order

- **Setup (T001–T005)** → **Fundação (T006–T011)**, nessa ordem.
- A T006 e a T007 podem ir juntas, um agente em cada repo.
- **As frentes A, B, C e D** saem juntas depois da T011, cada uma na sua branch e na sua VM. Dentro de
  cada frente, a ordem é a dos IDs.
- **A frente C não espera a A:** ela precisa de uma versão instalada e de um update, e os dois já
  existem depois da fundação (T009), pelo canal próprio dela (8741).
- **Junção (T033–T036)** depois das quatro frentes.
- **Release (T037–T045)** depois do merge na `main`. A ordem é a da lista, e cada passo espera o OK do
  dono.

## Parallel Example

```text
Depois da T011, quatro agentes ao mesmo tempo (Opus 5.5 · médio):
  A: T012 → T019   worktree 015-a + lab-015-a, VM t015-a, portas 8721/8722
  B: T024 → T028   worktree 015-b + lab-015-b, VM t015-b, porta 8731
  C: T020 → T023   worktree 015-c + lab-015-c, VM t015-c, porta 8741
  D: T029 → T032   worktree 015-d + lab-015-d, VM t015-d
```

## Implementation Strategy

- **MVP:** Setup + Fundação + US1 (T001–T013). Isso já é "instalar YoRHa-Shell pelo canal, com o nome
  novo".
- **Depois, em paralelo:** US2 e US3 (o resto da A), US4 (a C), US5 (a B) e US6 (a D).
- **A publicação** só depois da junção e do merge, um passo de cada vez.
