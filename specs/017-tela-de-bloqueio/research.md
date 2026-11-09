# Research: bloqueio, tempo sem uso e tampa (sondagens B1 a B16)

Rodadas em 09.11.2026, pelo agente U46, numa VM só (`t-bloqueio-57`, camada de `hypr-057`: Hyprland 0.57.0-3, Quickshell
0.3.2-1, systemd 262, kernel 7.2.14), dentro da sessão `lab/perf`
`2026-11-09T035548-vm-t-bloqueio-57-017-sondagens-do-plano-u46-lock-pam-fail` (pass, 30 min, CPU média 2 pp acima da base).
A camada foi apagada no fim. A 0.56.2 não rodou aqui; a T003 repetiu as sondagens que mudam o desenho (B2, B4, B6, B8) na
`hypr-iso` antes de congelar o contrato: ver "A 0.56.2 (T003)" abaixo. Nenhuma diferença muda o desenho.

Os instrumentos estão no repositório privado (branch `lab-017`): `lab/017/sonda-ui/shell.qml` (um shell de sondagem, não o
produto: `WlSessionLock`, `PamContext`, `IdleMonitor`, `gdbus monitor` do logind e o atraso do sono, tudo por `qs ipc call
sonda …`, sincronizado como `~/nier/ui`, e o `nier-ui-run` faz o papel do supervisor), `lab/017/sonda-inibe/shell.qml` (uma
janela com `IdleInhibitor`), `lab/017/b4-matriz.guest` (dois bloqueadores) e `lab/017/tampa-falsa.py` (uma tampa por
`uinput`). As saídas cruas e as capturas estão em `YoRHa-OS-private/central/bloqueio-017/plano/` (um `.txt` por sondagem).

## Resultado

| # | Pergunta | Resultado na 0.57.0 | Veredito |
|---|---|---|---|
| B1 | O bloqueio cobre e confirma? E sem tela? | `secure` 26 ms depois do pedido; a superfície nasce em cada tela, inclusive numa tela criada com a sessão trancada e na embutida religada pela tampa. Sem nenhuma tela ligada, o Hyprland cria a `FALLBACK` e o bloqueio continua `secure` | **Dá** |
| B2 | O shell reiniciado tranca de novo? | `misc:allow_session_lock_restore` vem **falso**. Falso: o Hyprland mostra a tela "the lockscreen app died" (nenhum quadro do desktop), e um shell novo que pede o bloqueio **leva um erro fatal do protocolo** (`invalid object 46`) e morre: laço de 4 subidas em 10 s. Verdadeiro: a tela de bloqueio volta 2,1 s depois do `kill -9` (o supervisor do lab espera 2 s; o do produto, 1 s); rajada a cada 250 ms: papel, tela morta, papel, nunca o desktop | **Dá, só com a opção ligada.** Muda a FR-019/FR-020 (ver Contradições) |
| B2b | O caminho do TTY | `loginctl unlock-session` não faz nada com o cliente morto (o Hyprland não ouve o logind). A tela de queda do próprio Hyprland mostra um comando de escape dele, que destrava sem senha; é do Hyprland, não do produto | **Muda a FR-021:** o produto não tem comando que destrave sem a senha (Q2, rejeitada pelo dono); o caminho do TTY é `yorha shell restart` e a senha, ou encerrar a sessão |
| B3 | O shell ouve o logind sem programa novo? | `gdbus monitor --system --dest org.freedesktop.login1` (glib2, já no sistema) entrega `Session.Lock`, `Session.Unlock`, `PrepareForSleep(true/false)`, `LidClosed` e `LockedHint`. O Hyprland **não** mexe no `LockedHint`; o usuário pode (`busctl call … Session SetLockedHint b true`, rc 0). `loginctl unlock-session` não zera o `LockedHint` sozinho | **Dá**; o shell mantém o `LockedHint` (FR-003) |
| B3b | Saber, ao subir, que a máquina dormiu sem ele | `/sys/power/suspend_stats/success` é legível por todos e subiu de 0 pra 1 na suspensão da VM | **Dá:** a marca guarda o número |
| B4 | O segundo bloqueador é recusado? | O hyprlock 0.9.7 aborta na VM (`compileShader() failed`, virtio-gpu), então o outro bloqueador foi uma segunda instância do Quickshell. Opção falsa: **o segundo, seja qual for, morre** com erro fatal do protocolo. Opção verdadeira: os dois ficam vivos e os dois se dão por trancados (`secure`); nenhum recebe recusa (`finished`). Não há função no Lua pra perguntar se a sessão está trancada | **Não há recusa.** Muda a FR-055 |
| B5 | PAM e `faillock` sem root | O serviço `login` de `/etc/pam.d` funciona como usuário (senha certa: 20 ms; errada: 1,7 a 2,3 s). Um arquivo do produto numa pasta própria (`configDirectory`) **falha**: o `include` procura `login` dentro da mesma pasta (`unable to open config for login`), com caminho relativo ou absoluto. O `faillock` **conta e trava sem root**: `/run/faillock/<usuário>` é do próprio usuário (criado no login). Mensagens que chegam: "The account is locked due to 3 failed logins." e "(10 minutes left to unlock)", depois o "Password:" de novo, que falha. `faillock --user $USER` roda sem sudo e dá a hora de cada erro | **Dá.** Serviço `login`; o tempo exato sai da hora do 3º erro + `unlock_time` do `faillock.conf` (padrão 600 s). A conta própria da FR-014 não é necessária |
| B6 | Que pedidos de "não apagar" o monitor vê | Um `IdleMonitor` criado na carga dispara no tempo. **Mudar `timeout` ou `enabled` em execução quebra o monitor** (nunca mais dispara); **recriar** (um `Loader` desligado e ligado) funciona (4 s e 2 s no tempo). `respectInhibitors: true` respeita o pedido do Wayland (`zwp_idle_inhibit`). **Não** respeita o `systemd-inhibit --what=idle`. Ninguém atende `org.freedesktop.ScreenSaver` sem o hypridle | Monitor recriado a cada mudança; os pedidos `idle` do logind lidos pela lista do logind; os do D-Bus ficam de fora na 0.1.0 (pergunta Q3) |
| B7 | Apagar e acender a tela | `hl.dsp.dpms({ action = "off" })` e `"on"` respondem `ok` e mudam o `dpmsStatus`. Com o shell parado, uma tecla **não** acende (padrão); com `misc:key_press_enables_dpms` e `misc:mouse_move_enables_dpms` verdadeiros, acende | **Dá:** o arquivo do produto liga as duas opções |
| B8 | Uma tampa falsa na VM | Um dispositivo `uinput` chamado "Lid Switch" com `SW_LID` ganha `ID_INPUT_SWITCH=1` e a marca `power-switch`; o logind diz "Watching system buttons … (Lid Switch)", muda `LidClosed` e escreve "Lid closed."/"Lid opened."; o Hyprland lista o "Lid Switch" e dispara os binds `switch:on:Lid Switch` e `switch:off:Lid Switch` | **Dá:** a lógica da tampa se prova na VM |
| B9 | Apagar a embutida dentro do compositor, sem o shell, trancada | Com o shell parado (`kill -STOP`) e a sessão trancada, um bind Lua de tampa apagou a `Virtual-1`; o workspace 1 foi pra outra tela; o bloqueio continuou. Ao abrir, **o mesmo seletor funde** (018 S1b): sem `disabled = false`, a tela continua apagada; com ele, volta, e `hl.dsp.workspace.move` devolve o workspace. A tela religada nasce coberta | **Dá**; o estado da tampa ao começar a sessão vem do ajudante da 018 (a verificar na frente C) |
| B10 | O logind suspende quando a última tela de fora sai com a tampa fechada? | Não dá pra provar: a saída `headless` não é um conector DRM, e o `Docked` do logind conta conectores. A tampa falsa fechada com a `headless` removida: o logind não viu mudança (`Docked` falso o tempo todo) | Lista do dono; o produto pede a suspensão se o sono não vier em 5 s (FR-043) |
| B11 | A VM suspende e acorda? | `systemctl suspend` entra em `deep` (S3), e o QMP `system_wakeup` acorda. **Mas a imagem não volta** (o `grim` trava, `drm_atomic_helper_wait_for_fences`), e o `s2idle` trava a VM inteira. O caminho do sinal funciona: com a sessão aberta, o `PrepareForSleep(true)` chega, o bloqueio confirma em 42 ms, o atraso solta e o kernel entra no sono 15 ms depois. Já trancada: solta 1 ms depois do sinal. Sem soltar, o logind espera os 5 s e dorme assim mesmo | **Dá a lógica e os tempos, por log.** "O primeiro quadro ao acordar" fica na lista do dono |
| B12 | A medida do sono e o comando | `/sys/power/suspend_stats/last_hw_sleep` **não existe** na VM (só aparece em plataformas que medem o `s2idle`). O `logind` dá `HandleLidSwitch`, `HandleLidSwitchDocked`, `HandleLidSwitchExternalPower`, `Docked` e `LidClosed` por D-Bus, sem ler arquivo. O systemd 262 tem `MemorySleepMode=` no `sleep.conf` | A medida só aparece se o arquivo existir; o comando é o drop-in `MemorySleepMode=deep` (D6) |
| B13 | Triângulos de entrada sem um quadro do desktop | Não sondado | A frente A prova; se não der, corte (a spec já prevê) |
| B14 | Pra onde vão as teclas com duas telas | O Hyprland dá o teclado a **uma** superfície de bloqueio e não muda com o ponteiro nem com cliques. Qual: a da tela em foco ao trancar, numa rodada; a da tela criada por último, na outra | As teclas vão pro estado do cartão por qualquer superfície (FR-060 se cumpre sem depender do Hyprland) |
| B15 | Saber do hypridle e de outro bloqueador | O hypridle aparece em três lugares: o processo, o nome `org.freedesktop.ScreenSaver` no bus da sessão, e um inibidor `delay` de `sleep` com `who=hypridle` na lista do logind. Bloqueadores conhecidos: processo (`hyprlock`, `swaylock`, `gtklock`, `waylock`) | Lista do logind + `pgrep -x` |
| B16 | O bind de tampa da pessoa e o `allow_session_lock_restore` dela | Não sondado; a técnica é a da 018 S1 (anotar `hl.bind` durante a leitura), provada lá | Frente C usa o embrulho da 018; `getoption` dá o valor efetivo da opção |

## A 0.56.2 (T003)

Rodada em 09.11.2026 pelo agente U56, na `t-bloqueio-56` (camada de `hypr-iso`: Hyprland 0.56.2-4, Quickshell 0.3.2-1, systemd
262.1, kernel 7.2.11), com `lab/017/sondagens` (branch `lab-017`), dentro da sessão `lab/perf`
`2026-11-09T151118-vm-t-bloqueio-56-017-frente-0-t003-sondagens-b2-b4-b6-b8-` (pass). Saídas em
`YoRHa-OS-private/central/bloqueio-017/frente-0/t003-056/` (`results.txt` e um `.txt` por sondagem).

| # | 0.56.2 | 0.57.0 (acima) | Igual? |
|---|---|---|---|
| B2, opção falsa | 6 subidas da sonda em 11 s, 11 linhas de erro fatal do protocolo; rajada a cada 250 ms: papel 3 (antes do `kill`), tela morta 37, nenhum quadro do desktop | laço de 4 subidas em 10 s, `invalid object 46`; nenhum quadro do desktop | Sim |
| B2b | `loginctl unlock-session` pelo TTY com o cliente morto: continua a tela morta do Hyprland, `LockedHint=no` | não faz nada | Sim |
| B2, opção verdadeira | a tela de bloqueio volta (`secure`) 2348 ms depois do `kill -9`, uma subida, nenhum erro; rajada: papel 34, tela morta 6, nenhum quadro do desktop | 2,1 s | Sim |
| B4 | opção falsa: o segundo morre com erro fatal, nas duas ordens; opção verdadeira: os dois ficam vivos e `secure` | o mesmo | Sim |
| B6 | o monitor da carga dispara em 5 s; mudar o tempo em execução (5→3) não dispara mais; recriado pelo `Loader` dispara em 4 s; o pedido do Wayland segura o monitor com `respectInhibitors` (0 disparos; o outro, 1); o `systemd-inhibit --what=idle` não segura (1 disparo) | o mesmo | Sim |
| B8 | o Hyprland lista o "Lid Switch"; `LidClosed` vira `true` e volta; os binds `switch:on` e `switch:off` disparam; o logind escreve "Lid closed."/"Lid opened."; com o inibidor `handle-lid-switch` a VM não suspende | o mesmo | Sim |
| Extra | `getoption -j misc:allow_session_lock_restore` responde `"bool": true` (o adaptador aceita `bool` e `int`); `hl.dsp.dpms({ action = "off", monitor = "Virtual-1" })` apaga só aquela tela | — | — |

Uma lição do lab, não do produto: soltar o inibidor `handle-lid-switch` com a tampa falsa fechada faz o logind suspender a VM. Os
roteiros abrem a tampa antes de soltar.

## Decisões

### R1. O bloqueio: `WlSessionLock`, com a opção de restaurar ligada
- **Decisão:** `Lock.qml` (serviço) e `LockScreen.qml` (as superfícies) usam o `WlSessionLock` do Quickshell. O
  `yorha-shell.lua` liga `misc:allow_session_lock_restore`. O shell lê o valor efetivo (`getoption`, pelo adaptador) antes de
  qualquer pedido de bloqueio; com ele falso, **nunca** tranca de novo ao subir (B2: morreria em laço) e diz no log e no dump.
- **Por quê:** é o único jeito de a tela voltar depois de uma queda sem o desktop aparecer (B2), e ele também evita que um
  segundo bloqueador derrube o outro (B4).
- **Alternativas:** deixar a opção falsa e só o TTY (a queda viraria sempre um TTY); um processo de bloqueio separado do shell
  (programa novo, contra a FR-001 e a FR-067).
- **O custo:** com a opção ligada, um segundo bloqueador toma o lugar do primeiro sem aviso do compositor (B4). O produto
  confere antes de trancar (R6). Q1: aceita pelo dono em 09.11.

### R2. O caminho do TTY: sem comando que destrave
- **Decisão (Q2, 09.11):** o produto não tem comando que destrave a sessão sem a senha. O dono rejeitou o `yorha unlock`
  proposto ("talvez abra uma brecha... melhor não fazer"). Com o shell no ar, `loginctl unlock-session` continua destravando
  (o shell ouve o `Unlock`). O README passa o caminho do TTY: (1) com a opção de restaurar ligada, o shell volta sozinho e a
  tela de bloqueio aparece de novo em uns 2 s; (2) se não, Ctrl+Alt+F2, logar, `yorha shell restart`, voltar pro terminal
  gráfico e digitar a senha na tela de bloqueio; (3) se o shell ainda não voltar, `loginctl terminate-session <id>` pelo TTY
  (as janelas abertas se perdem). Nunca destravar sem a senha.
- **O fato da sondagem:** B2b. `loginctl unlock-session` não faz nada com o cliente morto. A tela de queda do Hyprland mostra o
  comando de escape do próprio Hyprland (`hl.clear_crashed_lockscreen()`); ele existe e é do Hyprland. O produto não o
  embrulha, não o anuncia no README nem nas notas.
- **Alternativa recusada:** `yorha unlock` (um comando do produto que roda o escape do Hyprland, zera o `LockedHint` e apaga a
  marca). Recusado pelo dono.

### R3. Logind: `gdbus monitor`, `busctl` e `systemd-inhibit`
- **Decisão:** `Logind.qml` roda um `gdbus monitor --system --dest org.freedesktop.login1` (um `Process` com `SplitParser`), e
  reage a `Lock`, `Unlock` (desta sessão), `PrepareForSleep` e `LidClosed`. O atraso do sono é um filho `systemd-inhibit
  --what=sleep --mode=delay --who=YoRHa-Shell --why="Locking the screen" sleep infinity`, vivo enquanto Lock before suspend
  está ligado e a sessão aberta; morre quando o bloqueio confirma; volta no `PrepareForSleep(false)`. O `LockedHint` é
  escrito com `busctl call … SetLockedHint`. Lê `HandleLidSwitch*`, `Docked` e `LidClosed` com `busctl get-property`.
- **Por quê:** B3, B11, B12. São ferramentas do systemd e do glib2, já instaladas (FR-067).
- **Alternativa:** um módulo D-Bus em QML (o Quickshell 0.3.2 não expõe um cliente D-Bus genérico).

### R4. PAM: o serviço `login`
- **Decisão:** `PamContext { config: "login" }`, de `/etc/pam.d` (o mesmo que o hyprlock inclui). O tempo travado vem de
  `faillock --user $USER` (a hora do último erro da série) e do `unlock_time` e `deny` do `/etc/security/faillock.conf`
  (padrões 600 e 3 quando comentados); a mensagem do PAM ("locked due to …", "(N minutes left …)") liga o estado travado.
- **Por quê:** B5. Um arquivo do produto numa pasta própria não consegue incluir o do sistema; escrever em `/etc/pam.d` pediria
  root e foge do princípio II.
- **Alternativa:** `system-auth` (perde o `pam_nologin` e o que a distribuição põe no `login`).

### R5. O tempo sem uso: monitores recriados e a lista do logind
- **Decisão:** `Idle.qml` cria um `IdleMonitor` por limite (aviso, bloquear, apagar, suspender) dentro de `Loader`s, e recria
  todos quando uma linha muda ou um pedido de não apagar começa ou acaba (FR-032). `respectInhibitors: true` cobre o Wayland.
  Os inibidores `idle` em modo `block` da lista do logind (o `Session.qml` já lê `ListInhibitors`) seguram as quatro coisas.
- **Por quê:** B6.
- **Limite:** os pedidos por `org.freedesktop.ScreenSaver` (navegadores sem o pedido do Wayland) não são vistos na 0.1.0; as
  notas da release dizem, e o vídeo no navegador vai pra lista do dono (Q3, aceita em 09.11). Atender esse nome é trabalho de
  outra spec.

### R6. Outro bloqueador: o produto confere antes, porque o Hyprland não recusa
- **Decisão:** antes de trancar, o shell confere (a) o próprio estado, (b) um bloqueador conhecido vivo (`pgrep -x hyprlock
  swaylock gtklock waylock`) e (c) o `LockedHint` verdadeiro sem ter sido ele. Com qualquer um, fica em `heldByOther`: não
  mostra nada, não tenta, escreve no log, e solta o atraso do sono (FR-056). Volta a valer quando o outro some.
- **Por quê:** B4: não há recusa; com a opção falsa, quem chega depois morre.
- **Limite:** dois pedidos no mesmo instante (o produto e outro bloqueador iniciado depois da conferência) ficam com o último,
  e só uma tela aparece (B4, opção verdadeira). As notas dizem.

### R7. Apagar a tela e acordar sem o shell
- **Decisão:** `screenPower` no adaptador (`hl.dsp.dpms`). O `yorha-shell.lua` liga `misc:key_press_enables_dpms` e
  `misc:mouse_move_enables_dpms` (o arquivo da pessoa ainda vence, D2). O shell acende ao subir o que ele apagou.
- **Por quê:** B7.

### R8. A tampa no compositor, dentro do `yorha-displays.lua` da 018
- **Decisão:** a tampa vira uma parte do lado de lá da 018 (`YORHA_DISPLAYS.lid`), com binds `switch:on:Lid Switch` e
  `switch:off:Lid Switch` registrados depois da leitura (como as regras da 018), só se a config da pessoa não tem bind de
  tampa (o embrulho da 018 anota `hl.bind`). Fechar com outra tela ligada: `hl.monitor({ output = <embutida>, disabled = true })`
  sem gravar no estado e sem contar como mudança de conjunto, e os workspaces vão pra outra tela. Abrir: `disabled = false`
  (B9: o seletor funde) e a restauração do conjunto, que devolve os workspaces. Sem outra tela: nada; o logind suspende.
- **Por quê:** B8, B9; a garantia sem shell (FR-042) só cabe no compositor, e o arquivo de telas é da 018.
- **Dependência:** a frente C só começa com a 018 na `main`. A API nova entra no contrato da 018 por emenda (Q4, aceita em
  09.11).

### R9. Dormir de verdade
- **Decisão:** o card de Lid closed lê `/sys/power/mem_sleep` e oferece, com `[s2idle] deep`, o comando
  `sudo mkdir -p /etc/systemd/sleep.conf.d && printf '[Sleep]\nMemorySleepMode=deep\n' | sudo tee /etc/systemd/sleep.conf.d/10-deep.conf`.
  A medida do último sono só aparece se `/sys/power/suspend_stats/last_hw_sleep` existir (B12); sem ele, o card não mede, e as
  notas dizem. O "não dormiu" (FR-052) usa `suspend_stats/success`: a tampa ficou fechada sem outra tela e o número não subiu.
- **Por quê:** B11, B12, D6.

### R10. Suspender no lab
- **Decisão:** a `check-017` suspende a VM de verdade (`deep`) e acorda pelo QMP, só pra provar a ordem dos eventos e os tempos
  pelo log (B11). As capturas depois de acordar não existem na VM; o "primeiro quadro" fica na lista do dono. O `s2idle` nunca
  roda no lab (trava a VM).
