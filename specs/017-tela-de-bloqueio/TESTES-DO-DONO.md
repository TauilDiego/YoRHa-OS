# TESTES-DO-DONO: spec 017

O que só se prova no hardware do dono, por entrega (D11). Cada item é marcado por ele; nenhum se diz pronto sem ele
(SC-012). A junção (T045) junta as listas das três entregas.

## Entrega A: o bloqueio e a senha (T024)

Antes, no `~/.config/hypr/hyprland.lua` (o produto não edita a sua config, D13): trocar o `hyprlock` das duas linhas
(SUPER+L e a tecla de energia) por `loginctl lock-session`, por exemplo
`hl.bind("SUPER + L", hl.dsp.exec_cmd("loginctl lock-session"))`. Pra ter os triângulos do menu no SUPER+L, use
`yorha ipc lock lock menu` no lugar. Depois, conferir que nenhum `hyprlock` ficou rodando (`pgrep -x hyprlock` vazio): o
YoRHa-Shell não tranca por cima de outro bloqueador.

- [ ] **O atalho tranca.** SUPER+L (agora `loginctl lock-session`) tranca com o corte: o papel no primeiro quadro, os
  painéis subindo. POWER › Lock tranca com os triângulos do menu. Nos dois, nada do desktop aparece depois. *(O
  `loginctl lock-session` só chega no shell com a entrega B, que ouve o logind.)*
- [ ] **A senha da sua conta destrava.** Digitar a sua senha (um quadrado por caractere), Enter: o anel gira, e os
  triângulos devolvem as janelas, o workspace e o foco como estavam.
- [ ] **O faillock do seu sistema.** Errar 3 vezes: a cada erro, as faixas de interferência, o som de erro e
  "Authentication failed."; no terceiro, "Too many failed attempts. Try again in m:ss." contando (no Arch, 10 min). Durante
  a trava, digitar não faz nada nem toca som. Depois do tempo, a senha certa destrava. *(Pra não esperar 10 min: num TTY,
  `faillock --user $USER --reset` destrava, e a tela volta a aceitar a senha em até 5 s.)*
- [ ] **O Caps Lock físico.** Com o Caps Lock ligado, o cartão diz "Caps Lock is on." (pelo LED do teclado, e ao digitar
  uma letra); desligando, some.
- [ ] **Notebook 1,25 + Dell 1.** Com o foco no Dell, trancar: o cartão fica no Dell, o notebook mostra só o papel, o
  relógio e a marca. Levar o ponteiro pro notebook e clicar: o cartão não muda de tela, e o que você digita continua
  chegando nele. Cada tela no tamanho do jogo pela altura dela, as linhas finas nítidas nas duas. Desplugar o Dell com a
  tela trancada e alguns caracteres digitados: o cartão passa pro notebook com os quadrados; plugar de novo: ele fica no
  notebook.
- [ ] **Olhar contra o protótipo.** A tela trancada, a senha errada, a conferência e as duas telas, de perto, contra o
  protótipo de 03.11 (direção A). Anotar o que destoar.
- [ ] **A queda (opcional).** Com a tela trancada, num TTY: `pkill -9 -x qs`; voltar pra sessão: a tela de queda do
  Hyprland por uns 2 s e a tela de bloqueio de volta pedindo a senha, nunca o desktop.

## Entrega B: tempo sem uso e sono (T033)

Antes: o atalho já trocado pra `loginctl lock-session` (entrega A). Nada a configurar: os tempos padrão valem (Screen off
after 5 min, Lock after 5 min, Suspend after 15 min com bateria, Lock before suspend ligado).

- [ ] **POWER › Suspend e acordar já trancado.** Pelo menu de pausa, POWER › Suspend; acordar com uma tecla ou abrindo a
  tampa. O primeiro quadro tem que ser a tela de bloqueio, nunca o desktop, nem por um instante. A VM não mostra a imagem
  depois de acordar (research B11), então só o notebook prova. Repetir umas 3 vezes, e uma vez com `systemctl suspend` num
  terminal.
- [ ] **As teclas depois de acordar (FR-078).** Com a tela trancada (SUPER+L), fechar a tampa, esperar uns 10 s, abrir e
  digitar a senha, sem mexer o mouse antes: os quadrados aparecem e a senha destrava. Repetir 3 vezes, e uma vez com o Lock
  before suspend trancando sozinho (fechar a tampa com a sessão aberta). No `shell.log`, cada volta tem uma linha "the keys
  taken back". *(Antes da FR-078, a NVIDIA trocava de VT a cada suspensão e as teclas paravam de chegar.)*
- [ ] **O vídeo no navegador.** Um vídeo tocando em tela cheia no navegador por mais de 5 min: a tela não pode escurecer,
  trancar nem apagar. Se escurecer, o navegador só pede por D-Bus (`org.freedesktop.ScreenSaver`), que a 0.1.0 não atende
  (Q3, nota da release abaixo); vale anotar qual navegador. Repetir com o `mpv`.
- [ ] **O padrão de Suspend after com a bateria de verdade.** Numa instalação nova (ou com
  `firstRun.power.suspendAfter` apagado do `~/.local/state/yorha-shell/settings.json`), SYSTEM › Power mostra Suspend after
  em 15 min; na VM, sem bateria, é Never.
- [ ] **Os tempos na sensação.** Deixar parado: aos 4:50 a tela escurece e a faixa conta "Locking in 10 s."; mexer o mouse
  tira o véu na hora, e a tecla apertada chega no programa. Sem mexer: aos 5 min tranca com o corte e a tela apaga logo
  depois; uma tecla acende. Aos 15 min (com bateria), suspende já trancado. Dizer se algum tempo ou o escurecimento
  incomoda.
- [ ] **O véu nas duas telas.** Com o Dell ligado, o véu e a faixa aparecem nas duas, e somem juntos.

## Entrega C: a tampa e o sono profundo (T041)

**Do dono, não feitos.** A VM provou a lógica com uma tampa falsa (`lab/check-017 --only tampa,deep`); o que fica aqui é o
que só o notebook mostra. A tampa só funciona com a linha do YoRHa-Shell no topo do `hyprland.lua` (o lado de lá da
DISPLAYS, 018), e com o logind no padrão do Arch (`HandleLidSwitch=suspend`, `HandleLidSwitchDocked=ignore`, como na sua
máquina em 06.11).

- [ ] **O nome do seu switch de tampa.** Com a sessão aberta: `yorha ipc lid dump` mostra `compositor.device` (o nome que o
  Hyprland dá ao switch; o produto procura um switch com "lid" no nome e, sem achar, usa "Lid Switch") e
  `compositor.hasLid: true`. Anotar o nome. Se `hasLid` vier falso, `hyprctl devices -j | jq .switches` diz o nome
  verdadeiro (é o que precisamos saber).
- [ ] **Seu bind de tampa.** Se o seu `hyprland.lua` ainda tem um `hl.bind("switch:…Lid…", …)` (de antes do YoRHa-Shell), o
  produto não mexe na tampa e a linha Power › Lid closed diz "Your config handles the lid." (FR-048). Pra testar os itens
  abaixo, comente esse bind e dê reload. `yorha ipc lid dump` mostra `personBind`.
- [ ] **Fechar com o Dell.** Com o Dell ligado: fechar a tampa apaga só o eDP-1, as janelas e workspaces dele vão pro Dell,
  nada suspende. Abrir: o eDP-1 volta em 2560x1600@240, escala 1,25, no lugar do arranjo, com os workspaces que eram dele, e
  o ponteiro e o foco onde estavam. Nada muda no arranjo salvo da DISPLAYS.
- [ ] **Fechar sem o Dell.** Sem tela de fora: fechar a tampa tranca a tela (com Lock before suspend ligado, entrega B) e o
  notebook suspende pela regra do sistema. Abrir: a tela de bloqueio pede a senha, nunca o desktop.
- [ ] **Desplugar o Dell com a tampa fechada.** Tampa fechada com o Dell: desplugar o cabo. O eDP-1 **não** acende (nem um
  quadro), e o notebook tranca e dorme. Se o logind não suspender sozinho (ele pode se achar "docked"), o YoRHa-Shell pede a
  suspensão 5 s depois (FR-043): o `journalctl -b | grep -E "Lid closed|suspend now"` mostra o intervalo, e o
  `~/.local/state/yorha-shell/` ou o log do shell tem "asking logind to suspend".
- [ ] **Ligar e logar com a tampa fechada.** Com o Dell e a tampa fechada: ligar e logar. O eDP-1 fica apagado desde o
  começo (FR-045). Sem o Dell, com a tampa fechada: o normal do sistema (o notebook dorme ou fica na tela de login).
- [ ] **O Dell espelhando o notebook (se você usar).** Espelhar na DISPLAYS, fechar a tampa: o Dell vira tela própria; abrir:
  volta a espelhar.
- [ ] **A tampa com a sessão trancada e o cartão no notebook.** Trancar com o foco no notebook, digitar 2 ou 3 caracteres,
  fechar a tampa com o Dell: o cartão passa pro Dell com os quadrados (US6.7).
- [ ] **"Não dormiu".** Com a tampa fechada e sem o Dell, segure o sono num terminal antes de fechar
  (`systemd-inhibit --what=sleep --mode=block --who=teste sleep 60`), feche a tampa por uns 15 s e abra: uma transmissão diz
  "The computer didn't sleep: teste held it." (FR-052).
- [ ] **O sono profundo (só com o seu OK, D6).** Power › Lid closed: o card diz SLEEP MODE s2idle (light) e avisa que a
  máquina pode dormir mais fundo (`[s2idle] deep`). Enter copia o comando (o card diz "Command copied…"); o YoRHa-Shell
  nunca roda nada. Se quiser testar: colar num terminal, rodar, **reiniciar**, e conferir `cat /sys/power/mem_sleep` com
  `[deep]`. Depois:
  - fechar a tampa sem o Dell por uns minutos e abrir: a NVIDIA acorda? A imagem volta nas duas telas? O som, o Wi-Fi e o
    teclado voltam? (O risco da NVIDIA no `deep` não está provado; é este teste que prova.)
  - a mochila: fechar a tampa, guardar o notebook por meia hora, e ver se sai frio e com quase a mesma bateria.
  - se algo der errado: `sudo rm /etc/systemd/sleep.conf.d/10-deep.conf` e reiniciar desfaz.
- [ ] **A medida do último sono.** Se `/sys/power/suspend_stats/last_hw_sleep` existir na sua máquina (`cat` dele depois de
  dormir), o card de Lid closed mostra LAST SLEEP. Anotar se existe e o valor depois de uma noite fechada (é o que decide se o
  produto pode avisar "não chegou ao sono do hardware", FR-051).

## Depois de acordar (fix-bloqueio-acordar, 11.11)

Em modo seguro (o sshd ligado, pra entrar pelo celular, e um teclado USB à mão; eu lendo o log ao vivo). A versão com o
vigia instalada.

- [ ] **3 suspensões com o vigia.** Trancar e suspender (POWER › Suspend, fechar a tampa, ou `systemctl suspend`), 3 vezes.
  A cada volta: a tela de bloqueio desenhada, nunca preta nem o desktop, e a sua senha destrava. Depois, no `shell.log`
  (`grep -a "lock:" ~/.local/state/yorha-shell/shell.log | tail -20`):
  - `lock: every lock surface drew after the wake (N ms)` e `lock: 2 s after the wake: eDP-1 N frame(s), first at N ms;
    N key(s) reached the card`: o primeiro quadro de cada tela;
  - se aparecer `making the lock views again` ou `wake guard (last shell): … restarting it`, o vigia agiu: anotar e me
    mandar o log (a tela ficou preta e voltou sozinha em uns 4 a 8 s, com a tela de bloqueio pedindo a senha de novo).
- [ ] **A tela apagada antes de suspender.** Trancar e deixar parado até a tela apagar (Screen off after) e o notebook
  suspender sozinho (Suspend after). Acordar: a tela acende sozinha na tela de bloqueio, e o `shell.log` tem
  `idle: on ["eDP-1"] (wake)`. Depois de acordar, deixar apagar de novo e mexer no touchpad: a tela acende.
- [ ] **A dica sem teclado.** Depois de uma volta, não tocar em nada por 1 min: o rodapé diz "No keyboard input?
  Ctrl+Alt+F3 → yorha shell restart". A primeira tecla tira a dica.

## Never sleep (017-sem-suspensao, emenda de 12.11)

**Só no modo seguro** (a regra de 11.11 pra tranca, suspensão e entrada): antes, eu leio o `pacman.log` da sua máquina e
confirmo que nada do sistema mudou desde o último teste; o sshd ligado pra entrar pelo celular, um teclado USB à mão, e eu
lendo o `shell.log` ao vivo. Sem o Dell. A versão com o Never sleep instalada pelo `yorha update`.

- [ ] **A tampa fechada 1 min sem dormir (na tomada).** Na tomada. Num terminal: `cat /sys/power/suspend_stats/success` e anotar o número. SYSTEM ›
  Power › Never sleep: On. Conferir que Suspend after ficou esmaecida em "Never" e que Lid closed diz "Lock only (on AC)".
  `systemd-inhibit --list | grep YoRHa` mostra `handle-lid-switch` em `block`. Deixar um `ping 1.1.1.1` rodando num
  terminal. Fechar a tampa, esperar 1 min, abrir: a tela de bloqueio já está lá (nunca o desktop) e a sua senha destrava. O
  `ping` não tem buraco de 1 min, e o número do `suspend_stats/success` **não mudou**. No `shell.log`: `lid: closed with Never
  sleep on: locking, built-in off, no sleep`.
- [ ] **Desligar devolve o normal.** Never sleep: Off. Suspend after volta ao valor de antes (15 min), o inibidor sumiu do
  `systemd-inhibit --list`, e fechar a tampa por uns 15 s suspende como sempre (o `suspend_stats/success` sobe 1), acordando
  trancado.
- [ ] **(Opcional) O Suspend do menu com o modo ligado.** Never sleep: On, POWER › Suspend: suspende e volta trancado.

## Never sleep seguro (017-never-sleep-seguro, FR-090, 12.11)

No modo seguro, como o Never sleep. A versão com a FR-090 instalada pelo `yorha update`. Never sleep: On nos três.

- [ ] **Na bateria, a tampa suspende.** Tirar da tomada. Lid closed diz "Suspend (on battery)" e o `systemd-inhibit --list |
  grep YoRHa` **não** mostra `handle-lid-switch`. Anotar o `cat /sys/power/suspend_stats/success`, fechar a tampa 1 min,
  abrir: o número **subiu 1**, e a tela de bloqueio pede a senha.
- [ ] **Na tomada, não.** Pôr na tomada. Lid closed diz "Lock only (on AC)". Fechar 1 min e abrir: o número **não mudou**.
- [ ] **Tirar da tomada com a tampa fechada.** Na tomada, fechar a tampa, esperar uns 10 s e tirar o cabo: a máquina dorme em
  poucos segundos (o LED/ventoinha). Abrir: o número **subiu 1**. No `shell.log`: `battery: on battery` e, se o logind não
  dormiu antes, `asking logind to suspend`.
- [ ] **(Só ler) Os sensores.** `yorha ipc lid dump | jq .thermal` com a tampa aberta mostra `watching: false`; os limites
  aparecem na leitura com a tampa fechada (no `shell.log`, `thermal: watching`). Nada pra provocar: não esquentar a máquina de
  propósito.

## O estado da tampa (fix-tampa-estado, 12.11)

No modo seguro, como o Never sleep. A versão com a FR-089 instalada pelo `yorha update`.

- [ ] **Depois de abrir, nada age sozinho.** Never sleep: Off. Fechar a tampa, deixar suspender, abrir e destravar. Usar a
  máquina por uns 2 min: nada suspende. `cat $XDG_RUNTIME_DIR/yorha-shell/lid.json` diz `"closed":false` e
  `busctl get-property org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager LidClosed` diz
  `b false`. Se o `lid.json` disser `"last":{… "why":"logind"}`, o "abriu" se perdeu na troca de VT e o produto corrigiu
  sozinho (anotar).
- [ ] **O mesmo com Never sleep.** Never sleep: On. Fechar, esperar uns 30 s, abrir, destravar e usar por 2 min: não
  tranca de novo e a tela não apaga. No `shell.log`, nenhum `lid: closed with Never sleep on` depois do destrave.
- [ ] **A linha de discordância.** `grep -a "following logind" ~/.local/state/yorha-shell/shell.log`: se aparecer, me
  mandar (é a prova de que a memória do compositor errou e o shell seguiu o logind).

## Notas da release (rascunho pra junção, T045)

### Entrega A

- **Outro bloqueador:** o YoRHa-Shell confere antes de trancar (um `hyprlock`, `swaylock`, `gtklock` ou `waylock` vivo, ou
  o `LockedHint` da sessão ligado por outro) e não tranca por cima. Se outro bloqueador for aberto no mesmo instante que o
  do YoRHa-Shell, fica o último, e só uma tela aparece (o Hyprland não recusa o segundo).
- **Queda com a sessão trancada:** nenhum comando destrava sem a senha. O caminho do TTY está no README ("A tela de
  bloqueio"): a volta sozinha em uns 2 s; senão `yorha shell restart` e a senha; senão encerrar a sessão.

### Entrega B

- **Pedidos pra tela não apagar (Q3):** valem os do Wayland (o `zwp_idle_inhibit`, que os players e a maioria dos
  navegadores usam no Wayland) e os do logind (`systemd-inhibit --what=idle`). Os pedidos só por D-Bus
  (`org.freedesktop.ScreenSaver`) não são vistos na 0.1.0: um programa que só pede assim não segura o tempo sem uso.

### Entrega C

- **A tampa precisa da linha do YoRHa-Shell no `hyprland.lua`** (o lado de lá da DISPLAYS). Sem ela, a tampa segue só o
  logind, e Power › Lid closed diz a regra do sistema.
- **O YoRHa-Shell nunca muda o modo de sono nem o `logind.conf`.** Lid closed mostra o que o sistema faz; com "Lock only" ou
  "Nothing", avisa que a máquina fica acordada com a tampa fechada.
- **"Não chegou ao sono do hardware" (FR-051) não entra na 0.1.0:** a medida (`last_hw_sleep`) não existe na VM e não foi
  provada confiável (B12). O card só mostra a última medida onde o kernel a dá.

### Never sleep (emenda de 12.11)

- **Never sleep** deixa a máquina acordada com a tampa fechada (tranca e apaga a tela). Ele usa o inibidor de tampa do logind
  (`handle-lid-switch`), o mesmo do GNOME e do KDE, e não edita o `logind.conf`. Com o shell fora do ar (um reinício, uma
  queda), vale a regra do sistema por esses segundos: a máquina pode suspender, e volta trancada. A bateria crítica e o
  Suspend do menu continuam suspendendo.
- **Só na tomada** (FR-090): na bateria, fechar a tampa suspende como com o modo desligado, e tirar da tomada com a tampa
  fechada suspende em segundos. Com a tampa fechada, a temperatura é lida a cada 15 s: passou do limite (o menor entre 90 °C e
  10 °C abaixo do trip `hot`/`critical` de cada sensor), a máquina suspende, mesmo na tomada, e uma transmissão diz por quê.
  Na tomada, numa mochila e ainda fria, ela fica acordada até esquentar: guarde com Never sleep desligado.

### O estado da tampa (emenda de 12.11)

- **A tampa é a do logind.** Corrigido: depois de uma suspensão com a NVIDIA (que troca de VT), a tampa aberta podia ficar
  "fechada" pro produto, que então pedia a suspensão com a máquina em uso, ou trancava a cada destrave com Never sleep. Agora
  vale o que o logind lê do switch, e o lado do compositor confere com ele.

## O teclado sempre na senha (fix-foco-senha, FR-091 da 017 e FR-043 da 011, 15.11)

A versão com a correção instalada pelo `yorha update` (o tema de login vem junto). Com o notebook e o Dell ligados. O login,
num logout; o bloqueio, no modo seguro, como o Never sleep (um TTY à mão: Ctrl+Alt+F3 e `yorha shell restart`).

- [ ] **O login com duas telas, sem clique.** Fazer logout. Assim que a tela de login aparecer, sem tocar no mouse: o campo
  da senha já está escuro (com o foco) e cada tecla vira um quadrado nele. Digitar a senha e Enter: entra. (Antes, na VM com
  duas telas como as suas, o campo ficava claro e as teclas iam pra tela do Dell, sem aparecer.)
- [ ] **O login com cliques no Dell.** Logout de novo. Clicar no Dell, deixar o ponteiro lá e digitar: os quadrados aparecem
  no campo do notebook. Clicar no papel, no relógio, na lista e em Session do notebook e digitar de novo: sempre no campo.
  Reboot e Esc: o campo segue com o teclado. Uma senha errada e digitar: os quadrados aparecem sem clique.
- [ ] **O bloqueio com o ponteiro no Dell.** SUPER+L com o foco no notebook. Levar o ponteiro pro Dell, clicar lá e digitar:
  os quadrados aparecem no cartão do notebook. Uma senha errada, digitar de novo sem clique, e a certa: destrava.
- [ ] **(Só ler) O log.** `journalctl -b -t sddm-greeter-qt6 | grep yorha-login` mostra, quando o login teve que pegar o
  teclado de volta, `focus asked back for the window` ou `focus back to the field`; o `shell.log`, `the keys taken back`.
