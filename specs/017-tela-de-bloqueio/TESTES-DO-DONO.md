# TESTES-DO-DONO: spec 017

O que só se prova no hardware do dono, por entrega (D11). Cada item é marcado por ele; nenhum se diz pronto sem ele
(SC-012). A junção (T045) junta as listas das três entregas.

## Entrega B: tempo sem uso e sono (T033)

Antes: o atalho já trocado pra `loginctl lock-session` (entrega A). Nada a configurar: os tempos padrão valem (Screen off
after 5 min, Lock after 5 min, Suspend after 15 min com bateria, Lock before suspend ligado).

- [ ] **POWER › Suspend e acordar já trancado.** Pelo menu de pausa, POWER › Suspend; acordar com uma tecla ou abrindo a
  tampa. O primeiro quadro tem que ser a tela de bloqueio, nunca o desktop, nem por um instante. A VM não mostra a imagem
  depois de acordar (research B11), então só o notebook prova. Repetir umas 3 vezes, e uma vez com `systemctl suspend` num
  terminal.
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

## Notas da release (rascunho pra junção, T045)

- **Pedidos pra tela não apagar (Q3):** valem os do Wayland (o `zwp_idle_inhibit`, que os players e a maioria dos
  navegadores usam no Wayland) e os do logind (`systemd-inhibit --what=idle`). Os pedidos só por D-Bus
  (`org.freedesktop.ScreenSaver`) não são vistos na 0.1.0: um programa que só pede assim não segura o tempo sem uso.
