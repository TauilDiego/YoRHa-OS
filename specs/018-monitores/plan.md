# Implementation Plan: a aba DISPLAYS

**Branch**: `018-monitores` | **Date**: 2026-11-07 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `specs/018-monitores/spec.md` (aprovada pelo dono em 06.11)

**Status**: aprovado pelo dono em 09.11.2026 ("manda bala"), com as quatro recomendações de "Pro dono decidir" (Q1 a
Q4). As sondagens S0 a S12 já rodaram nas duas versões do Hyprland (`sondagens.md`); as decisões abaixo saem delas.

## Summary

A aba DISPLAYS muda modo, taxa, escala, rotação, posição, ligada ou não, espelho e tela principal, com Apply e 15 s de
confirmação, guardando o arranjo por conjunto de telas e respeitando a regra do dono: o valor do menu vale até a pessoa
editar a linha dela. O que precisa valer com o shell desligado (a volta dos 15 s, a restauração por conjunto, a
comparação com o arquivo) **mora dentro do Hyprland**, num segundo arquivo Lua que o `yorha-shell.lua` inclui. O shell só
pede e mostra.

As decisões de desenho, cada uma com a sondagem que a sustenta:

- **O lado de lá é um include Lua** (`system/hypr/yorha-displays.lua`), carregado pelo `yorha-shell.lua`. Ele embrulha
  `hl.monitor` e `hl.workspace_rule` só pra anotar o que o arquivo pede (S1: anota as chamadas da leitura, separa as de
  `hl.on`, e as regras continuam valendo), guarda o relógio da tentativa num `hl.timer` (S4: volta sozinho em 3,0 s num
  prazo de 3 s, callback de 0,05 ms contra o limite de 50 ms) e restaura o conjunto no login, no reload e 1 s depois do
  último evento de tela (S11: 5 a 66 ms depois do socket no login; 1,0 a 1,1 s na troca de conjunto com o shell parado).
- **A regra do arquivo é por regra, não por texto** (FR-033): a base é a lista das chamadas anotadas, por seletor, com os
  campos. S1 prova nas duas versões. A regra tem as semânticas que o Hyprland com Lua dá, e não as da config antiga: **a
  última regra que casa vale** (S1c), duas regras com o **mesmo seletor fundem** (S1b), a reserva `""` **não** passa por
  cima de uma específica (S1e).
- **Reaplicar sem piscar** (FR-039): o lado de lá não reemite depois da leitura; ele **funde** os valores salvos na
  própria regra da pessoa enquanto a encaminha, e emite por nome só o que nenhuma regra alcançou. Num reload sem edição
  isso dá **zero mudanças de estado** nas duas versões (S3-E, F, G), enquanto reaplicar no `config.reloaded` custa duas
  (`1.25 > 1 > 1.25`, S3-A, na 0.56.2).
- **O estado é um arquivo Lua** na pasta de estado, escrito **só pelo lado de lá** (atômico, com `.bak`) e lido numa caixa
  sem ambiente (S6: `io` e `os` existem, a caixa barra um `os.execute` plantado, um arquivo ilegível não derruba a
  carga). O shell lê pelo adaptador, nunca o arquivo.
- **O conjunto inteiro vem de um ajudante** (`yorha displays sync`): `hl.get_monitors()` não lista tela apagada nem
  espelho, e na primeira leitura da sessão não lista nada (S5, S11); o Lua não enxerga erros de config (S6) e um
  `hyprctl` de dentro do compositor travaria. O ajudante é um processo que o Lua pede (`hl.exec_cmd`), lê `configerrors`,
  `monitors all -j`, `workspacerules -j` e `cursor:default_monitor`, e deixa um arquivo que o Lua lê num timer (S12: 64 a
  75 ms de ida e volta). Ele nunca usa `eval`: `eval`, `repl` e `dispatch` zeram o `configerrors` que o `FileWins` lê.
- **A tela principal**: `cursor.default_monitor` por `hl.config` com a base por `getoption` (S8); a regra de workspace
  em tempo de execução vale pra depois (ela sozinha não move), e o workspace 1 muda de tela na sessão por
  `hl.dsp.workspace.move({ workspace = 1, monitor = "<nome>" })` (S8x, as duas versões). A base das regras de
  workspace vem do embrulho e do `workspacerules -j` do ajudante.
- **O menu de hoje já sobrevive** à escala mudar, ao giro e à tela em que está sumir, com o teclado (S7): o diálogo
  "Keep this arrangement?" em toda tela ligada (FR-020) fica como a spec desenhou.
- **O lab prova com saídas `headless`**: elas disparam `monitor.added`/`removed`, aceitam qualquer modo e espelham
  (S5), mas não têm descrição (as duas iguais) nem modelo. Logo "telas iguais" e "porta diferente, mesmo modelo" se provam
  por porta e por fixture; modelo e serial de verdade ficam na lista do dono.

## Technical Context

**Language/Version**: QML / JS (Qt 6.12), Quickshell 0.3.2; Lua 5.4 do Hyprland (o lado de lá); Bash (`bin/yorha`, lab)

**Primary Dependencies**: `hyprctl` (`repl`, `monitors all -j`, `workspacerules -j`, `output create headless`), a API
Lua `hl.*` do Hyprland 0.56.2 e 0.57.0 (S0: as duas têm `monitor`, `workspace_rule`, `get_monitors`, `get_monitor`,
`on`, `timer`, `config`, `get_config`, `exec_cmd`, `dispatch`, `dsp`; a 0.57 soma `get_devices`). Nada novo em
`system/deps` (FR-070)

**Storage**: `$XDG_STATE_HOME/yorha-shell/displays.lua` (+ `.bak`); `$XDG_RUNTIME_DIR/yorha-shell/displays-sync.lua`
(o ajudante, volátil). `settings.json` não muda

**Testing**: `lab/check-018` (novo, blocos em `lab/018/block-*.sh`), as checks 003, 004, 007, 008, 013, 014, 015 e 019; em
1080 e 1,25; em `hypr-iso` (0.56.2) e `hypr-057` (0.57.0); tudo com `lab/perf`

**Target Platform**: Arch, Hyprland 0.56.2 e 0.57.0 com config em Lua. Niri e Mango: `NullBackend`, aba escondida

**Project Type**: UI de desktop (shell Quickshell) + um include Lua do compositor + subcomandos do CLI

**Performance Goals**: volta em até 18 s (SC-002; medido 3,0 s num prazo de 3 s), restauração em até 3 s (SC-005;
medido 1,1 s), tela nova na aba em até 1 s (FR-051), animações de 280 ms (FR-066)

**Constraints**: nada escrito na config da pessoa (`sha256sum`); o Lua do compositor tem 250 ms por `eval` e 50 ms por
callback (medido: 0,07 ms e 0,05 ms); nada roda na máquina do dono; log sem WARN/ERROR; com fixture nada é aplicado

**Scale/Scope**: 70 requisitos, 9 histórias, 1 aba nova, 1 include Lua, 3 subcomandos, 1 check nova; até 3 telas na VM

## Constitution Check

*GATE: passa antes da pesquisa e depois do desenho.*

| Princípio | Como o plano cumpre |
|---|---|
| I. Sistema do dono | Tudo roda em VM (`t-displays-*`). A fonte do Hyprland foi lida pelo GitHub (`ConfigManager.hpp`, `LuaBindings*`, `objects/*`), nenhum `hyprctl` no host. O hardware entra só na lista do dono (P1 da spec) |
| II. Sistema visual, emenda 2.3.0 | O arranjo fica em `~/.local/state/yorha-shell/`; o `hyprland.lua` é só lido (o embrulho anota chamadas, não lê o texto). Editou a linha: vale o arquivo e o produto esquece aquela tela (FR-032 a FR-036). O include **grava um arquivo**, o dele, e o comentário "It writes nothing" do `yorha-shell.lua` muda pra dizer isso (junção) |
| III. Padrões e usuário | `version` no estado, migrations idempotentes (FR-037); `.bak` antes de cada escrita; `settings reset` não toca no arranjo |
| IV. Evidência | Cada tarefa de teste nomeia a evidência; a lógica que só se prova em hardware vai pra `TESTES-DO-DONO.md`, marcada como dele (SC-009), sem se dizer pronta |
| V. Spec antes de código | Spec aprovada em 06.11; este plano e as tarefas esperam o OK. O que as sondagens não fecharam está em "Pro dono decidir" |
| VI. Paralelo com contrato antes | Frente 0 sequencial congela o contrato (lado de lá, adaptador, serviço, textos, schemas, `check-018`); A, B e C em paralelo, cada uma com worktree e VM; junção no fim |
| VII. Simplicidade | Um include, um serviço, uma página. O ajudante existe porque três fatos (tela apagada, espelho, erro de config) não chegam ao Lua de outro jeito (S5, S6); o `yorha ipc` dos atalhos já é o mesmo tipo de processo |
| Restrições (adaptador, marcas, licença) | Só o `HyprlandBackend` fala `hyprctl`; nenhum asset do jogo; nada do Serpantinum (spec, Assumptions) |

Sem violações. Nenhuma linha em Complexity Tracking.

## Project Structure

### Documentation

```text
specs/018-monitores/
├── spec.md, plan.md, sondagens.md, data-model.md, quickstart.md, tasks.md
└── contracts/   lado-do-compositor.md, adaptador.md, ipc.md
```

### Source Code

```text
system/hypr/yorha-shell.lua                 # ganha o dofile do include abaixo; o comentário do topo muda
system/hypr/yorha-displays.lua              # NOVO: o lado de lá (embrulho, estado, tentativa, restauração, status)
bin/yorha, lib/yorha/displays.sh            # NOVO: `yorha displays sync|forget|dump`
shell/services/Displays.qml                 # NOVO: o serviço da aba (telas, rascunho, colagem, mensagens, tentativa)
shell/services/Compositor.qml, compositor/{HyprlandBackend,NullBackend}.qml   # monitorSet, displays*, o leitor do Lua serializado
shell/services/SysDisplay.qml               # perde resolution/refresh/scale (fica a luz de tela)
shell/pause/PauseMenu.qml                   # a aba `displays` depois de `windows`
shell/pause/DisplaysPage.qml                # NOVO: a página B (lista à esquerda, mapa à direita)
shell/pause/displays/{ScreenList,ScreenOptions,ArrangeMap,ScreenCard,KeepDialog,Identify}.qml   # NOVOS
shell/strings/Strings.qml                   # Strings.displays, Strings.pause.tabs.displays
shell/fixtures/settings-default.json        # o bloco display (FR-058); fixtures displays-*.json e monitors-*.json
specs/001-yorha-base-hud/contracts/fixtures.schema.json, specs/003-settings-popup/contracts/settings.schema.json

YoRHa-OS-private/lab/ (branch lab-018)
├── 018/sondagens, 018/sondagens.guest, 018/sondagens-extra.guest, 018/spike/yorha-displays.lua   # feitos
├── check-018, 018/block-{lado,tentativa,arquivo,conjuntos,aba,mapa,principal,avisar,display,visual}.sh
└── check-007 (abas), check-019 (os blocos que a 018 absorve), README.md
```

**Structure Decision**: o que depende do compositor fica em dois lugares, e só neles: o include Lua (o que precisa valer
sem shell) e `shell/services/compositor/` (o que o shell pergunta e pede). `Displays.qml` é o serviço da aba e não sabe
o que é Hyprland; a página só desenha o serviço.

## O desenho

### 1. O lado de lá (`yorha-displays.lua`)

Ver `contracts/lado-do-compositor.md` e as transições em `data-model.md`. O que as sondagens fixaram:

| Ponto | Decisão | Sondagem |
|---|---|---|
| Onde anota a base | Embrulho de `hl.monitor` e `hl.workspace_rule` enquanto `load_phase` é verdadeiro; `config.reloaded` (que dispara também na primeira leitura) e `hyprland.start` o desligam, e são registrados antes dos handlers da pessoa, então as chamadas dela em `hl.on` caem em `late_rules` | S1, S11 |
| Include fora do topo | O que vem antes dele não é anotado nem visto: **limite**, documentado; o `yorha` manda pôr no topo (spec, Assumptions). Não há como perceber | S1 (não há API de regras) |
| Como reaplica | Funde os valores salvos na regra da pessoa que casa (nome, `desc:` por prefixo, e por último a reserva), e emite por nome as telas que ficaram sem regra, logo depois da reserva ou no `config.reloaded` | S3-E/F/G, S1b/c/e |
| O que carrega junto (FR-038) | `rule_for`: os campos da regra anotada que o menu não toca; na VM o `vrr` não muda (virtio), então a prova de hardware fica com o dono | S1d |
| Tentativa | `try` arma o `hl.timer` antes da primeira regra; snapshot de `hl.get_monitors()` **mais o último `monitors all -j` do ajudante** (as apagadas e os espelhos não estão no Lua); `keep` cancela, grava, responde; o timer chama `revert`; reload zera tudo (fim da tentativa, FR-024); `monitor.added/removed` encerra (FR-025) | S4 a–h, S5 |
| Restauração | Na leitura (fundindo), no `hyprland.start` (a primeira leitura vê 0 telas: uma aplicação a mais no login, 5 a 66 ms), e 1 s depois do último evento de tela (1,0 a 1,1 s medidos) | S11 |
| Conjunto | `last_set` no estado + o ajudante confirma; uma tela que o próprio produto apagou continua no conjunto (FR-043); um `monitor.removed` vindo desse apagar não é uma saída | S5, S12 |
| Erros de config (FR-035) | O ajudante lê `configerrors` antes de tudo; com erro, o Lua não compara nem esquece, e guarda o aviso pro `status()` | S6 |
| Forget | A linha da aba: uma `try` com as regras anotadas da pessoa (volta sem reload, S10-B); `yorha displays forget`: renomeia o arquivo, vale no reload/login (S10-A) | S10 |
| Espelho | `mirror = "<nome>"`, `mirror = "none"` desfaz; `monitors all -j` dá `mirrorOf` como **id** (`"0"`), o adaptador traduz pelo `id` da lista | S5 |
| Limites do Hyprland | `eval` 250 ms, callbacks 50 ms, tudo zerado no reload; medidos 0,07 e 0,05 ms com 3 telas | S4, fonte |
| Versões | Igual em 0.56.2 e 0.57.0 (a 0.57 soma `hl.get_devices` e `hardwareDetails`) | todas |

### 2. O adaptador

Ver `contracts/adaptador.md`: capacidade `monitorSet` (verdadeira só com o lado de lá na versão do shell, FR-027),
`displays` (o `status()` lido por `hyprctl repl` e convertido do Lua serializado), `displaysTry/Keep/Revert/ForgetSet`,
`focusMonitor`. `monitorInfo` e `focusedMonitorInfo` saem se a busca não achar outro uso (a tabela da spec).

### 3. O serviço e a aba

- `Displays.qml` guarda `screens` (do adaptador, numeradas: embutida primeiro, depois por descrição, FR-004; embutida = nome começando com `eDP-`, `LVDS-` ou `DSI-`), o `draft`,
  a colagem (FR-015: ordem por posição atual, bordas encostadas em px lógicos, menor posição em `0,0`), as mensagens, a
  contagem, a tentativa (relógio lido do compositor, nunca maior que o dele, FR-020), o `drift` (FR-030, com as
  tolerâncias), o Identify e o `dump` da FR-064. Com fixture, `try` muda só a memória e o cenário do fixture responde.
- `DisplaysPage.qml` é a página B do protótipo; `ArrangeMap` desenha cartões no papel (FR-003), arrasto 1:1 com encaixe
  deslizando (FR-067), M e S por teclado (FR-014, FR-016), camadas separadas animadas em 280 ms ease-out, texto por fade
  (FR-066), Reduce motion sem movimento (FR-068); `KeepDialog` aparece em toda tela ligada (uma janela por tela, como as
  notificações), com a tecla já segurada ignorada (FR-020); `ScreenOptions` tem as 7 linhas e o grupo ALL SCREENS (FR-005).
- As regras do projeto valem (FR-069): `Tokens.vline`, colunas que cabem e rolam por linhas inteiras, anel Loading_Circle,
  textos em `Strings.displays`.

### 4. SYSTEM › Display (FR-058 a FR-060)

O bloco `display` do catálogo fica com Brightness, Night light e **Arrange displays…** (`type: action`, `action:
"pause-tab"`, `tab: "displays"`, `requires: monitorSet`; o `SettingsModel` ganha esse tipo de ação, que o `shell.qml` já
sabe fazer: abrir o menu de pausa numa aba). `SysDisplay` perde `monitorText`, `isMonitorKey` e o timer. O que a
check-019 perdia muda pra `check-018` (a tabela da spec); `check-007` e o bloco `gallery` contam 6 abas.

### 5. `check-018` e os fixtures

Blocos em `lab/018/block-*.sh`, no molde da check-019 (`quickstart.md` tem a tabela; `aba`, `mapa` e `visual` são da frente B, sobre fixtures; `telas`, `principal`, `avisar` e `display` da C, sem fixture). O que só se prova com telas de
verdade fica em `TESTES-DO-DONO.md`. Fixtures: o domínio `monitors` ganha os campos da spec (FR-062) e o `displays` traz
o `status` e um `scenario` (`refused-mode`, `mode-gone`, `twins`, `no-include`, `unreadable-state`). Um erro de config num
teste pode travar o Hyprland (019, 1 a 5 %): a check reinicia a VM como a `prova-base` faz.

## Frentes, modelo e donos dos arquivos

Toda frente roda em **Opus 5.5, esforço high** (o padrão da 019, pedido do dono).

| Frente | Worktree / branch | Lab | VM | Só ela mexe em |
|---|---|---|---|---|
| **0** (sequencial) | esta / `018-monitores` | `lab-018` | `t-displays-0` (0.56.2), `t-displays-057` | `yorha-displays.lua` (esqueleto com a API), `yorha-shell.lua`, `lib/yorha/displays.sh`, `Compositor`, `HyprlandBackend`, `NullBackend`, `Displays.qml` (esqueleto com a interface), `PauseMenu` (a aba), `Strings`, `qmldir`, schemas, `settings-default.json` (bloco `display`), `SettingsModel` (a ação `pause-tab`), `check-018` (esqueleto), `check-007` |
| **A** [P] lado de lá | `YoRHa-OS-wt/018-a` / `018-a` | `lab-018-a` | `t-displays-a`, depois `t-displays-a57` | `yorha-displays.lua`, `lib/yorha/displays.sh`, `HyprlandBackend` (só `displays*`), `018/block-{lado,tentativa,arquivo,conjuntos}.sh` |
| **B** [P] a aba | `YoRHa-OS-wt/018-b` / `018-b` | `lab-018-b` | `t-displays-b` | `DisplaysPage.qml`, `shell/pause/displays/*`, `018/block-{aba,mapa,visual}.sh`, fixtures `displays-*.json` |
| **C** [P] serviço e SYSTEM | `YoRHa-OS-wt/018-c` / `018-c` | `lab-018-c` | `t-displays-c` | `Displays.qml`, `SysDisplay.qml`, `018/block-{telas,principal,avisar,display}.sh`, `check-019` (os blocos que perdem), fixtures `monitors-*.json` |
| **J** (junção, sequencial) | esta | `lab-018` | `t-juncao-18-1`, `t-juncao-18-2` | os merges, as edições na 019, a rodada inteira, o antes e depois, `TESTES-DO-DONO.md` |

No máximo 4 VMs ao mesmo tempo no host, `NIER_LAB_CPUS=4 NIER_LAB_MEM=4G`, cada uma pelo portão (`gated_up`). As
branches do lab nunca vão pro GitHub.

### Como as frentes dividem o que é compartilhado

- **A interface de `Displays.qml`** (`screens`, `draft`, `set`, `apply`, `keep`, `revert`, `discard`, `forgetSet`,
  `identify`, `messages`, `dirty`, `trial`, `drift`, `dump`) é congelada na frente 0 com um esqueleto que funciona sobre
  os fixtures. B desenha contra ela; C a implementa de verdade. Um campo novo passa por quem coordena.
- **A API Lua** (`YORHA_DISPLAYS.{version,status,try,keep,revert,forget_set,sync}`) e o formato de `status()` são
  congelados na frente 0; A a implementa; o backend (frente 0) já a chama.
- **`settings-default.json`**: só a frente 0 (bloco `display`). **`Strings.qml`, `qmldir`, schemas, `PauseMenu`**: só a
  frente 0, com todos os textos das três frentes. Uma frente que precise de texto novo pede à coordenação.
- **`check-018`**: a frente 0 entrega o esqueleto que faz `source` dos blocos; cada frente escreve só os dela.

## O que não se prova na VM (lista do dono, SC-009)

A coluna da direita da tabela "Como cada coisa se prova" da spec, mais o que as sondagens acrescentaram: painel de 240 Hz
e Dell de 100 Hz trocando de modo e o tempo da imagem voltar; NVIDIA com escala fracionária e rotação; **pra que lado o
90° gira** (a VM não mostra o painel físico: o `grim` entrega a imagem já na orientação lógica, S9); **`vrr` e `bitdepth`
carregados da regra da pessoa** (na VM o `vrr` não muda: S1d); espelho de tamanhos diferentes; cabo, dock, suspender e
voltar; o próprio `monitors.lua` do dono na migração; duas telas iguais de verdade (ninguém tem). A lista fica em
`TESTES-DO-DONO.md`, marcada como dele.

## Pro dono decidir

**Q1. O arquivo de estado é Lua, não JSON.** Lua é o único leitor e escritor (o compositor), não tem JSON, e a caixa
`load(…, "t", {})` é segura (S6). O shell nunca lê o arquivo: pergunta pelo adaptador. `yorha displays forget` só
renomeia. **Recomendo:** Lua. A alternativa (JSON) exige um parser JSON em Lua no include, ou o shell como escritor, o
que quebra "vale com o shell desligado".

**Q2. O ajudante `yorha displays sync`, um processo que o compositor pede.** É o único jeito achado de o lado de lá ver
tela apagada, espelho e erro de config (S5, S6), e custa 64 a 75 ms (S12). Roda no reload, no login e depois de uma tela
entrar ou sair; nunca no caminho do Apply. **Recomendo:** aceitar. Alternativa: ler `/sys/class/drm/*/status` e o EDID
em Lua, que é reimplementar o que o `hyprctl` já dá.

**Q3. Uma aplicação a mais no login.** A primeira leitura da config vê 0 telas (S11), então o lado de lá restaura no
`hyprland.start`, 5 a 66 ms depois do socket responder. No login a tela já troca de modo de qualquer jeito.
**Recomendo:** aceitar. Alternativa: emitir no escuro pelo último conjunto gravado, que erra quando o hardware mudou.

**Q4. Trocar `monitorInfo` por `monitorSet` no adaptador.** Depois da FR-058, ninguém usa `monitorInfo` nem
`focusedMonitorInfo` (a tabela da spec). **Recomendo:** tirar os dois na junção, com a busca como evidência.

As P1 (teste em hardware antes da 0.1.0) e P2 (SYSTEM › Display) continuam as da spec.

**Resposta do dono (09.11.2026):** "manda bala". Aprovou o plano como está, com as quatro recomendações: Q1 estado em
Lua; Q2 o ajudante `yorha displays sync`, um processo que o compositor pede; Q3 uma aplicação a mais no login (no
`hyprland.start`); Q4 `monitorSet` no lugar de `monitorInfo` no adaptador.

## Riscos

| Risco | O que faz |
|---|---|
| A regra da pessoa muda sozinha (um `if` no Lua dela) | Parece edição e o menu esquece; limite da spec, cai pro lado do arquivo |
| Uma tela apagada e desplugada (sem evento) | O ajudante confirma o conjunto no próximo reload/login; até lá o conjunto é o de antes. Hardware: lista do dono |
| O Hyprland trava com erro de config (019) | A `check-018` reinicia a VM; o produto não muda nada |
| Uma frente precisa de texto ou campo novo | Para e avisa quem coordena; nunca edita arquivo de outra |
| Arrastar no mapa na VM (`lab/click`) é lento | O bloco `mapa` mede por `lab/burst`; o 1:1 de verdade fica com o dono |
| Uma saída `headless` apagada ignora `output remove` e fica como fantasma até ser religada (S5x) | Só no lab: os ajudantes da `check-018` religam antes de remover. Em hardware, o ajudante confirma o conjunto |

## Complexity Tracking

Nenhuma violação da constituição.
