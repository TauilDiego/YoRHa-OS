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

## Notas da release (rascunho pra junção, T045)

- **Outro bloqueador:** o YoRHa-Shell confere antes de trancar (um `hyprlock`, `swaylock`, `gtklock` ou `waylock` vivo, ou
  o `LockedHint` da sessão ligado por outro) e não tranca por cima. Se outro bloqueador for aberto no mesmo instante que o
  do YoRHa-Shell, fica o último, e só uma tela aparece (o Hyprland não recusa o segundo).
- **Queda com a sessão trancada:** nenhum comando destrava sem a senha. O caminho do TTY está no README ("A tela de
  bloqueio"): a volta sozinha em uns 2 s; senão `yorha shell restart` e a senha; senão encerrar a sessão.
