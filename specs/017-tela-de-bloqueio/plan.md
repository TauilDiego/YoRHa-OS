# Implementation Plan: bloqueio, tempo sem uso e tampa

**Branch**: `017-tela-de-bloqueio` | **Date**: 2026-11-09 | **Spec**: [spec.md](spec.md)

**Input**: `specs/017-tela-de-bloqueio/spec.md` (rascunho 2, com as decisões do dono de 09.11) e as sondagens de 09.11
([research.md](research.md)).

**Status**: o dono respondeu Q1 a Q4 em 09.11 (abaixo, e D14 na spec): Q1, Q3 e Q4 aceitas; Q2 (`yorha unlock`) rejeitada. A
branch tem a `main` de 08da116 (Power › Profile de verdade; merge b9bcef0).

## Summary

O bloqueio passa a trancar de verdade, com o `WlSessionLock` do próprio Quickshell, e atende POWER › Lock, `loginctl
lock-session`, o tempo sem uso, o sono e a tampa. O shell ouve o logind por `gdbus monitor` e segura o sono com um atraso de
`systemd-inhibit` só até a sessão trancar. O tempo sem uso é o `IdleMonitor` do Quickshell, recriado a cada mudança. A tampa
fica do lado do compositor, dentro do `yorha-displays.lua` da 018, pra valer com o shell fora do ar. Nada novo em
`system/deps`, nada escrito em `/etc`, `/sys` nem na config da pessoa.

O que as sondagens mudaram no desenho (detalhes em research.md):
- **A queda (B2):** no Hyprland 0.57 a opção `misc:allow_session_lock_restore` vem falsa, e com ela falsa um shell que tranca de
  novo **morre** com erro do protocolo, em laço. O `yorha-shell.lua` liga a opção, e o shell só tranca de novo ao subir se o
  valor efetivo for verdadeiro. Com ela ligada, a tela de bloqueio volta em 2,1 s, sem quadro do desktop.
- **O TTY (B2b):** `loginctl unlock-session` não destrava com o cliente morto. O dono não quer comando do produto que destrave
  sem a senha (Q2): o caminho do TTY é `yorha shell restart` pra ter a tela de volta, ou encerrar a sessão.
- **Outro bloqueador (B4):** o Hyprland não recusa o segundo: com a opção falsa ele o mata, com ela verdadeira os dois ficam.
  O produto confere antes de trancar.
- **O `faillock` (B5):** alcança o shell sem root, e o tempo que falta sai de `faillock --user`. A conta própria cai.
- **O tempo sem uso (B6):** o `IdleMonitor` não aceita mudança em execução (recria-se), respeita o pedido do Wayland e não o
  do logind (lido da lista do logind). O pedido por D-Bus dos navegadores fica de fora na 0.1.0.
- **A tampa e o sono (B8, B9, B11):** a tampa falsa por `uinput` funciona na VM (logind e binds `switch:` do Hyprland); a VM
  dorme e acorda, mas a imagem não volta, então "o primeiro quadro ao acordar" é do dono.

## Technical Context

**Language/Version**: QML / JS (Qt 6.12), Quickshell 0.3.2; Lua 5.4 do Hyprland (o `yorha-shell.lua` e o lado de lá da 018);
Bash (`bin/yorha`, lab)

**Primary Dependencies**: `Quickshell.Wayland` (`WlSessionLock`, `WlSessionLockSurface`, `IdleMonitor`), `Quickshell.Services.Pam`
(`PamContext`), `gdbus` (glib2), `busctl` e `systemd-inhibit` (systemd), `faillock` (pam), `hyprctl` (só no adaptador). Nada
novo em `system/deps` (FR-067)

**Storage**: `settings.json` (`SettingsState`) ganha as chaves das 6 linhas e o padrão de Suspend after decidido na primeira
vez; `$XDG_RUNTIME_DIR/yorha-shell/lock.state` (a marca, volátil); o estado de telas da 018 ganha `lid` (só na memória do
Lua, nunca gravado)

**Testing**: `lab/check-017` (nova, blocos `lab/017/block-*.sh`), com a tampa falsa e a suspensão real da VM; as checks 003,
007, 008, 018 e 019; em 1080 e 1,25; em `hypr-iso` (0.56.2) e `hypr-057` (0.57.0); tudo com `lab/perf`

**Target Platform**: Arch, Hyprland 0.56.2 e 0.57 com config em Lua. Niri e Mango: `NullBackend`, as linhas somem

**Project Type**: UI de desktop (shell Quickshell) + o include Lua do compositor

**Performance Goals**: cobrir em menos de 1 s (medido: 26 ms até `secure`); a tela de volta depois de uma queda em até 10 s
(medido 2,1 s); soltar o sono logo depois do bloqueio (medido 42 ms até `secure` e 15 ms até o kernel dormir); ações sem uso com
no máximo 5 s de erro (SC-005)

**Constraints**: a senha nunca sai da memória (FR-015); nada escrito em `/etc`, `/sys`, nem na config da pessoa; o produto nunca
segura o sono com `block`; com fixture, nada tranca, chama o PAM, apaga a tela nem suspende; log sem WARN/ERROR; nada roda na
máquina do dono

**Scale/Scope**: 74 requisitos, 10 histórias, 6 linhas novas ou reescritas em Power + Lid closed só de leitura, 4 serviços
novos, 1 check nova

## Constitution Check

*GATE: passa antes da pesquisa e depois do desenho.*

| Princípio | Como o plano cumpre |
|---|---|
| I. Sistema do dono | As sondagens rodaram numa VM. A máquina do dono recebe cada merge pelo `yorha update` do canal local, quando ele quiser, e roda a lista curta daquela entrega (D11). Nenhuma tarefa roda nela |
| II. Sistema visual | Usa o PAM, o logind e o modo de sono que o sistema já tem, sem editar nada: o serviço `login` de `/etc/pam.d` (R4), o atraso e as propriedades do logind (R3), o modo de sono só lido (D6). O comando do `deep` é oferecido pra a pessoa copiar; o produto nunca roda |
| III. Padrões e usuário | As linhas novas seguem a regra do arquivo da 019 (FR-065); o padrão de Suspend after é decidido uma vez, na primeira subida, e guardado (FR-066); a marca do bloqueio é volátil |
| IV. Evidência | Cada tarefa nomeia a evidência. O que a VM não mostra (o primeiro quadro ao acordar, a tampa de verdade, o `deep` na NVIDIA) vai pra lista do dono por entrega, sem se dizer pronto |
| V. Spec antes de código | Spec com as decisões de 09.11; o dono respondeu Q1 a Q4 em 09.11 (D14) |
| VI. Paralelo com contrato antes | Frente 0 congela o contrato (serviços, adaptador, textos, catálogo, fixtures, check); A e B em paralelo; C depois da 018 na `main`; junção no fim |
| VII. Simplicidade | Quatro serviços pequenos (`Lock`, `Idle`, `Logind`, `Lid`), uma página de bloqueio. Nenhum processo novo próprio: os filhos são `gdbus`, `systemd-inhibit` e `busctl` |
| Restrições (adaptador, marcas, licença) | Trancar, apagar a tela, a tela em foco e as opções do Hyprland passam pelo adaptador (FR-070); a tampa sem shell fica no include, como a 018 FR-061. Nenhum asset do jogo |

Sem violações. Nenhuma linha em Complexity Tracking.

## Project Structure

### Documentation

```text
specs/017-tela-de-bloqueio/
├── spec.md, plan.md, research.md, data-model.md, quickstart.md, tasks.md
└── contracts/   servicos.md, adaptador.md, lado-do-compositor.md, ipc.md
```

### Source Code

```text
system/hypr/yorha-shell.lua               # liga allow_session_lock_restore, key_press/mouse_move_enables_dpms; comentário do topo
system/hypr/yorha-displays.lua            # (da 018) ganha a parte da tampa: YORHA_DISPLAYS.lid, binds switch:, exceção à FR-049
lib/yorha/displays.sh                     # o ajudante da 018 passa a ler LidClosed
shell/services/Lock.qml                   # NOVO: o estado do bloqueio, quem tranca, a marca, LockedHint, o cartão, o PAM
shell/services/Idle.qml                   # NOVO: os quatro limites, recriados; pedidos de não apagar; aviso; apagar; suspender
shell/services/Logind.qml                 # NOVO: gdbus monitor, o atraso do sono, propriedades da tampa e do sono, suspend_stats
shell/services/Lid.qml                    # NOVO: o que a tampa faz agora (sys.power.lid), modo de sono, o comando, "não dormiu"
shell/services/SysPower.qml               # ganha a chave `lid` (info), lendo Lid.qml
shell/services/Session.qml                # POWER › Lock chama Lock.lock("menu"); inibidores `idle` expostos pro Idle
shell/services/Settings.qml, SettingsModel.qml   # as 6 chaves, o padrão decidido na primeira vez, o motivo "outra ferramenta"
shell/services/Compositor.qml, compositor/{HyprlandBackend,NullBackend}.qml  # sessionLock, screenPower, lidSwitch, lockRestore
shell/lock/LockScreen.qml                 # NOVO: o WlSessionLock e uma superfície por tela
shell/lock/{LockPaper,LockClock,StatusCard,AuthCard,PasswordSquares,Interference,IdleVeil}.qml   # NOVOS
shell/shell.qml                           # instancia LockScreen e o véu; fecha menus e transmissões ao trancar
shell/strings/Strings.qml                 # Strings.lock, Strings.settings.power.*, motivos
shell/fixtures/settings-default.json      # o bloco power: Screen off after, Lock after, Suspend after, Lock before suspend,
                                          # Lock clock, Lock information, Lid closed (sys.power.lid)
shell/fixtures/lock-*.json                # os estados (US10)
specs/001-yorha-base-hud/contracts/fixtures.schema.json, specs/003-settings-popup/contracts/settings.schema.json

YoRHa-OS-private/lab/ (branch lab-017)
├── 017/sonda-ui, 017/sonda-inibe, 017/b4-matriz.guest, 017/tampa-falsa.py     # feitos (sondagens)
├── check-017, 017/block-{contrato,bloqueio,senha,queda,telas,visual,sem-uso,sono,convivencia,tampa,deep}.sh
└── README.md
```

**Structure Decision**: o que precisa valer sem shell fica no include Lua (a tampa, a volta do bloqueio pela opção do
Hyprland, acordar a tela por tecla); o resto, em serviços do shell que não sabem o que é Hyprland. A tela de bloqueio é uma
pasta própria (`shell/lock/`), irmã do LOGIN da 011 nos componentes do `ds`.

## O desenho

### 1. `Lock.qml`: o estado do bloqueio

Ver `contracts/servicos.md` e as transições em `data-model.md`.

| Ponto | Decisão | Sondagem |
|---|---|---|
| Pedir | `lock(source)`, com `source` em `menu`, `logind`, `idle`, `sleep`, `lid`, `restore`. Só `menu` tem os triângulos; os outros, o corte (FR-005) | B1 |
| Antes de trancar | Confere outro bloqueador (processo conhecido, `LockedHint` sem ter sido ele). Achou: `heldByOther`, nada na tela, log, solta o sono | B4, B15 |
| A marca | `$XDG_RUNTIME_DIR/yorha-shell/lock.state`, escrita **no pedido** (não na confirmação), apagada ao destravar. Guarda `source` e o `suspend_stats/success` da última conferência | B2, B3b |
| Ao subir | Lê a marca e o `lockRestore` do adaptador. Marca e opção verdadeira: tranca com o corte. Marca e opção falsa: não tranca, `restoreBlocked: true` no dump, uma linha no log (o Hyprland segura a tela morta; o caminho é o TTY). O sono que passou sem ele (o número subiu) com Lock before suspend: tranca | B2, B3b |
| `LockedHint` | `true` quando o compositor confirma, `false` ao destravar | B3 |
| Destravar | Senha certa, ou `Unlock` do logind com o shell no ar; os dois apagam a marca. Nenhum comando do produto destrava sem a senha (Q2). O fixture nunca destrava nada | B2b |
| A senha | Um `PamContext { config: "login" }`; a resposta é dada uma vez e a cópia zerada. Campo vazio não chama o PAM | B5 |
| Travado | A mensagem "locked due to" do PAM liga o estado; o tempo vem de `faillock --user $USER` + `unlock_time` | B5 |
| O cartão | Fica na tela em foco ao trancar (pergunta ao adaptador). As teclas chegam por qualquer superfície e vão pro estado do cartão, que é do serviço | B14 |

### 2. `Idle.qml`: o tempo sem uso

- Quatro limites: aviso (Lock after − 10 s, só com a tela acesa), bloquear, apagar, suspender. Cada um é um `IdleMonitor` com
  `respectInhibitors: true`, num `Loader`; qualquer mudança (linha, pedido de não apagar, tela trancada) recria os quatro
  (B6). O `Loader` desliga todos com o hypridle ou o swayidle rodando (FR-054) e com fixture.
- Pedidos do logind: os inibidores `idle` em modo `block` da lista (o `Session.qml` já lê) desligam os quatro enquanto valem.
- Apagar: `Compositor.setScreenPower(false)`; qualquer tecla acende pelo próprio Hyprland (R7); ao subir, acende o que ele apagou.
- Suspender: `systemctl suspend` (o logind respeita os bloqueios dos outros).
- Teste: `YORHA_IDLE_SCALE` (só no ambiente, nunca no catálogo) divide os tempos (FR-072).

### 3. `Logind.qml`: os sinais e o sono

- Um `gdbus monitor --system --dest org.freedesktop.login1`, filtrado pelos caminhos desta sessão e do manager (B3).
- O atraso do sono (B11): um `systemd-inhibit --what=sleep --mode=delay` filho. `PrepareForSleep(true)`: com Lock before suspend,
  `Lock.lock("sleep")`; ao confirmar, mata o filho. Já trancado: mata na hora. `PrepareForSleep(false)`: recria.
- Propriedades lidas (B12): `LidClosed`, `Docked`, `HandleLidSwitch`, `HandleLidSwitchDocked`, `HandleLidSwitchExternalPower`.
  Não lê `logind.conf`.

### 4. A tampa: no compositor, pela 018

Ver `contracts/lado-do-compositor.md`. A parte do Lua é um acréscimo ao `yorha-displays.lua` da 018 (R8):
binds `switch:` registrados depois da leitura, só sem bind de tampa da pessoa (B16, pelo embrulho da 018); fechar com outra
tela ligada apaga a embutida sem gravar e sem mudar o conjunto; abrir põe `disabled = false` e restaura o conjunto; sem outra
tela, nada (o logind suspende). O ajudante `yorha displays sync` lê `LidClosed` pra a sessão que começa com a tampa fechada.

No shell, `Lid.qml` só lê e explica: o valor de Lid closed, o card, o modo de sono, o comando do `deep`. E faz duas coisas
ativas: (1) com a tampa fechada e nenhuma outra tela ligada, se o `PrepareForSleep` não vier em 5 s e a regra do sistema for
suspender ou hibernar, pede `systemctl suspend` (FR-043; cobre o caso em que o logind se acha "docked" por um monitor
conectado e desligado na DISPLAYS); (2) ao abrir, se o número de `suspend_stats/success` não subiu, uma transmissão diz que não
dormiu e quem segurou (FR-052).

### 5. A tela (`shell/lock/`)

A direção A do protótipo (DZEoAAiCiWx6Xhg2dgvWTg), com os componentes do `ds` que o menu já usa (`PaperDecor`, `Rule`,
`Card`, `KeyHints`, o anel). Uma `WlSessionLockSurface` por tela; a do cartão desenha os dois cartões e a barra de teclas; as
outras, papel, cabeçalho, relógio, data e marca (FR-061). A entrada pelo menu usa os triângulos do menu de pausa; se a B13 não
fechar, o corte (a spec já prevê). O véu do aviso é uma camada `yorha-idle` (não é bloqueio).

### 6. SYSTEM › Power (FR-030, FR-046, FR-064)

Linhas, nesta ordem: Battery, Profile (continua da 019), Screen off after, Lock after, Suspend after, Lock before suspend,
Lid closed, Lock clock, Lock information. As seis do produto são linhas comuns do `Settings` com DEFAULT no card; Lid closed é
`sys.power.lid`, só de leitura, com NOW. Com hypridle ou swayidle rodando, as três de tempo ficam apagadas com o motivo.

## As contradições, resolvidas

| # | Onde | Resolução |
|---|---|---|
| 1 | **018 FR-049, US5.7, SC-006** (acender a embutida quando nenhuma sobraria) | A guarda da FR-049 no `yorha-displays.lua` ganha a exceção: com `lid.closed`, a embutida conta como indisponível e **não** acende; sobra a decisão pro logind (suspender) e pro `Lid.qml` (pedir a suspensão, FR-043). Na junção, a 018 ganha a nota nas três linhas. O que o próprio produto aplica continua não apagando tudo: a tampa não é algo que o produto aplica |
| 2 | **019 FR-044** (tudo pelo shell) | Apagar e acender a embutida pela tampa roda no include, como a 018 FR-061. O shell só lê o estado, pela capacidade `lidSwitch` |
| 3 | **019 FR-004** (linha apagada só pelo que falta na máquina) | O motivo passa a ter dois tipos: falta na máquina, ou "outra ferramenta já faz" (`hypridle is handling idle time.`). Mesmo visual, outro texto. Emenda de uma frase na FR-004 da 019, na junção |
| 4 | **019 FR-002 e FR-005** (linha `sys.*` mostra só o sistema; card só NOW) | Screen off after, Lock after, Suspend after, Lock before suspend, Lock clock e Lock information são do produto: linhas do `Settings.keys` com DEFAULT. Só Lid closed é `sys.power.lid`, com NOW |
| 5 | **018 FR-031** (aplica só no Apply, reload, login e troca de conjunto) | Abrir a tampa é mais um momento de restaurar o arranjo do conjunto. Não é reagir a uma mudança de fora: é o produto devolvendo o que ele mesmo apagou |
| 6 | **Plano da 019, etapa 3** (a ordem) | As três linhas andam juntas aqui, antes de Night light. Profile fica na conversa da 019 |
| 7 | **Princípio IV** (a VM não tem tampa nem sono de verdade) | A tampa falsa (B8) prova a lógica na VM; a VM dorme e acorda (B11) e prova a ordem e os tempos pelo log. Ficam com o dono só o primeiro quadro ao acordar, a tampa de verdade, o Dell e o `deep` na NVIDIA, por entrega (D11) |
| 8 | **FR-055** (o compositor recusa o segundo) | Falso no Hyprland 0.57 (B4). O produto confere antes de trancar e nunca tranca por cima de outro (R6). Com a opção de restaurar ligada, um segundo bloqueador aberto depois do produto toma a tela sem matar ninguém; com ela falsa, morreria. A FR-055 passa a dizer isso; o limite do instante simultâneo vai pras notas |
| 9 | **FR-021** (`loginctl unlock-session` destrava) | Vale só com o shell no ar (B2b). Com o shell morto, nada destrava sem a senha (Q2, rejeitada): o README passa o caminho do TTY (a volta sozinha; `yorha shell restart` e a senha; em último caso, encerrar a sessão). A FR-021 já foi reescrita na spec |
| 10 | **FR-019 e FR-020** (ligar a opção; trancar de novo ao subir) | O arquivo liga a opção, e o shell tranca de novo **só** se o valor efetivo for verdadeiro (lido pelo adaptador). Com o arquivo da pessoa pondo falso, o shell não tenta (morreria em laço, B2): a tela morta do Hyprland segura a sessão, e o caminho é o TTY |
| 11 | **FR-031** (todo pedido de não apagar vale) | Valem os do Wayland (o monitor respeita) e os do logind (lidos da lista). Os do D-Bus (`org.freedesktop.ScreenSaver`) ficam de fora na 0.1.0, com nota na release (Q3) |
| 12 | **FR-014** (conta própria se o `faillock` não alcançar) | Alcança (B5). A conta própria não existe; o tempo vem do `faillock` |
| 13 | **FR-051** (a medida do sono) | Só com `last_hw_sleep` presente (B12). Sem ele, o card não mede; o "não dormiu" da FR-052 usa `suspend_stats/success`, que existe em toda máquina |

## Decisões do dono de 09.11 (gravadas na spec)

- **D11 (P1, superada):** o dono usa o YoRHa-Shell todo dia no notebook dele e recebe cada merge pelo `yorha update` do canal
  local. As provas de hardware (tampa, sono, `deep`, bateria, duas telas) são dele, por entrega, com uma lista curta em cada
  update. Não há rodada separada antes da release pra 017.
- **D12 (P2):** só Lock clock e Lock information viram opções no SYSTEM.
- **D13:** desde 09.11 o Serpantinum saiu da máquina do dono. Hoje SUPER+L e a tecla de energia rodam `hyprlock` (sem
  `hyprlock.conf`), não há hypridle, nada tranca sozinho, e o `hyprpolkitagent` sobe pela config dele. O produto nunca edita a
  config: a passagem é o dono trocando as linhas dele (abaixo).

## O que muda na máquina do dono, e o que ele faz

Nada muda sozinho além do que vem no `yorha update` (o shell e o `yorha-shell.lua`). Depois da entrega da frente A:

1. Trocar, no `~/.config/hypr/hyprland.lua` dele, o `hyprlock` das duas linhas (SUPER+L e a tecla de energia) por
   `loginctl lock-session`, por exemplo:
   ```lua
   hl.bind("SUPER + L", hl.dsp.exec_cmd("loginctl lock-session"))
   ```
   Com o `loginctl`, qualquer bloqueador atende, e o YoRHa-Shell entra com o corte. (Se quiser os triângulos do menu no
   SUPER+L, `yorha ipc lock lock menu` no lugar.) O `hyprpolkitagent` fica como está.
2. Conferir que não sobrou nenhum `hyprlock` rodando ou sendo chamado (o produto não tranca por cima dele, R6).
3. Depois da frente B: nada a fazer; os tempos padrão valem (5, 5, 15 min, com bateria). Se quiser, mudar em SYSTEM › Power.
4. Depois da frente C, com o OK dele (D6): copiar o comando do `deep` do card de Lid closed, rodar, e testar fechar a tampa
   (o risco da NVIDIA acordando só ele prova). Desfazer: apagar `/etc/systemd/sleep.conf.d/10-deep.conf`.

A lista curta de cada entrega (a lista do dono da spec, dividida):

| Entrega | O que o dono confere |
|---|---|
| A (bloqueio) | SUPER+L tranca; a senha dele destrava; 3 erros travam e o tempo aparece; Caps Lock físico; notebook 1,25 + Dell: o cartão fica na tela do foco |
| B (sem uso e sono) | O vídeo no navegador segura o apagar (se for D-Bus, não segura: Q3); POWER › Suspend e acordar já trancado; o padrão de Suspend after com bateria |
| C (tampa) | Fechar com o Dell: só o notebook apaga e volta ao abrir; sem o Dell: tranca e dorme; desplugar o Dell com a tampa fechada; ligar e logar com a tampa fechada; o `deep` e a mochila fria |

## Frentes, modelo e donos dos arquivos

Toda frente roda em **Opus 5.5, esforço high** (o padrão da 018 e da 019).

| Frente | Worktree / branch | Lab | VM | Só ela mexe em |
|---|---|---|---|---|
| **0** (sequencial) | esta / `017-tela-de-bloqueio` | `lab-017` | `t-bloqueio-0` (0.57), `t-bloqueio-56` (só a T003) | esqueletos de `Lock`, `Idle`, `Logind`, `Lid`; `LockScreen` (esqueleto); adaptador; `yorha-shell.lua`; `Strings`; `qmldir`; schemas; bloco `power` do catálogo; `Settings.keys`; `SettingsModel` (motivo "outra ferramenta"); `Session.qml`; `shell.qml`; `check-017` (esqueleto) |
| **A** [P] bloqueio e senha | `YoRHa-OS-wt/017-a` / `017-a` | `lab-017-a` | `t-bloqueio-a` | `Lock.qml`, `shell/lock/*`, fixtures `lock-*.json`, `017/block-{bloqueio,senha,queda,telas,visual}.sh` |
| **B** [P] sem uso e sono | `YoRHa-OS-wt/017-b` / `017-b` | `lab-017-b` | `t-bloqueio-b` | `Idle.qml`, `Logind.qml`, `shell/lock/IdleVeil.qml`, `017/block-{sem-uso,sono,convivencia}.sh` |
| **C** tampa (depois da 018 na `main`) | `YoRHa-OS-wt/017-c` / `017-c` | `lab-017-c` | `t-bloqueio-c` | `Lid.qml`, a parte da tampa em `yorha-displays.lua` e `lib/yorha/displays.sh`, `SysPower` (chave `lid`), `017/block-{tampa,deep}.sh` |
| **J** (junção) | esta | `lab-017` | `t-juncao-17-1`, `t-juncao-17-2` | os merges, as emendas na 018 e na 019, a rodada inteira, `TESTES-DO-DONO.md` |

No máximo 4 VMs no host, `NIER_LAB_CPUS=4 NIER_LAB_MEM=4G`, cada uma pelo portão (`gated_up`). As branches do lab nunca vão
pro GitHub.

### Como as frentes dividem o que é compartilhado

- **A interface dos quatro serviços** (`contracts/servicos.md`) é congelada na frente 0 com esqueletos que respondem sobre os
  fixtures. B chama `Lock.lock(source)` e lê `Lock.locked`; A não chama nada de B.
- **`Strings.qml`, `qmldir`, schemas, catálogo, `Settings.keys`, `shell.qml`**: só a frente 0, com todos os textos e linhas.
- **`yorha-displays.lua`**: é da 018. A frente C só começa com a 018 na `main` e com a emenda do contrato da 018 aceita (Q4).
- **`check-017`**: a frente 0 entrega o esqueleto que faz `source` dos blocos; cada frente escreve só os dela.

## Pro dono decidir (respondidas em 09.11)

**Q1. Ligar `allow_session_lock_restore` no arquivo do produto.** É o que traz a tela de bloqueio de volta depois de uma
queda (2,1 s, sem mostrar o desktop). O preço: com ela ligada, um segundo bloqueador aberto depois do produto toma a tela sem o
Hyprland avisar. O produto nunca tranca por cima de outro. **Recomendo:** ligar. **Resposta (09.11): aceita.**

**Q2. Um comando `yorha unlock` pro TTY.** Se o shell cai e não volta, `loginctl unlock-session` não destrava no Hyprland
0.57; o comando certo é longo e do Hyprland. **Recomendo:** `yorha unlock`, e o README com o passo a passo. **Resposta
(09.11): rejeitada.** "não acho uma boa ideia isso. yorha unlock.... talvez abra uma brecha... melhor não fazer". O produto não
tem comando que destrave sem a senha. A T006 cai, e o README passa o caminho do TTY da FR-021: a volta sozinha em uns 2 s;
senão, TTY (Ctrl+Alt+F2), `yorha shell restart` e a senha na tela de bloqueio; senão, `loginctl terminate-session <id>` (as
janelas se perdem). A tela de queda do próprio Hyprland mostra o comando de escape dele; é do Hyprland, e o produto não o
embrulha nem o anuncia.

**Q3. Os pedidos de "não apagar" por D-Bus fora da 0.1.0.** Os navegadores que só pedem pelo `org.freedesktop.ScreenSaver`
não seguram o tempo sem uso (ninguém atende esse nome sem o hypridle). O pedido do Wayland e o do logind valem. **Recomendo:**
aceitar na 0.1.0, com uma linha nas notas da release, e o teste do vídeo no navegador na sua lista. **Resposta (09.11):
aceita**, com a linha nas notas e o vídeo na lista da entrega B.

**Q4. A tampa espera a 018.** A tampa mora no arquivo de telas da 018 (apagar a embutida sem gravar, a exceção à FR-049).
**Recomendo:** a frente C começa quando a 018 estiver na `main`; as frentes 0, A e B andam já. **Resposta (09.11): aceita.**

## Riscos

| Risco | O que faz |
|---|---|
| A 0.56.2 se comporta diferente na queda ou no segundo bloqueador | A T003 repete B2, B4, B6 e B8 na `hypr-iso` antes do congelamento; diferença volta pro dono |
| O nome do dispositivo da tampa não é "Lid Switch" num notebook | O lado de lá procura o switch por `hl.get_devices` (0.57) e cai em "Lid Switch"; a lista do dono confere |
| Os triângulos de entrada deixam um quadro do desktop (B13) | Corte no lugar (a spec já prevê); vai pro dono só se ele quiser outra coisa |
| O hyprlock do dono ainda rodando por um bind esquecido | `heldByOther` no dump e no log; a lista da entrega A diz pra conferir |
| A imagem não voltar depois de acordar no notebook (NVIDIA) | É do driver, não do produto; a lista do dono registra, e o `deep` só entra com o OK dele |
| A 018 atrasar | A frente C espera; 0, A e B não dependem dela |

## Complexity Tracking

Nenhuma violação da constituição.
