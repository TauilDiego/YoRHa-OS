# TESTES-DO-DONO: spec 017

O que só se prova no hardware do dono, por entrega (D11). Cada item é marcado por ele; nenhum se diz pronto sem ele
(SC-012). A junção (T045) junta as listas das três entregas.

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

## Notas da release (rascunho pra junção, T045)

- **A tampa precisa da linha do YoRHa-Shell no `hyprland.lua`** (o lado de lá da DISPLAYS). Sem ela, a tampa segue só o
  logind, e Power › Lid closed diz a regra do sistema.
- **O YoRHa-Shell nunca muda o modo de sono nem o `logind.conf`.** Lid closed mostra o que o sistema faz; com "Lock only" ou
  "Nothing", avisa que a máquina fica acordada com a tampa fechada.
- **"Não chegou ao sono do hardware" (FR-051) não entra na 0.1.0:** a medida (`last_hw_sleep`) não existe na VM e não foi
  provada confiável (B12). O card só mostra a última medida onde o kernel a dá.
