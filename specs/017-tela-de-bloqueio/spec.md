# Feature Specification: bloqueio, tempo sem uso e tampa

**Feature Branch**: `017-tela-de-bloqueio` (hoje sai da `main` antiga, 070ea6c; o plano parte da `019-sistema-real`)

**Created**: 2026-11-02 · **Revisada**: 2026-11-06 · **Emenda**: 2026-11-12 (Never sleep, FR-079 a FR-088; o estado da tampa, FR-089; Never sleep seguro, FR-090) · 2026-11-15 (o teclado sempre na senha, FR-091)

**Status**: Rascunho 2, com as decisões do dono de 09.11 (D11 a D14). O dono respondeu as perguntas Q1 a Q4 do `plan.md` em
09.11 (D14). As sondagens de 09.11 mudaram FR-014, FR-019 a FR-021, FR-031 e FR-055: a FR-021 já está reescrita aqui (Q2); a
nova redação das outras está em `plan.md`, "As contradições, resolvidas", e entra aqui na junção (T043).

**Input**: A fase U5 do `PLAN.md` (a tela de bloqueio) e a etapa 3 da 019 (Power › Screen off after, Suspend after e Lid closed),
juntas numa spec só, porque as três coisas se tocam: bloquear antes de suspender, a tampa que suspende, o tempo sem uso que
bloqueia. As decisões do dono de 03.11 (o protótipo) e as de 06.11 estão em "Decisões do dono".

**Protótipo**: https://claude.ai/artifact/DZEoAAiCiWx6Xhg2dgvWTg, versão 1794019039-bfe0. Os padrões são as escolhas do dono de
03.11; o cartão fica na tela que tinha o foco.

**Por que importa**: hoje POWER › Lock chama `loginctl lock-session`, e ninguém atende: o bloqueio finge. E a queixa do dono no
sistema atual: bloquear e fechar a tampa deixa o notebook quente na mochila. Esta spec pede um bloqueio de verdade e uma
máquina que dorme de verdade.

## Pro dono decidir

**P1. A lista de hardware entra na mesma rodada da 018?** *(Superada em 09.11: ver D11.)* Muito do que importa aqui só se prova no notebook: a tampa, dormir de
verdade, a bateria, a NVIDIA acordando, o Dell (tabela em "Como cada coisa se prova"). **Recomendo:** a mesma resposta da
018 P1. Antes de publicar, você instala um candidato a release do lado do Serpantinum (o caminho seguro, por decisão sua,
princípio I) e roda as duas listas. A 0.1.0 só sai com elas marcadas.

**P2. Quais alternativas do protótipo viram opção no SYSTEM?** *(Respondida em 09.11: sim, D12.)* A regra é "alternativas viram opções trocadas na hora". Só que a
0.1.0 espera tudo, e cada opção é trabalho e teste. **Recomendo:** na 0.1.0, só Lock clock (grande, pequeno, nenhum, como no
login) e Lock information (recomendado, mínimo, nenhuma). As outras (direções B e C, entrada, saída, senha errada, aviso)
ficam fixas nas suas escolhas e voltam depois, se você quiser. O véu ao digitar não entra nem como opção.

### Padrões que escolhi, sem perguntar

Cada um está num requisito. Diga se algum estiver errado.

- **Os textos**, em inglês como o login: "LOCKED -Session" no cabeçalho, "SESSION LOCKED" sob o nome (FR-010).
- **Os tempos** (padrão do coordenador): Screen off after 5 min, Lock after 5 min, Suspend after 15 min, e Never numa máquina
  sem bateria interna (FR-030).
- **Os triângulos de entrada** valem só pro bloqueio que a pessoa pede pelo menu do produto. Um `loginctl lock-session` pode vir
  de qualquer programa, então entra com o corte, como o tempo sem uso e o suspender (FR-005).
- **Lid closed vira uma linha de leitura.** As três escolhas de hoje (Suspend, Lock, Do nothing) eram dados de exemplo. Com a
  regra do dono, não sobra o que escolher: a linha diz o que fechar a tampa faz agora e o modo de sono (FR-046).
- **O arquivo do sistema vence.** Se o `logind.conf` da pessoa manda outra coisa na tampa (`ignore`, `lock`, ou suspender mesmo
  com outra tela), vale o dela, e a linha diz. Com `lock` ou `ignore` sem outra tela, a linha avisa que a máquina fica acordada
  (FR-047). É a D2 da 019 aplicada a um arquivo de sistema.
- **"Outra tela" quer dizer outra tela ligada.** Um monitor conectado e desligado na aba DISPLAYS não conta (FR-041).
- **Se o sistema não suspender** quando a última tela de fora sai com a tampa fechada, o produto pede a suspensão, desde que a
  regra do sistema pra tampa seja suspender (FR-043).
- **O produto só atrasa o sono, nunca segura.** Se o bloqueio não confirmar em 5 s, a máquina dorme assim mesmo (FR-037).
- **Quem pede o bloqueio primeiro fica com ele.** Com outro bloqueador na mesma sessão, o segundo é recusado pelo compositor, e o
  produto não briga (FR-055).
- **A volta depois de uma queda:** o arquivo do produto liga `misc:allow_session_lock_restore` do Hyprland, e o shell bloqueia de
  novo ao subir. Se ele não voltar, o caminho do TTY traz a tela de volta (`yorha shell restart`) ou encerra a sessão; nada
  destrava sem a senha (FR-018 a FR-021).
- **Tentativas travadas:** vale o `faillock` do sistema. Se a sondagem B5 mostrar que ele não pega um bloqueio sem root, o shell
  conta com os mesmos números do `faillock.conf` (FR-014).
- **O cartão não volta sozinho.** Ele vai pra outra tela quando a dele sai e fica lá quando ela volta (FR-062).
- **O aviso antes do bloqueio por tempo** só aparece com a tela acesa. Com a tela já apagada, ninguém veria (FR-033).

### Contradições achadas

Nenhuma com a constituição. Com a 018, a 019 e o que existe:

1. **018 FR-049, US5 cenário 7 e SC-006** mandam acender a embutida quando nenhuma tela sobraria. Com a tampa fechada, isso vai
   contra a regra do dono: a última tela de fora saiu, então a máquina bloqueia e suspende, com a embutida apagada. A FR-044 abre
   a exceção "tampa fechada". As notas vão na 018 na junção.
2. **019 FR-044** diz que tudo passa pelo shell, no adaptador. Apagar a embutida ao fechar a tampa tem que funcionar com o shell
   fora do ar, então roda dentro do compositor. É a mesma exceção da 018 FR-061 (FR-070).
3. **019 FR-004** diz que a linha apagada é "só pro que falta na máquina". Com o hypridle rodando, nada falta: outra ferramenta já
   faz o serviço. A FR-054 usa o mesmo visual, com outro tipo de motivo.
4. **019 FR-002 e FR-005** (uma linha `sys.*` mostra só o valor do sistema, e o card só NOW): Screen off after, Lock after e
   Suspend after não são do sistema, são do produto, com padrão. Ficam como linhas comuns do `Settings`, com DEFAULT no card.
   Lid closed é `sys.power.lid`.
5. **018 FR-031** só aplica o arranjo no Apply, no reload, no login e na troca de conjunto. Abrir a tampa é mais um momento: a
   embutida volta ao arranjo do conjunto (018 FR-043 já previa).
6. **Plano da 019, etapa 3:** a ordem era Profile, depois Screen off e Suspend, Night light, e só então Lid. Esta spec leva as três
   linhas juntas e na frente de Night light. Power › Profile continua na conversa da 019.
7. **Princípio IV** (evidência da VM) e esta spec: a VM não tem tampa, bateria nem sono de verdade. Mesma saída da 018 e da 019: a
   lógica se prova na VM, com fixture onde precisa, e o resto fica na lista do dono, sem se dizer pronto sem ele (SC-012).

## Revisões de specs anteriores

- **019, tabela das 31 opções:** Screen off after, Suspend after e Lid closed ficam definidas aqui. Entram 4 linhas novas em Power
  (Lock after, Lock before suspend, Lock clock, Lock information). O catálogo do produto passa de 61 (depois da 018) pra 65.
- **019 FR-041:** a lista de chaves do `shell.json` com a regra do arquivo ganha as chaves das linhas do produto desta spec.
- **019 FR-006:** `settings reset` volta as linhas do produto desta spec ao padrão. Não mexe no sistema.
- **019, contrato do adaptador:** as capacidades `sessionLock`, `screenPower` e `lidSwitch` (esta já prevista).
- **018 FR-049, US5.7, SC-006 e FR-031:** ver "Contradições", itens 1 e 5.
- **007, POWER › Lock:** passa a bloquear de verdade (FR-001).
- **019, catálogo** *(emenda de 12.11)*: Power ganha Never sleep, e o catálogo do produto ganha mais uma linha.
- **O rascunho de 02.11:** saem o "depois da 0.1.0", o "nesta semana", o rasgo na senha errada (vira a interferência do boot), a
  entrada "sem glitch" e as duas perguntas FR-002 e FR-010, agora respondidas.

## User Scenarios & Testing *(mandatory)*

### Como cada coisa se prova

Toda rodada abre com `lab/perf begin` e fecha com `lab/perf end --result …`, em 1080 e em 1,25, no Hyprland 0.56.2 e no 0.57.
As evidências saem de uma `check-017`, nova, no lab privado. O que o lab tem (`lab/README.md`): PAM de verdade (usuário
`arch`, senha `yorha` nas VMs da `boot-iso`; o `faillock` do Arch trava 10 min depois de 3 erros, e o lab destrava com
`faillock --reset`), a segunda tela como saída `headless`, `lab/key`, `lab/burst` e `lab/shot`. A VM **não tem** tampa,
bateria nem luz de tela, e o lab ainda não suspende uma VM (nenhum comando no README).

| O quê | Na VM | Por fixture | Só em hardware (lista do dono) |
|---|---|---|---|
| Bloquear, desbloquear, senha errada, Caps Lock, tentativas travadas (FR-001 a FR-016) | **De verdade**, com PAM e `lab/key` | — | A sua conta e o seu `faillock` |
| Queda com a tela bloqueada (FR-017 a FR-021) | **De verdade**: `kill -9`, `kill -STOP`, o shell que não volta | — | — |
| Duas telas (FR-058 a FR-063) | **De verdade**, com a `headless`: criar, remover, foco, ponteiro | — | Notebook 1,25 + Dell 1, de perto |
| Tempo sem uso, aviso, apagar a tela (FR-030 a FR-036) | **De verdade**, com os tempos encurtados por uma opção de teste | — | A sensação, e os seus programas pedindo pra tela não apagar |
| Pedidos de programas pra tela não apagar (FR-031) | **De verdade**, com um cliente de teste e `systemd-inhibit` | — | Vídeo no navegador, mpv |
| Antes de suspender e ao acordar (FR-037 a FR-040) | **Se a B11 provar** que a VM suspende e acorda | O sinal de "vai dormir" fingido, se não | Suspender e acordar de verdade |
| Depois de acordar (FR-075 a FR-077) | **De verdade** com a VGA padrão na VM (a B11 resolvida em 11.11), e a superfície que não desenha pelo gancho de teste (`lock testWake`, só com `YORHA_LOCK_TEST=1`) | — | 3 suspensões com o vigia, o primeiro quadro no `shell.log` |
| As teclas depois de acordar (FR-078) | **De verdade**: a troca de VT da NVIDIA (`chvt 63` e a volta) com a sessão trancada, sem suspender e com suspensões de verdade na VGA padrão (`lab/check-017 --only vt,vt-sono`) | — | Fechar a tampa trancada, abrir e digitar a senha, 3 vezes |
| A tampa (FR-041 a FR-048) | **Se a B8 provar** uma tampa falsa por `uinput`, a lógica toda | O estado da tampa, se não | Fechar e abrir, com o Dell e sem, desplugar com a tampa fechada, ligar com a tampa fechada |
| Sono profundo e o aviso (FR-049 a FR-052) | O texto e o comando, pelo modo que a VM mostrar | Os modos (`[s2idle] deep`, só `s2idle`, só `deep`) e a medida do sono | Se a máquina dorme de verdade, a mochila fria, a NVIDIA acordando no `deep` |
| Never sleep (FR-079 a FR-088, emenda de 12.11) | **De verdade**: a tampa falsa (`uinput`) com o modo ligado, o inibidor na lista do logind, o tempo sem uso encurtado, o shell reiniciado, a `suspend_stats/success` que não muda (`lab/check-017 --only nunca-dormir`, VGA padrão) | — | A tampa fechada 1 min com o modo ligado, no modo seguro (TESTES-DO-DONO) |
| Never sleep seguro (FR-090, emenda de 12.11) | **De verdade**, com a fonte e os sensores de teste (a VM não tem bateria nem thermal zones): `YORHA_POWER_SOURCE` (tomada × bateria, e a troca com a tampa fechada) e `YORHA_THERMAL_ROOT`/`YORHA_THERMAL_LIMIT` (uma pasta no lugar de `/sys`), a suspensão de verdade na VGA padrão (`--only nunca-dormir`) | — | A tampa fechada fora da tomada 1 min, na tomada, e tirar da tomada com a tampa fechada, no modo seguro (TESTES-DO-DONO) |
| O estado da tampa (FR-089, emenda de 12.11) | **De verdade**: a tampa falsa fechada e aberta durante a troca de VT da NVIDIA (sem suspender e com uma suspensão de verdade na VGA padrão), o `lid.json` forjado, o shell reiniciado, com Never sleep ligado e desligado (`lab/check-017 --only tampa-presa`) | — | Usar a máquina depois de abrir a tampa: nada suspende, nada tranca sozinho |
| O teclado sempre na senha (FR-091, emenda de 15.11) | **De verdade**: cliques, o ponteiro e cliques na outra tela (uma saída headless; o ponteiro pelo dispatcher do Hyprland), a senha errada, telas saindo e entrando, a troca de VT, os cortes e as vistas refeitas, cada um seguido de uma tecla pelo QMP (`lab/check-017 --only foco`) | — | O ponteiro e um clique no Dell, digitar, a senha errada e a certa (TESTES-DO-DONO) |
| Bateria e o padrão Never (FR-030) | O caso sem bateria é real | O caso com bateria | O seu notebook |
| hypridle, hyprlock (FR-053 a FR-056) | **De verdade**, instalados numa camada descartável | — | — |
| Visual e movimento (FR-008 a FR-013, FR-064) | **De verdade**: `lab/burst`, screenshots, `lab/diffshot` | Os estados, pelas fixtures | Olhar no notebook e no Dell |

### User Story 1 - Bloquear de verdade e desbloquear (Priority: P1)

A pessoa escolhe POWER › Lock. Os triângulos do menu cobrem a tela, e a sessão fica trancada de verdade: nada do desktop aparece
até a senha certa. Ela digita, um quadradinho por caractere, aperta Enter, o anel gira, e os triângulos devolvem o desktop como
estava.

**Why this priority**: Sem isso não existe bloqueio. É a razão da spec.

**Independent Test**: Na VM, bloquear pelo menu e pelo comando, conferir que a sessão está trancada (o compositor e o `loginctl`
dizem), digitar a senha pelas teclas da VM e conferir a volta.

**Acceptance Scenarios**:

1. **Given** uma sessão aberta, **When** a pessoa escolhe POWER › Lock, **Then** os triângulos cobrem a tela em 0,3 s e a sessão
   fica trancada; **When** é `loginctl lock-session`, **Then** a tela de bloqueio aparece de uma vez, sem animação de entrada.
   **Evidência:** `lab/burst` a cada 0,25 s, `loginctl show-session -p LockedHint`, `yorha ipc lock dump`.
2. **Given** a tela de bloqueio, **When** ela aparece, **Then** tem o papel da cena "Menu", as duas réguas, "LOCKED -Session",
   o relógio grande com a data, "YoRHa-Shell" e "SESSION LOCKED", o cartão Status e o cartão Authentication com o nome e o
   campo com o foco. **Evidência:** screenshot, nos dois perfis.
3. **Given** a tela trancada, **When** um `kitty` tenta desenhar e o ponteiro passa por cima dele, **Then** nada dele aparece e
   nenhuma tecla chega nele. **Evidência:** screenshot, o arquivo que um comando digitado criaria não existe.
4. **Given** a senha certa, **When** Enter, **Then** o som de confirmar toca, o anel gira enquanto confere, e os triângulos devolvem
   as janelas, o workspace e o foco de antes. **Evidência:** `hyprctl clients -j` e `activewindow` antes e depois, `lab/burst`.
5. **Given** o Caps Lock ligado, **When** a pessoa digita, **Then** o cartão diz "Caps Lock is on.". **Evidência:** screenshot.
6. **Given** a tela bloqueada, **When** chega uma notificação, **Then** ela não aparece, e o Status diz "1 unread". **Evidência:**
   screenshot, dump.
7. **Given** a rodada inteira, **When** termina, **Then** a senha de teste não aparece em nenhum log, dump, arquivo de estado nem
   linha de comando de processo. **Evidência:** busca pela senha no `ui.log`, no dump, em `~/.local/state` e em `/proc/*/cmdline`.

---

### User Story 2 - A senha errada e as tentativas travadas (Priority: P1)

A pessoa erra. A tela mostra a interferência do boot, diz "Authentication failed." e limpa o campo. Depois de erros demais, diz
que as tentativas estão travadas e quanto falta.

**Why this priority**: Sem um erro claro, a pessoa não sabe se errou ou se a tela travou.

**Independent Test**: Na VM, errar uma vez, errar até travar, esperar e acertar.

**Acceptance Scenarios**:

1. **Given** a senha errada, **When** Enter, **Then** o anel gira o tempo que o sistema leva (cerca de 2 s), e então as faixas de
   interferência do boot passam pela tela do cartão, o som de erro toca, aparece "Authentication failed." na cor de alerta e o
   campo se limpa. **Evidência:** `lab/burst`, dump.
2. **Given** a conferência em andamento, **When** a pessoa aperta Enter ou digita, **Then** nada muda até a resposta.
   **Evidência:** dump antes e depois de `lab/key`.
3. **Given** erros até o sistema travar, **When** a pessoa tenta de novo, **Then** a tela diz "Too many failed attempts. Try again
   in m:ss." e conta o tempo, sem faixa nem som a cada tecla. **Evidência:** screenshot, dump, `faillock --user arch`.
4. **Given** o tempo passado, **When** a senha certa, **Then** desbloqueia. **Evidência:** dump, `LockedHint`.
5. **Given** o campo vazio, **When** Enter, **Then** nada vai pro sistema e nada muda. **Evidência:** dump, `journalctl` sem tentativa.
6. **Given** Reduce motion ligado, **When** a senha errada, **Then** não há faixas: só a mensagem e o som. **Evidência:** `lab/burst`.

---

### User Story 3 - Queda com a tela bloqueada (Priority: P1)

O shell cai com a tela trancada. A sessão continua trancada, e em segundos a tela de bloqueio volta. Se nem isso der, a pessoa
entra por um TTY.

**Why this priority**: Um bloqueio que se abre numa queda não é bloqueio.

**Independent Test**: Na VM, com a tela bloqueada, matar o shell e medir.

**Acceptance Scenarios**:

1. **Given** a tela bloqueada, **When** o shell morre (`kill -9`), **Then** nenhum quadro mostra o desktop, e a tela de bloqueio
   volta quando o supervisor sobe o shell, pedindo a senha. **Evidência:** `lab/burst`, tempo medido, dump.
2. **Given** a senha sendo digitada, **When** o shell morre e volta, **Then** o campo volta vazio, e as tentativas travadas continuam
   travadas. **Evidência:** dump, `faillock`.
3. **Given** o pedido de bloquear e o shell morrendo antes de a sessão trancar, **When** ele volta, **Then** ele tranca. **Evidência:**
   dump, `LockedHint`.
4. **Given** o shell que não volta sozinho, **When** a pessoa vai pro TTY, loga, roda `yorha shell restart` e volta pro terminal
   gráfico, **Then** a tela de bloqueio está lá pedindo a senha, e a senha destrava. Nenhum quadro mostra o desktop em momento
   nenhum. **Evidência:** `lab/key` no TTY, `lab/burst`, `LockedHint`, screenshot.
5. **Given** o arquivo de teste da pessoa pondo `allow_session_lock_restore` em falso, **When** o shell morre, **Then** a sessão
   continua trancada (a tela do Hyprland), o shell não tenta trancar de novo, e o último passo do caminho do TTY (encerrar a
   sessão) funciona. Nada destrava sem a senha. **Evidência:** idem, `loginctl list-sessions`.

---

### User Story 4 - Bloquear, apagar e suspender sozinho (Priority: P1)

O dono deixa o computador parado. Aos 4:50 a tela escurece e uma transmissão conta os segundos. Se ninguém mexer, aos 5 min a
tela bloqueia com o corte e apaga. Aos 15 min, o computador suspende. Um vídeo tocando segura tudo.

**Why this priority**: O bloqueio que depende de lembrar não protege, e a máquina que não suspende sozinha esquenta.

**Independent Test**: Na VM, com os tempos encurtados, deixar parada; repetir com um programa pedindo pra tela não apagar.

**Acceptance Scenarios**:

1. **Given** Lock after em 5 min, **When** ninguém mexe por 4:50, **Then** a tela escurece pra 60% em 1,5 s, sem desfoque, e a
   transmissão diz "Locking in 10 s." e "Move the mouse or press a key to stay.", com a linha de tempo encolhendo. **Evidência:**
   `lab/burst`, dump.
2. **Given** o aviso, **When** a pessoa mexe o mouse ou aperta uma tecla, **Then** o véu sai em 170 ms, a transmissão sai, e a tecla
   chega no programa. **Evidência:** `lab/burst`, o arquivo criado pelo comando digitado.
3. **Given** o aviso, **When** os 10 s passam, **Then** a tela bloqueia com o corte. **Evidência:** `lab/burst`, `LockedHint`.
4. **Given** Screen off after em 5 min, **When** o tempo passa, **Then** a tela apaga, depois do bloqueio quando os dois vencem
   juntos; **When** a pessoa mexe, **Then** a tela acende. **Evidência:** `hyprctl monitors -j` (`dpmsStatus`), dump.
5. **Given** Suspend after em 15 min e Lock before suspend ligado, **When** o tempo passa, **Then** a tela bloqueia e o sistema
   suspende. **Evidência:** dump, `journalctl -u systemd-suspend` (B11) ou o pedido de suspender no dump.
6. **Given** um programa pedindo pra tela não apagar (cada tipo de pedido que a B6 confirmar), **When** o tempo passa, **Then** nada
   escurece, bloqueia, apaga nem suspende. **Evidência:** dump, `LockedHint`, `dpmsStatus`.
7. **Given** a linha mudada no menu, **When** a escolha muda, **Then** vale na hora, contando de novo do zero. **Evidência:** dump.
8. **Given** a tela bloqueada à mão, **When** ninguém mexe, **Then** a tela apaga e o computador suspende nos tempos de sempre.
   **Evidência:** dump, `dpmsStatus`.
9. **Given** a VM sem bateria, numa primeira instalação, **When** Power abre, **Then** Suspend after está em Never; com o fixture de
   bateria, em 15 min. **Evidência:** dump.

---

### User Story 5 - Suspender já bloqueado (Priority: P1)

Pelo menu, pela tampa, pelo tempo ou pelo sistema: o computador sempre volta bloqueado. O primeiro quadro ao acordar é a tela de
bloqueio.

**Why this priority**: Acordar no desktop é o pior caso de um notebook roubado.

**Independent Test**: Na VM (se a B11 provar), suspender por cada caminho, acordar e olhar as capturas.

**Acceptance Scenarios**:

1. **Given** Lock before suspend ligado, **When** o sistema vai suspender por qualquer caminho (incluindo hibernar), **Then** a tela
   bloqueia com o corte antes, e o primeiro quadro ao acordar é a tela de bloqueio. **Evidência:** `lab/burst` depois de acordar.
2. **Given** a tela já bloqueada, **When** o sistema suspende, **Then** não há espera nenhuma. **Evidência:** tempo entre o sinal e o
   sono, no dump.
3. **Given** o bloqueio sem confirmar em 5 s (um fixture que atrasa), **When** o prazo passa, **Then** o sistema dorme assim mesmo, e
   ao acordar a tela bloqueia na hora e o log diz o que houve. **Evidência:** log, dump.
4. **Given** Lock before suspend desligado, **When** o sistema suspende, **Then** não bloqueia. **Evidência:** dump.
5. **Given** a rodada inteira, **When** `systemd-inhibit --list` é lido de segundo em segundo, **Then** o produto só aparece com
   `delay`, nunca com `block` (com Never sleep ligado, o `handle-lid-switch` em `block` é a exceção da FR-086). **Evidência:** a lista gravada.

---

### User Story 6 - A tampa (Priority: P1)

Na mesa, com o Dell: o dono fecha a tampa, a tela do notebook apaga e as janelas vão pro Dell. Abre, e ela volta. Sem o Dell: fecha
a tampa e o notebook bloqueia e dorme. Se ele desplugar o Dell com a tampa fechada, também dorme.

**Why this priority**: É a regra do dono, e é a queixa da mochila quente.

**Independent Test**: Na VM com a tampa falsa (B8) e a `headless` como outra tela; o resto, na lista do dono.

**Acceptance Scenarios**:

1. **Given** outra tela ligada, **When** a tampa fecha, **Then** a embutida apaga, os workspaces dela vão pra outra tela, nada
   suspende, e nada é gravado no arranjo; **When** a tampa abre, **Then** a embutida volta ao arranjo do conjunto e os workspaces
   voltam pra ela. **Evidência:** `monitors all -j`, `workspaces -j`, arquivo de estado da 018.
2. **Given** o cenário acima com o shell parado, **When** a tampa fecha e abre, **Then** o mesmo. **Evidência:** idem, com `pgrep`.
3. **Given** nenhuma outra tela ligada, **When** a tampa fecha, **Then** a tela bloqueia (com Lock before suspend) e o sistema
   suspende, pela regra do próprio sistema. **Evidência:** dump, `journalctl -u systemd-suspend` (B8, B11), lista do dono.
4. **Given** a tampa fechada com outra tela, **When** a última tela de fora sai, **Then** a embutida não acende, a tela bloqueia e o
   sistema suspende. **Evidência:** `monitors all -j` durante a saída, dump.
5. **Given** a outra tela conectada mas desligada na DISPLAYS, **When** a tampa fecha, **Then** é o caso sem outra tela. **Evidência:**
   dump.
6. **Given** a sessão começando com a tampa fechada e outra tela, **When** o compositor e o shell sobem, **Then** a embutida fica
   apagada desde o começo. **Evidência:** `monitors all -j` logo depois do login.
7. **Given** a tela bloqueada com o cartão na embutida e outra tela, **When** a tampa fecha, **Then** o cartão passa pra outra tela,
   com o que foi digitado. **Evidência:** dump, screenshot.
8. **Given** o arquivo de sistema de teste com `HandleLidSwitch=lock`, **When** Power abre, **Then** Lid closed avisa que a máquina
   fica acordada com a tampa fechada. **Evidência:** dump, screenshot.
9. **Given** uma máquina sem tampa, **When** Power abre, **Then** Lid closed está apagada, com "No lid on this machine.". **Evidência:**
   dump, screenshot (a VM é esse caso).
10. **Given** um bind de tampa no arquivo de teste da pessoa, **When** a tampa fecha, **Then** o produto não apaga nada, e a linha diz
    que a config da pessoa cuida da tampa. **Evidência:** `monitors all -j`, dump.

---

### User Story 7 - Dormir de verdade (Priority: P2)

O dono abre Power › Lid closed e vê como a máquina dorme. Se o sono profundo existe e não está em uso, a linha avisa e oferece o
comando pra copiar. Se a máquina não dormiu de verdade, o produto diz depois.

**Why this priority**: O pedido de fundo é "fechar a tampa termina com a máquina dormindo". O produto não pode mexer no sistema,
mas pode mostrar e avisar.

**Independent Test**: Por fixture, os três modos e uma medida de sono ruim; o resto, na lista do dono.

**Acceptance Scenarios**:

1. **Given** o fixture `[s2idle] deep`, **When** Lid closed tem o foco, **Then** o card diz o modo, avisa que o sono profundo está
   disponível e não está em uso, e Enter copia o comando. **Evidência:** screenshot, dump, a área de transferência da VM.
2. **Given** o fixture só `s2idle`, ou `[deep]`, **When** o mesmo, **Then** não há aviso nem comando. **Evidência:** dump.
3. **Given** a medida do sono confiável (B12) e o fixture "não chegou ao sono do hardware", **When** a máquina acorda, **Then** uma
   transmissão diz isso, e o card mostra a última medida. **Evidência:** screenshot, dump.
4. **Given** a tampa fechada sem outra tela e o sono bloqueado (um `systemd-inhibit --what=sleep --mode=block` de teste), **When** a
   tampa abre, **Then** uma transmissão diz que o computador não dormiu e quem segurou. **Evidência:** screenshot, dump.
5. **Given** a rodada inteira, **When** termina, **Then** nada em `/etc` nem em `/sys/power` mudou. **Evidência:** `sha256sum` e
   `cat /sys/power/mem_sleep` antes e depois.

---

### User Story 8 - Duas telas (Priority: P2)

Com o notebook e o Dell, as duas ficam cobertas. O cartão fica na tela que tinha o foco quando bloqueou e não segue o ponteiro. A
outra mostra o papel e o relógio. Se a tela do cartão sai, ele vai pra outra.

**Why this priority**: É a mesa do dono. Com uma tela, o resto já funciona.

**Independent Test**: Na VM, com a `headless`.

**Acceptance Scenarios**:

1. **Given** duas telas e o foco na segunda, **When** a tela bloqueia, **Then** as duas ficam cobertas e o cartão está na segunda. A
   outra tem o cabeçalho, o relógio, a data e a marca, sem os cartões. **Evidência:** screenshot das duas, dump.
2. **Given** a tela bloqueada, **When** o ponteiro vai pra outra tela e clica, **Then** o cartão não muda de tela, e o que a pessoa
   digita continua chegando nele. **Evidência:** dump, `lab/click`, `lab/key`.
3. **Given** a tela bloqueada, **When** uma tela é ligada, **Then** ela aparece coberta desde o primeiro quadro. **Evidência:**
   `lab/burst`.
4. **Given** três caracteres digitados, **When** a tela do cartão sai, **Then** o cartão aparece na que sobrou, com os três quadrados;
   **When** a tela volta, **Then** o cartão continua onde está. **Evidência:** dump, screenshot.
5. **Given** escalas diferentes (1,25 e 1), **When** a tela bloqueia, **Then** cada tela segue a regra do tamanho do jogo, e as linhas
   finas a do `Tokens.vline`. **Evidência:** screenshot, `geometry` no dump.

---

### User Story 9 - Outro bloqueador ou o hypridle (Priority: P2)

Quem vem de outro desktop pode ter o hyprlock e o hypridle. O produto não mexe na config de ninguém: os dois convivem sem duas
telas de bloqueio e sem dois contadores.

**Why this priority**: É o caso comum de quem vem do Serpantinum ou de dotfiles prontos.

**Independent Test**: Na VM, com o hyprlock e o hypridle instalados numa camada descartável.

**Acceptance Scenarios**:

1. **Given** o hyprlock já trancando a sessão, **When** chega `loginctl lock-session`, **Then** o produto não mostra nada, não tenta de
   novo e escreve no log. **Evidência:** dump (`heldByOther`), screenshot, log.
2. **Given** o produto já trancando, **When** o hyprlock é aberto, **Then** só a tela do produto aparece. **Evidência:** screenshot, saída
   do hyprlock.
3. **Given** o hypridle rodando, **When** Power abre, **Then** Screen off after, Lock after e Suspend after estão apagadas com "hypridle
   is handling idle time.", e o produto não conta tempo nenhum. **Evidência:** dump, screenshot, contagem de ações do produto.
4. **Given** o hypridle parado, **When** Power abre de novo, **Then** as linhas voltam a valer. **Evidência:** dump.

---

### User Story 10 - Estados por fixture no lab (Priority: P2)

Quem desenvolve abre a tela de bloqueio em cada estado, com relógio fixo e um usuário de exemplo, sem trancar nada, e os
screenshots saem iguais a cada vez.

**Why this priority**: É a evidência que a constituição pede, e o jeito de comparar com o protótipo.

**Independent Test**: Abrir cada estado nos dois perfis, duas vezes, e comparar.

**Acceptance Scenarios**:

1. **Given** as fixtures, **When** um estado é pedido (pronta, digitando, conferindo, senha errada, travada, Caps Lock, outra tela, aviso
   do tempo sem uso, cada variante de Lid closed), **Then** a tela aparece nele, sem PAM e sem trancar. **Evidência:** screenshots, dump.
2. **Given** duas capturas do mesmo estado, **When** comparadas, **Then** são iguais. **Evidência:** `lab/diffshot`.
3. **Given** o modo de fixtures, **When** ligado, **Then** ele nunca tranca nem destrava a sessão, nunca chama o PAM e nunca suspende.
   **Evidência:** `LockedHint`, `journalctl`, dump.

### User Story 11 - Nunca dormir (Priority: P2) *(emenda de 12.11)*

O dono deixa um download, uma build ou uma sessão de SSH rodando e fecha a tampa sem o Dell. Com SYSTEM › Power › Never sleep
ligado, a tela tranca e a embutida apaga, mas a máquina não suspende: tudo continua rodando por baixo do bloqueio. Ao abrir, a
tela de bloqueio pede a senha. O tempo sem uso também só tranca e apaga a tela. Desligando a linha, tudo volta a ser como antes.
*(Emenda de 12.11, FR-090: na 0.0.9 o dono fechou a tampa com o modo ligado, pôs o notebook na mochila e ele superaqueceu. A
tampa fechada só fica acordada na tomada; na bateria ela suspende, e a temperatura alta suspende mesmo na tomada.)*

**Why this priority**: É um pedido do dono (12.11). O padrão continua sendo dormir (Off), por causa da mochila quente (D2).

**Independent Test**: Na VM com a VGA padrão (`lab/up --stdvga`), a tampa falsa e os tempos encurtados: ligar o modo, fechar a
tampa, deixar parada; conferir a lista do logind, a `suspend_stats/success` e o dump.

**Acceptance Scenarios**:

1. **Given** Never sleep ligado, nenhuma outra tela e a tampa aberta, **When** a tampa fecha e fica fechada 1 min, **Then** a
   sessão tranca com o corte, a embutida apaga (`dpmsStatus` 0), nada suspende (`/sys/power/suspend_stats/success` igual), e
   nenhuma transmissão "didn't sleep" aparece ao abrir; **When** a tampa abre, **Then** a embutida acende na tela de bloqueio, e
   a senha destrava. **Evidência:** dump, `monitors all -j`, a contagem antes e depois, `lab/burst` ao abrir.
2. **Given** Never sleep ligado, **When** `systemd-inhibit --list` é lido, **Then** o produto aparece com `handle-lid-switch` em
   `block` (e o `sleep` em `delay` de sempre, com Lock before suspend), nunca com `sleep` em `block`. **Evidência:** a lista
   gravada.
3. **Given** Never sleep ligado, Lock after em 1 min, Screen off after em 2 min e Suspend after em 5 min (encurtados),
   **When** ninguém mexe por mais de 5 min, **Then** a tela tranca e apaga nos tempos, e nada suspende. **Evidência:** `idle
   dump` (`events` sem `suspend`), a contagem.
4. **Given** Never sleep ligado, **When** Power abre, **Then** Suspend after aparece esmaecida com o valor "Never" e o motivo
   "Never sleep is on."; **When** o modo desliga, **Then** a linha volta com o valor escolhido antes (15 min), sem ter sido
   gravada como Never. **Evidência:** `settings dump`, o `settings.json`.
5. **Given** Never sleep ligado e o modo desligado em seguida, **When** a tampa fecha sem outra tela, **Then** volta a regra do
   sistema (FR-043): tranca com Lock before suspend e suspende; o inibidor `handle-lid-switch` sumiu da lista. **Evidência:** a
   lista, a contagem, o journal.
6. **Given** Never sleep ligado, **When** o shell morre (`kill -9`) e o supervisor sobe outro, **Then** o inibidor some com o
   processo e volta sozinho em até 5 s depois da subida. **Evidência:** a lista gravada a cada segundo, `pgrep`.
7. **Given** Never sleep ligado, **When** POWER › Suspend (ou `systemctl suspend`), **Then** a máquina suspende como sempre,
   trancada antes. **Evidência:** a contagem sobe, o journal.
8. **Given** Never sleep ligado e outra tela ligada, **When** a tampa fecha, **Then** é o caso de hoje (FR-042): só a embutida
   apaga, nada tranca, nada suspende. **Evidência:** `monitors all -j`, `lock dump`.
9. **Given** Never sleep ligado e a tampa fechada com outra tela, **When** a última tela de fora sai, **Then** a embutida não
   acende, a sessão tranca e nada suspende (o pedido da FR-043 não sai). **Evidência:** `monitors all -j` durante a saída, dump,
   a contagem.
10. **Given** Never sleep ligado, **When** Power › Lid closed abre, **Then** o valor sem outra tela é "Lock only", e a nota diz
    que a máquina tranca e fica acordada com a tampa fechada. **Evidência:** `settings dump`, screenshot.
11. **Given** Never sleep ligado e um bind de tampa no arquivo de teste da pessoa, **When** a tampa fecha, **Then** o produto não
    tranca nem apaga nada (o bind dela roda), o inibidor continua, e a linha diz que a config da pessoa cuida da tampa.
    **Evidência:** dump, a lista.
12. **Given** a VM sem tampa (sem a tampa falsa), **When** o modo liga, **Then** só o tempo sem uso muda; Lid closed continua
    apagada com "No lid on this machine.". **Evidência:** `settings dump`, `idle dump`.
13. *(FR-090)* **Given** Never sleep ligado, nenhuma outra tela e a máquina na bateria, **When** a tampa fecha, **Then** a máquina
    suspende como com o modo desligado (o inibidor da tampa não está na lista), e Lid closed diz "Suspend (on battery)".
    **Evidência:** a lista, a contagem sobe, `settings dump`.
14. *(FR-090)* **Given** Never sleep ligado, a máquina na tomada e a tampa fechada (trancada, acordada), **When** sai da tomada,
    **Then** o inibidor sai da lista e a máquina suspende em até ~5 s (o pedido da FR-043 se o logind não suspender antes).
    **Evidência:** a lista, o log (`asking logind`), a contagem sobe, o tempo entre a troca e a suspensão.
15. *(FR-090)* **Given** Never sleep ligado, a máquina na tomada e a tampa fechada, **When** um sensor passa do limite, **Then** em
    até 15 s a máquina suspende, e ao voltar uma transmissão diz que esquentou. **Evidência:** `lid dump` (`thermal`,
    `lastThermal`), o log, a contagem sobe.

### Edge Cases

- **Bloquear duas vezes** (o menu e o tempo juntos): uma tela só, sem animação sobre animação.
- **Bloquear com o menu de pausa, um diálogo ou uma transmissão abertos:** somem antes, e não voltam por cima.
- **Bloquear durante a contagem de 15 s da DISPLAYS (018):** ninguém responde, então o arranjo volta, como sem resposta.
- **A tampa fecha durante os 0,3 s dos triângulos:** o corte vence, e a sessão tranca na hora.
- **Teclas de volume e de luz com a tela bloqueada:** continuam valendo (os binds `locked` do arquivo do produto).
- **Hora mudando com a tela bloqueada** (fuso, horário de verão): o relógio acompanha.
- **Tela bloqueada sem nenhuma tela ligada** (tampa fechada, a última de fora saindo): o compositor confirma o bloqueio sem telas
  (B1) antes de suspender.
- **Usuário sem senha:** fora desta spec, mas o bloqueio nunca deixa a sessão sem jeito de entrar. O plano decide como.
- **A tampa fecha e abre em menos de 1 s:** vale o último estado.
- **Notebook espelhado no Dell (018), tampa fechada:** o espelho vira tela normal (018 FR-050), e volta a espelhar ao abrir.
- **A pessoa desliga a embutida na DISPLAYS e abre a tampa:** ela continua desligada. O arranjo do conjunto manda.
- **Limite: o shell fora do ar.** O tempo sem uso para de contar até o supervisor subir o shell de novo (segundos), e recomeça do zero.
  Uma tela apagada pelo produto acende quando o shell sobe.
- **Limite: o shell fora do ar na hora exata de suspender.** Ninguém pede o bloqueio antes. Ao subir, o shell bloqueia se a máquina
  dormiu enquanto ele estava fora (B3). Até lá, o desktop pode aparecer.
- **Limite: um pedido pra tela não apagar que o produto não vê** (B6): a tela pode apagar com o vídeo tocando. As notas da release dizem
  quais pedidos valem.
- **A tela de bloqueio que não desenha depois de acordar** (11.11, NVIDIA): o vigia refaz as vistas em 2 s, e reinicia o
  shell em mais 2 s (ou em 6 s, pelo vigia de fora, se o shell travou), sem destravar (FR-075). Se o teclado não chegar
  (o teclado embutido que morre no kernel), o rodapé diz o caminho do TTY depois de 60 s (FR-077).
- **A NVIDIA troca de VT a cada suspensão** (11.11, notebook do dono): o `nvidia-suspend.service` vai pro VT 63 antes de
  dormir e volta depois. O Hyprland tira o teclado da sessão e devolve, e o Qt deixa a janela da tela de bloqueio inativa: sem
  a FR-078, a tela aparecia e nenhuma tecla chegava nela.
- **Limite: o bloqueio que não confirma em 5 s antes de dormir:** a máquina dorme assim mesmo, e ao acordar o desktop pode aparecer até a
  tela de bloqueio cobrir. O log diz.
- **Never sleep e a mochila** (emenda de 12.11, revista pela FR-090): na bateria, a tampa fechada suspende como com o modo
  desligado; na tomada a máquina fica acordada, e a guarda térmica suspende se ela esquentar demais. Limite: na tomada, numa mochila
  e ainda frio, ela fica acordada até um sensor passar do limite. O padrão continua Off.
- **Never sleep sem fonte conhecida** (FR-090): sem o UPower e sem fonte `Mains`/USB em `/sys/class/power_supply` (um desktop), a
  máquina conta como na tomada. Ao subir com o UPower, o primeiro instante pode contar como na tomada até o UPower responder.
- **A guarda térmica sem sensores:** sem thermal zone e sem `hwmon` com temperatura, ela não tem o que ler (o `lid dump` diz
  `sensors: 0`), e só a tomada protege.
- **Never sleep com a bateria acabando:** a ação da bateria crítica é do sistema (o UPower, pelo `upower.conf` da pessoa) e
  chama o logind direto; o inibidor da tampa não segura isso, então a máquina suspende (ou hiberna) como sempre (FR-085).
- **Never sleep e um mouse mexido com a tampa fechada:** o Hyprland acende a tela apagada com o movimento (as opções do arquivo
  do produto, B7). O shell apaga de novo a embutida em até 1 s (FR-082); pode piscar por baixo da tampa.
- **Limite: o shell reiniciando com a tampa fechada e Never sleep ligado.** Entre a morte e a volta (segundos), não há inibidor,
  e o logind pode aplicar a regra dele (suspender). Ao acordar, a sessão volta trancada (FR-040, FR-020). O shell segura o
  inibidor de novo antes de qualquer outra coisa ao subir (FR-087).
- **Never sleep com o hypridle rodando** (FR-054): o tempo sem uso é do hypridle; o modo só muda a tampa.

## Requirements *(mandatory)*

### Functional Requirements

**Bloquear e desbloquear**

- **FR-001**: O shell MUST trancar a sessão com o bloqueio seguro do próprio Quickshell (o protocolo de bloqueio de sessão do Wayland),
  nunca com o hyprlock nem outro programa. POWER › Lock MUST pedir esse bloqueio direto, e o shell MUST atender também
  `loginctl lock-session`, venha de onde vier.
- **FR-002**: O shell MUST cobrir todas as telas em menos de 1 s depois do pedido, e só se dar por trancado quando o compositor confirmar.
  Nenhum quadro do desktop MUST aparecer depois disso.
- **FR-003**: O shell MUST manter o `LockedHint` da sessão no logind igual ao estado real (trancada ou não).
- **FR-004**: Desbloquear MUST devolver a sessão como estava: janelas, workspace e foco.
- **FR-005**: A entrada MUST ter os triângulos do menu de pausa (0,3 s) só no bloqueio pedido pelo menu do produto. Durante eles, nenhuma
  tecla nem clique chega em programa nenhum, e o bloqueio entra logo depois, sem um quadro do desktop entre os dois (B13). Todo outro
  bloqueio (`loginctl lock-session`, tempo sem uso, antes de suspender, tampa) MUST entrar com o corte: o papel cobre no primeiro quadro
  e os painéis sobem em fade.
- **FR-006**: A saída MUST ter os triângulos (0,23 s) sobre o desktop já destravado, depois de os painéis saírem em 120 ms (B13).
- **FR-007**: Com a tela trancada, nada do desktop, nenhuma transmissão, nem o menu, nem o OSD MUST aparecer. Os menus e diálogos abertos
  fecham antes.

**A cara**

- **FR-008**: A tela MUST ser a direção A do protótipo, irmã do LOGIN da 011: o papel da cena "Menu", as réguas em y 48 e 1012, o
  cabeçalho, o relógio grande com a data no centro, o cartão Status à esquerda, o cartão Authentication à direita e a barra de teclas
  (Enter Unlock, Esc Clear). Sem lista de usuários, sem Session, sem Reboot, sem Shut down. *(Junção, 10.11, alinhado ao protótipo
  aprovado, D3:)* a barra de teclas tem também a frase à esquerda, que segue o estado do cartão: "Enter your password to unlock.",
  "Checking your password…" enquanto confere, "Attempts are locked for now." travada; só na tela do cartão.
- **FR-009**: O cartão Status MUST mostrar, em Lock information "recomendado": a bateria (medidor e %), o número de transmissões não lidas,
  a hora do bloqueio ("Locked at 13:37") e o teclado, só com mais de um layout. "Mínimo": só a bateria. "Nenhuma": sem o cartão. Sem
  bateria, a linha dela não aparece. Nunca o texto de uma notificação, música, títulos de janela, rede, nome da máquina ou uma imagem
  do desktop.
- **FR-010**: Os textos MUST ser em inglês, em `Strings.qml`: "LOCKED" e "-Session" no cabeçalho, "YoRHa-Shell" e "SESSION LOCKED" sob o
  relógio, e as mensagens desta spec. Nenhum texto do jogo.
- **FR-011**: O campo MUST mostrar um quadrado por caractere, como no login: o "…" quando passa da largura, Backspace apaga um, Esc limpa.
- **FR-012**: A espera da conferência MUST usar o anel Loading_Circle, a única animação de espera. *(Junção, 10.11, alinhado ao
  protótipo aprovado, D3:)* ao lado do anel, o texto "Checking…".
- **FR-013**: Valem as regras do projeto: tamanho do jogo pela altura de cada tela, linhas finas com `Tokens.vline`, nenhum asset do
  jogo, Reduce motion como no resto do shell (sem triângulos, sem interferência e sem os painéis subindo: só corte e fade).

**A senha**

- **FR-014**: A senha MUST ser conferida pelo PAM do sistema, com o serviço que o plano escolher (B5). As tentativas travadas MUST ser as
  do sistema (`faillock`), com o tempo que falta, lido do `faillock` e do `faillock.conf` da pessoa (no Arch, 3 erros e 10 min). O produto
  MUST NOT ter conta própria de tentativas: a B5 provou que o `faillock` alcança o shell (reescrita na junção, contradição 12 do plano).
- **FR-015**: A senha MUST ficar só na memória, durante a conferência, e ser apagada depois. Ela MUST NOT ir pra log, dump, arquivo, linha
  de comando de processo nem variável de ambiente.
- **FR-016**: A senha errada MUST mostrar a interferência do boot na tela do cartão (faixas escuras paradas, de 1 a 8 quadros, com o
  conteúdo deslocado), tocar o som de erro, mostrar "Authentication failed." na cor de alerta e limpar o campo. A conferência em andamento
  MUST travar o campo e o Enter. Campo vazio + Enter MUST NOT chamar o PAM. O Caps Lock MUST aparecer como "Caps Lock is on.".
- **FR-017**: Os sons de erro e de confirmar (Enter) MUST tocar, seguindo "Interface sounds". Digitar MUST NOT tocar som nenhum, e não
  existe opção pra isso.

**Queda e volta**

- **FR-018**: Se o shell cair com a sessão trancada, ela MUST continuar trancada. O compositor garante: o protocolo proíbe destravar quando
  o cliente morre. Entre a queda e a volta, aparece a tela vermelha do Hyprland, que não é do produto.
- **FR-019**: O arquivo do produto (`yorha-shell.lua`) MUST ligar `misc:allow_session_lock_restore`, pra o shell poder trancar de novo (Q1,
  aceita). Se o arquivo da pessoa disser o contrário, vale o dela (D2), e só o caminho do TTY resolve. O valor que vale é o efetivo, lido
  pelo adaptador (`getoption`, `Compositor.lockRestore`) na subida e a cada reload, antes de qualquer bloqueio (reescrita na junção,
  contradição 10 do plano).
- **FR-020**: Ao subir, o shell MUST trancar de novo, com o corte, se a sessão estava trancada por ele ou se havia um pedido de trancar que
  ele não completou, **só** se o valor efetivo da opção de restaurar for verdadeiro. Com ele falso (o arquivo da pessoa), o shell MUST NOT
  tentar: morreria em laço (B2); a tela morta do Hyprland segura a sessão, e o caminho é o do TTY (FR-021). A marca fica na pasta de
  execução do produto, que some no logout. O campo volta vazio.
- **FR-021**: O produto MUST NOT ter comando que destrave a sessão sem a senha (D14). Com o shell no ar, `loginctl unlock-session`
  destrava (o shell ouve o `Unlock` do logind); com o shell morto, não faz nada (B2b), e o produto não promete o contrário. O
  README MUST dizer o caminho do TTY:
  1. Com a opção de restaurar ligada, o shell volta sozinho, e a tela de bloqueio aparece de novo em uns 2 s.
  2. Se não voltar: ir pra um TTY (Ctrl+Alt+F2), logar, rodar `yorha shell restart`, voltar pro terminal gráfico e digitar a
     senha na tela de bloqueio.
  3. Se o shell ainda não voltar: encerrar a sessão pelo TTY (`loginctl terminate-session <id>`; as janelas abertas se perdem).
     Nunca destravar sem a senha.

**Tempo sem uso**

- **FR-030**: SYSTEM › Power MUST ter, valendo na hora:
  - Screen off after: 1, 2, 5, 10, 15 e 30 min, e Never; padrão 5 min;
  - Lock after: 1, 2, 5, 10, 15 e 30 min, e Never; padrão 5 min;
  - Suspend after: 5, 10, 15, 30 e 60 min, e Never; padrão 15 min, ou Never numa máquina sem bateria interna (a de um mouse não conta);
  - Lock before suspend: ligado.
- **FR-031**: O tempo sem uso MUST ser contado pelo monitor de ociosidade embutido no Quickshell, sem programa novo e sem depender do
  hypridle. Os pedidos de programas pra tela não apagar MUST valer pras quatro coisas (escurecer, bloquear, apagar, suspender): os do
  Wayland (`zwp_idle_inhibit`, que o monitor respeita) e os do logind (`systemd-inhibit --what=idle` em modo `block`, lidos da lista). Os
  pedidos só por D-Bus (`org.freedesktop.ScreenSaver`) ficam de fora na 0.1.0, com nota na release (Q3; reescrita na junção,
  contradição 11 do plano).
- **FR-032**: Uma linha mudada MUST valer na hora, e o tempo MUST recomeçar do zero.
- **FR-033**: 10 s antes de bloquear por tempo, com a tela acesa, a tela MUST escurecer pra 60% em 1,5 s, sem desfoque, com a transmissão
  "Locking in N s." e "Move the mouse or press a key to stay." e a linha de tempo de 3 px. Qualquer movimento ou tecla MUST cancelar (o
  véu sai em 170 ms), e a tecla chega no programa. Com a tela apagada, não há aviso.
- **FR-034**: Quando Lock after e Screen off after vencem juntos, a tela MUST bloquear antes de apagar. Com a tela trancada, os tempos de
  apagar e de suspender MUST continuar valendo.
- **FR-035**: Apagar a tela MUST passar pelo adaptador. Qualquer tecla ou movimento MUST acendê-la. Ao subir, o shell MUST acender as telas
  que ele apagou.
- **FR-036**: Suspend after MUST pedir a suspensão ao sistema (logind), que respeita os bloqueios dos outros programas.

**Suspender**

- **FR-037**: Com Lock before suspend ligado, o shell MUST segurar o sono com um atraso do logind (`delay`) até a sessão estar trancada, e
  soltar na hora. O produto MUST NOT segurar o sono com `block`, nem tomar o controle da tampa, do botão de energia ou das teclas de
  suspender: assim ele nunca deixa a máquina acordada. Se o bloqueio não confirmar no prazo do sistema (5 s no Arch), a máquina dorme
  assim mesmo. *(Emenda de 12.11: com Never sleep ligado, o produto toma a tampa por um inibidor `handle-lid-switch`; ver FR-081 e
  FR-086. O sono continua só com `delay`.)*
- **FR-038**: O primeiro quadro depois de acordar MUST ser a tela de bloqueio, pra todo caminho de suspender e de hibernar.
- **FR-039**: Com a sessão já trancada, o shell MUST soltar o sono na hora.
- **FR-040**: Se a máquina dormiu com o shell fora do ar e Lock before suspend ligado, o shell MUST trancar ao subir (B3).

**Depois de acordar** (emenda de 11.11, `fix-bloqueio-acordar`: no notebook do dono, com a NVIDIA e o s2idle, a tela de
bloqueio ficou preta depois de acordar, e só `yorha shell restart` fez ela desenhar de novo)

- **FR-075**: Ao acordar com a sessão trancada, o shell MUST conferir que cada superfície do bloqueio de uma tela ligada
  desenha um quadro em até 2 s. Se alguma não desenhar, MUST refazer o conteúdo das superfícies sem soltar o bloqueio; se
  2 s depois ainda faltar quadro, o shell MUST se reiniciar, e a marca tranca o novo (FR-020). Um vigia fora do processo do
  shell, ligado antes de dormir, MUST reiniciar também o shell que não dá notícia depois de acordar (o que trava esperando a
  placa de vídeo não consegue se vigiar). Os dois reinícios só valem com a opção de restaurar ligada (FR-019); com ela
  desligada, uma linha no log, e o caminho é o do TTY (FR-021). Nada disso destrava (Q2). O Quickshell 0.3.2 não troca a
  superfície de bloqueio de uma tela enquanto tranca; por isso o segundo passo é o reinício, e não superfícies novas no
  mesmo processo. Ao acordar, toda tela apagada (pelo Screen off after ou não) MUST acender na hora, e o tempo sem uso recomeça do
  zero; uma tela que segue apagada conta como "sem quadro", e o shell pede de novo pra acender antes de julgar (11.11 14:22:
  a tela apagada antes do Suspend after ficou preta depois de acordar). Uma tela que não acende não é motivo de reinício.
- **FR-076**: Ao acordar, o shell MUST escrever no log, por superfície, quantos quadros ela desenhou e em quanto tempo veio o
  primeiro, e quantas teclas chegaram na tela de bloqueio (só a contagem, nunca o conteúdo). O vigia de fora escreve as linhas
  dele num arquivo que o shell seguinte põe no log.
- **FR-077**: Se a sessão continuar trancada 60 s depois de acordar (ou depois do reinício do vigia) sem nenhuma tecla chegar,
  o rodapé MUST mostrar, discreto, "No keyboard input? Ctrl+Alt+F3 → yorha shell restart". Não destrava nada; some na primeira
  tecla. O tempo encurta com a mesma opção de teste da FR-072.

**As teclas depois de acordar** (emenda de 11.11, `fix-teclas-acordar`: no notebook do dono, com a NVIDIA, a tela de bloqueio
aparecia depois de acordar e nenhuma tecla chegava nela; só o `loginctl unlock-session` abria a sessão)

- **FR-078**: Quando a sessão perde o teclado e o recebe de volta com a tela trancada (a troca de VT que o `nvidia-sleep.sh` faz a
  cada suspensão, ou um Ctrl+Alt+F3 e a volta), as teclas MUST voltar a chegar no cartão, sem clique e sem mexer o ponteiro. O
  Hyprland entrega o teclado novo e as teclas pra superfície do bloqueio, mas o Qt deixa a janela inativa e sem item em foco;
  por isso o item das teclas retoma o foco assim que o perde, enquanto a sessão está trancada (como faz a tela de bloqueio do
  Serpantinum), e o log diz "the keys taken back". Nada disso destrava (Q2).

**Nunca dormir** (emenda de 12.11, `017-sem-suspensao`: o dono quer poder fechar a tampa e deixar o tempo passar sem a máquina
dormir, com tudo rodando por baixo do bloqueio; o desenho foi aprovado por ele em 12.11, D15)

- **FR-079**: SYSTEM › Power MUST ter a linha **Never sleep** (On/Off, padrão Off; `power.neverSleep`), logo abaixo de Suspend
  after, valendo na hora, com chave no `shell.json` e de volta ao padrão no `settings reset` (FR-065). A descrição MUST dizer o
  que muda e avisar da mochila: "The computer never sleeps on its own: idle time only locks and turns the screen off. On a
  laptop, closing the lid locks and turns the built-in screen off. Only on AC power: on battery, closing the lid still suspends.
  Plugged in it stays awake with the lid closed, so don't bag it like this. POWER › Suspend, a critical battery and overheating
  still put it to sleep." *(Texto revisto pela FR-090, 12.11.)* A linha vale também sem tampa (só o tempo sem uso muda) e não
  depende de capacidade do compositor.
- **FR-080**: Com Never sleep ligado, o tempo sem uso MUST NOT suspender: o monitor de Suspend after não existe enquanto o modo
  estiver ligado. Lock after e Screen off after continuam valendo (com o aviso e a ordem da FR-033 e da FR-034). A linha Suspend
  after MUST ficar esmaecida, mostrando "Never", com o motivo "Never sleep is on."; o valor escolhido antes MUST continuar gravado
  como estava e voltar a valer quando o modo desliga (Never não é gravado). Com o hypridle ou o swayidle rodando, o motivo da
  FR-054 vem antes.
- **FR-081**: Com Never sleep ligado (e na tomada, FR-090), o shell MUST segurar um inibidor do logind `handle-lid-switch` em modo `block` (`systemd-inhibit
  --what=handle-lid-switch --mode=block --who=YoRHa-Shell --why="Never sleep is on: closing the lid locks" cat`), um filho como o do
  atraso da FR-037: `cat` num pipe do shell, que termina com ele até num `kill -9`. Se o filho terminar sem ser pedido, o shell MUST
  pedir de novo em 1 s enquanto o modo estiver ligado. Desligar o modo MUST soltar na hora. Sem fixture nenhuma. Se o logind recusar
  (o polkit, `org.freedesktop.login1.inhibit-handle-lid-switch`), a linha MUST dizer isso na nota e o log escrever; o tempo sem uso
  continua sem suspender. O produto MUST NOT segurar `sleep`, `idle`, `shutdown` nem as teclas em `block`.
- **FR-082**: Com Never sleep ligado e a máquina na tomada (FR-090), a tampa fechando sem outra tela ligada e sem bind da pessoa MUST trancar a sessão com o corte
  (`Lock.lock("lid")`, com ou sem Lock before suspend) e, confirmado o bloqueio, apagar a embutida pelo adaptador (DPMS), sem
  suspender. O pedido de suspensão da FR-043 e a transmissão da FR-052 MUST NOT acontecer. Enquanto a tampa ficar fechada, a
  embutida MUST continuar apagada (FR-044): o que a acender (um mouse mexido, a volta de um sono, o Screen off after acendendo as
  telas dele) é desfeito em até 1 s. Abrir MUST acender a embutida, com a tela de bloqueio pedindo a senha. Vale também quando a
  última tela de fora sai com a tampa fechada e quando a sessão (ou o shell) começa com a tampa fechada (FR-045). Num compositor
  sem `sessionLock`, só apaga. Na bateria vale a regra do sistema, como com o modo desligado (FR-090).
- **FR-083**: Com Never sleep ligado e outra tela ligada, fechar a tampa MUST continuar sendo a FR-042 (só a embutida apaga, nada
  tranca, nada suspende). Com um bind de tampa da pessoa (FR-048, D2), o shell MUST segurar o inibidor (ele só tira a ação do
  próprio logind) e MUST NOT trancar nem apagar nada pela tampa: o bind dela roda como sempre, inclusive se ele suspender.
- **FR-084**: Com Never sleep ligado, Power › Lid closed MUST dizer o que acontece de verdade agora: sem outra tela, na tomada,
  "Lock only (on AC)", e na bateria a ação da regra do sistema com "(on battery)", ex. "Suspend (on battery)" (no valor e na linha
  WITHOUT do card); com outra tela, "Turn off this screen"; com o bind da pessoa, "Your config handles the lid.". A nota do card
  MUST ser, na tomada, "Never sleep is on: on AC power, with the lid closed and no other screen, this machine locks and stays awake.
  On battery it follows the system's rule." e, na bateria, "Never sleep is on, but this machine is on battery: closing the lid
  follows the system's rule. On AC power it locks and stays awake." (no lugar da nota da FR-047; o aviso do `deep` da FR-049
  continua quando o modo desliga). *(Revisto pela FR-090, 12.11: antes, "Lock only" e uma nota só.)*
- **FR-085**: Com Never sleep ligado, continuam suspendendo: POWER › Suspend e Hibernate, um `systemctl suspend` de qualquer
  programa, o bind da pessoa que suspende e a ação da bateria crítica do sistema (o UPower, que chama o logind direto). O
  inibidor é só da tampa, então nada disso passa por ele, e o shell não precisa soltar nada; Lock before suspend continua trancando
  antes (FR-037). O produto não tem suspensão de bateria própria: quem age é o UPower, pelo `upower.conf` da pessoa (na máquina do dono, lido
  em 12.11: `PercentageAction=2.0`, `CriticalPowerAction=Auto`). O "3%" da transmissão de exemplo é só texto de exemplo.
- **FR-086**: A emenda convive com a FR-047 assim: o produto continua sem editar o `logind.conf` ou qualquer arquivo de `/etc`; o
  inibidor é a interface que o logind oferece pra um ambiente gráfico cuidar da tampa (o GNOME e o KDE seguram o mesmo
  `handle-lid-switch` o tempo todo e aplicam a política deles), e o logind sempre respeita esse tipo de inibidor, com qualquer
  `LidSwitchIgnoreInhibited` (que só vale pros inibidores `sleep`, `idle` e `shutdown`). A regra do sistema continua sendo a que vale
  com o modo desligado (o padrão) e em qualquer instante em que o shell não está no ar. **Revisa a FR-037, a US5.5 e a SC-007:** o
  produto aparece com `block` na lista do logind só como `handle-lid-switch` e só com Never sleep ligado; nunca segura o sono
  (`sleep`) com `block`.
- **FR-087**: Ao subir, com Never sleep ligado, o shell MUST segurar o inibidor antes de qualquer outra coisa (e, com a tampa já
  fechada e sem outra tela, seguir a FR-082). O que acontece com a tampa fechada nos segundos entre a morte do shell e a volta é
  do logind (limite, nas notas da release).
- **FR-088**: O `lock dump` e o `lid dump` MUST ganhar `neverSleep: { on, holding, refused }` (e, pela FR-090, `onAC` no `lock dump`
  e no `logind dump`; `holds`, `lidHoldReason`, `power` e `thermal` no `lid dump`); o `idle dump`, `suspendOverridden`
  (o modo esmaece Suspend after) com `limits.suspend` nulo; o log MUST escrever quando o inibidor é segurado, solto, recusado e
  pedido de novo, e cada tampa tratada pelo modo ("lid: closed with Never sleep on: locking, built-in off, no sleep").

**O estado da tampa** (emenda de 12.11, `fix-tampa-estado`: no notebook do dono, na 0.0.9, o shell achou a tampa fechada com
ela aberta. Com Never sleep desligado ele pediu a suspensão com o dono usando a máquina; ligado, trancava e apagava a embutida
a cada destrave. A causa: o `nvidia-sleep.sh` troca pro VT 63 em toda suspensão, o Hyprland desliga o seat e devolve os
dispositivos depois, e o libinput não manda nada pra um switch de tampa que volta aberto. A tampa aberta com a máquina
dormindo nunca chegou ao Hyprland, e o `lid.json` ficou "fechada" das 08:51 até a tarde.)

- **FR-089**: A verdade da tampa MUST ser o `LidClosed` do logind (que o logind lê do próprio switch, como o ACPI). O lado do
  compositor continua dizendo qual é o switch, o bind da pessoa e a tela embutida, mas o "fechada" dele MUST NOT contrariar o
  logind:
  - no shell, a tampa conta como fechada só quando o logind diz fechada. Se o lado do compositor discordar por mais de 2 s, o
    log escreve uma linha ("lid: the compositor side says closed, logind says open; following logind"), e o `lid dump` ganha
    `logindRead`, `compositorClosed`, `disagree` e `disagreements`. O shell relê o `LidClosed` depois de cada volta de sono e
    quando o monitor do logind recomeça;
  - o pedido de suspensão da FR-043 e a tranca da FR-082 MUST NOT acontecer com o logind dizendo aberta. O pedido confere o
    `LidClosed` mais uma vez logo antes de chamar o `systemctl`;
  - o lado do compositor MUST conferir a memória com o logind ao subir e a cada reload (o `LidClosed` do ajudante, FR-045) e,
    enquanto achar a tampa fechada, a cada 3 s (`yorha displays lid`, um `busctl`, sem `hyprctl`). Fechada na memória e aberta
    no logind é a tampa abrindo: a embutida apagada pela tampa volta como no evento de verdade, e o `lid.json` diz
    `last.why = "logind"` e `reconciled`. A tampa fechada sem o evento (o caminho contrário) é vista no reload seguinte;
  - num lugar onde o logind não vê a tampa, ela não conta como fechada pro shell (o logind também não suspenderia por ela).

**Never sleep seguro** (emenda de 12.11, `017-never-sleep-seguro`: na 0.0.9, com Never sleep ligado, o dono fechou a tampa e pôs
o notebook na mochila; ele ficou acordado e superaqueceu. Era o comportamento desenhado, e o aviso no texto não protegeu. Na
pesquisa (logind, GNOME, KDE, macOS, Amphetamine, Windows, Noctalia, Omarchy), tampa fechada na bateria e sem outra tela suspende
quase sempre; ficar acordado de tampa fechada é coisa da tomada ou da dock. Nenhuma ferramenta de "manter acordado" lê a
temperatura. Aprovado pelo dono em 12.11.)

- **FR-090**: Com Never sleep ligado, a tampa fechada sem outra tela MUST ficar acordada só na tomada:
  - **a fonte** (`Battery.onAC`): o `OnBattery` do UPower quando o daemon dele existe; sem ele, as fontes `Mains` e `USB*` de
    `/sys/class/power_supply` (`online`), lidas a cada 3 s só com o modo ligado; sem nenhuma das duas (um desktop), conta como na
    tomada. O log escreve cada troca ("battery: on AC power"/"on battery");
  - **na bateria** o shell MUST NOT segurar o inibidor `handle-lid-switch` da FR-081: a tampa segue a regra do sistema (suspende),
    como com o modo desligado, e a FR-082 não vale (nem tranca pela tampa, nem apaga a embutida, nem segura o pedido da FR-043). O
    tempo sem uso continua sem suspender (FR-080), na tomada e na bateria: com a tampa aberta a máquina ventila;
  - **tirou da tomada com a tampa já fechada** (sem outra tela): o shell MUST soltar o inibidor na hora e, se o logind não
    suspender antes, pedir a suspensão pelo caminho da FR-043 em 2 s (no lugar dos 5 s, pra máquina estar dormindo em até ~5 s
    da saída do cabo; o pedido confere o `LidClosed` antes, FR-089), sem
    confiar no recheck do logind. Na bateria, com fonte conhecida, só a `HandleLidSwitch` decide o pedido. Voltar pra tomada com a
    tampa fechada (e a máquina acordada) segura o inibidor de novo e segue a FR-082;
  - **a guarda térmica**: só com o modo ligado e a tampa fechada sem outra tela (`Thermal.watching`), na tomada também, o shell MUST
    ler a cada 15 s (e logo ao fechar) `/sys/class/thermal/thermal_zone*/temp` com os `trip_point_*` de tipo `hot` e `critical`, e
    `/sys/class/hwmon/hwmon*/temp*_input` com o `temp*_crit`. O limite de cada sensor é o menor entre 90 °C e (o menor trip
    `hot`/`critical` dele − 10 °C); leituras fora de 0..150 °C e trips fora de 40..150 °C são ignorados. Um sensor no limite ou
    acima MUST fazer o shell pedir `systemctl suspend` (conferindo o `LidClosed`), qualquer que seja a regra da tampa, com uma
    linha no log e uma transmissão por fechamento: "The computer got too hot with the lid closed (N °C) and went to sleep.". Na
    máquina do dono (lido em 12.11): `acpitz` (trips 110/120 °C) e `coretemp` (crit 100 °C) → 90 °C; NVMe (crit 86,85 e 94,85 °C) →
    76,85 e 84,85 °C; a DDR5 (`spd5118`, crit 85 °C) → 75 °C; sem crit (`acer`, `iwlwifi`, `r8169`) → 90 °C. Só lê; não muda
    nada no `/sys`;
  - **a linha e o card**: o texto da FR-079 e os valores e notas da FR-084;
  - **pro lab** (só variáveis de ambiente, nunca no catálogo, como o `YORHA_IDLE_SCALE` da FR-072): `YORHA_POWER_SOURCE` é um
    arquivo com `ac` ou `battery` no lugar da fonte de verdade; `YORHA_THERMAL_ROOT` é uma pasta no lugar de `/sys` pra guarda e
    `YORHA_THERMAL_LIMIT` (°C) baixa todos os limites;
  - **o dump**: o `lid dump` ganha `neverSleep.holds` e `neverSleep.lidHoldReason` (`off`, `fixture`, `battery`, `refused`,
    `held`, `pending`), `power: { onAC, source }` (`upower`, `sysfs`, `test`, `none`), `thermal` (`watching`, `sensors`, `max`,
    `nearest`, `limit`, `over`, `list`) e `lastThermal`; o `lastAsk` ganha `why` (`lid`, `offAC` ou `thermal`).
  Fica de fora (só se o dono pedir): uma opção "permitir na bateria" com limite de carga.

**O teclado sempre na senha** (emenda de 15.11, `fix-foco-senha`: o dono, com o notebook e o Dell, "na tela de bloqueio do
sddm e no hyprlock tem que sempre o input da senha ficar em foco, ele nunca sai"; o "hyprlock" é esta tela, no SUPER+L)

- **FR-091**: Com a sessão trancada, o campo da senha MUST estar sempre com o teclado: qualquer tecla digitada entra no único
  estado da senha (o `Lock`), sem clique antes, com o ponteiro em qualquer tela e o cartão em qualquer uma. Nada tira o teclado
  dele: clique (esquerdo, direito, roda) no campo, no papel, no relógio, no cartão Status ou na barra de teclas; o ponteiro ou
  um clique na outra tela; a senha errada; a tela do cartão saindo ou uma tela nova entrando; a troca de VT e a volta (FR-078),
  também com o ponteiro na outra tela; os cortes (o `loginctl lock-session`, o tempo sem uso, o sono, a tampa) e as vistas
  refeitas depois de acordar (FR-075). Já era assim pelo desenho (toda superfície recebe as teclas e as entrega ao `Lock`,
  FR-060; o item das teclas retoma o foco a cada perda, FR-078), e a emenda o prova caso a caso no lab (`lab/check-017 --only
  foco`, na 0.57.2 do dono e na 0.56; nenhum caso falhou antes nem depois). Continuam, de propósito e já na spec: as teclas
  seguradas durante os triângulos de entrada (~0,3 s, FR-005), enquanto o PAM confere ("Checking…", US2.2) e no bloqueio por
  tentativas (o faillock, US2.3): o foco não sai, só a digitação espera. O login do SDDM tem a regra irmã (011 FR-043), e lá
  o teclado ia de fato pra tela errada com duas telas.

**A tampa**

- **FR-041**: "Outra tela" MUST querer dizer uma tela ligada além da embutida, no arranjo valendo (uma conectada e desligada na DISPLAYS
  não conta).
- **FR-042**: Com outra tela, fechar a tampa MUST apagar só a embutida, sem gravar nada no arranjo (018 FR-043), com os workspaces dela indo
  pra outra tela, e nada suspende. Abrir MUST devolver a embutida ao arranjo do conjunto, com os workspaces que eram dela (B9). Isso MUST
  funcionar com a sessão trancada e com o shell fora do ar.
- **FR-043**: Sem outra tela, fechar a tampa MUST seguir a regra do sistema pra tampa. No padrão do Arch (e na máquina do dono, lido em
  06.11: `HandleLidSwitch=suspend`, `HandleLidSwitchDocked=ignore`), o sistema suspende, e o produto só bloqueia antes (FR-037). Se a
  última outra tela sai com a tampa fechada, ou é desligada, MUST ser o mesmo caso: a embutida não acende, e, se o sistema não suspender
  sozinho em poucos segundos (B10), o produto pede a suspensão, desde que a regra do sistema pra tampa seja suspender ou hibernar.
- **FR-044**: Com a tampa fechada, o produto MUST NOT acender a embutida, nem pela regra da 018 FR-049. É a exceção à 018.
- **FR-045**: A sessão que começa com a tampa fechada (login, reload, o shell subindo) MUST seguir a mesma regra, desde o começo.
- **FR-046**: Power › Lid closed MUST virar uma linha de leitura (`sys.power.lid`), sem escolhas. O valor diz o que fechar a tampa faz
  agora: "Turn off this screen" com outra tela, ou a ação do sistema sem ela ("Suspend", "Hibernate", "Lock only", "Nothing"). O card diz
  os dois casos e o modo de sono (FR-049). Sem tampa, a linha MUST ficar apagada com "No lid on this machine." (019 FR-004).
- **FR-047**: O produto MUST NOT editar o `logind.conf`, o `sleep.conf` nem nada em `/etc` ou `/sys`. Se a regra do sistema não for a do
  dono, vale a do sistema, e a linha diz qual é. Com "Lock only" ou "Nothing" sem outra tela, o card MUST avisar que a máquina fica
  acordada com a tampa fechada.
- **FR-048**: Se o arquivo da pessoa já tem um bind de tampa, vale o dela (D2): o produto não apaga nada, e a linha diz que a config da
  pessoa cuida da tampa (B16).

**Dormir de verdade**

- **FR-049**: O card de Lid closed MUST mostrar o modo de sono do sistema. Se o sono profundo (`deep`) existe e não é o modo em uso, o card
  MUST avisar e Enter MUST copiar o comando que muda isso (B12 escolhe o comando; o candidato é um `MemorySleepMode=deep` em
  `/etc/systemd/sleep.conf.d/`). O texto MUST dizer pra testar na própria máquina, porque algumas não acordam bem do sono profundo. O
  produto nunca roda o comando. A máquina do dono está nesse caso (`[s2idle] deep`, lido em 06.11); se é isso que esquenta a mochila, só o
  teste no hardware diz.
- **FR-050**: Bloquear e fechar a tampa MUST terminar com a máquina dormindo. O produto MUST cumprir a parte dele: não segurar o sono
  (FR-037), bloquear rápido e suspender no caso da FR-043.
- **FR-051**: Se a B12 mostrar que a medida do sono do hardware é confiável, o produto MUST, ao acordar, dizer numa transmissão quando a
  máquina não chegou ao sono do hardware, e o card de Lid closed MUST mostrar a última medida. Se não for confiável, o produto não mede, e
  as notas da release dizem.
- **FR-052**: Se a tampa ficou fechada sem outra tela e a máquina não suspendeu, o produto MUST dizer numa transmissão, ao abrir, que ela
  não dormiu e quem segurou (a lista de bloqueios do logind, como a POWER já lê).

**Convivência**

- **FR-053**: O produto MUST NOT editar a config de outro bloqueador ou de outro contador (hyprlock, hypridle, swayidle) nem depender
  deles.
- **FR-054**: Com o hypridle ou o swayidle rodando, Screen off after, Lock after e Suspend after MUST ficar apagadas, com o motivo
  ("hypridle is handling idle time."), e o produto MUST NOT contar tempo. Elas voltam a valer quando ele para.
- **FR-055**: O Hyprland 0.57 **não** recusa um segundo bloqueador (B4; reescrita na junção, contradição 8 do plano). O produto MUST
  conferir antes de trancar (um `hyprlock`, `swaylock`, `gtklock` ou `waylock` vivo, ou o `LockedHint` da sessão ligado por outro) e
  MUST NOT trancar por cima de outro: fica em `heldByOther`, não mostra nada, não tenta de novo enquanto o outro tranca, e escreve no log.
  Com a opção de restaurar ligada (FR-019), um segundo bloqueador aberto depois do produto toma a tela sem matar ninguém; com ela falsa, o
  shell morreria. Se os dois pedirem no mesmo instante, fica o último, com uma tela de bloqueio só; esse limite vai pras notas da release.
- **FR-056**: Lock before suspend MUST continuar valendo com outro bloqueador: se ele tranca primeiro, o produto solta o sono na hora.

**Duas telas**

- **FR-058**: Toda tela MUST ficar coberta, inclusive uma ligada com a sessão trancada, desde o primeiro quadro.
- **FR-059**: O cartão Authentication e o Status MUST ficar na tela que tinha o foco quando a sessão trancou. Eles MUST NOT seguir o
  ponteiro, um clique ou o foco do teclado.
- **FR-060**: As teclas MUST chegar no cartão com o ponteiro em qualquer tela (B14).
- **FR-061**: As outras telas MUST mostrar o papel e o relógio: o cabeçalho, o relógio, a data e a marca, sem os cartões e sem a barra de
  teclas.
- **FR-062**: Se a tela do cartão sai (cabo, tampa, desligada), o cartão MUST passar pra uma que sobrou, a primeira na numeração da 018, com
  o que foi digitado e o estado da conferência. Quando ela volta, o cartão MUST ficar onde está.
- **FR-063**: Cada tela MUST desenhar no tamanho do jogo pela altura dela.

**Opções, o arquivo e a primeira vez**

- **FR-064**: SYSTEM › Power MUST ter Lock clock (Big, Small, None; padrão Big) e Lock information (Recommended, Minimum, None; padrão
  Recommended), valendo na hora. As outras alternativas do protótipo ficam fixas nas escolhas do dono (P2).
- **FR-065**: As linhas do produto desta spec MUST ter chave no `shell.json` e seguir a regra do arquivo da 019 (FR-041): o valor do menu
  vale até a pessoa editar aquela chave. `settings reset` MUST voltar só essas linhas ao padrão.
- **FR-066**: Os padrões MUST valer da primeira vez que o produto é instalado (o Never da máquina sem bateria é decidido nessa hora). Um
  update que mude um padrão MUST NOT mudar a máquina de quem já instalou.
- **FR-067**: O produto MUST NOT trazer programa novo pra `system/deps`.

**Adaptador, fixtures e testes**

- **FR-070**: O que depende do compositor (trancar, apagar a tela, a tela em foco, a tampa) MUST passar pelo adaptador, com as capacidades
  `sessionLock`, `screenPower` e `lidSwitch`. Num compositor sem a capacidade, a linha some (019 FR-045). **Exceção à 019 FR-044:** apagar e
  acender a embutida pela tampa roda dentro do compositor, sem o shell, como a 018 FR-061. Só o Hyprland entra na 0.1.0.
- **FR-071**: Os domínios de fixture MUST cobrir: o estado do cartão, a tampa (sem tampa, aberta, fechada, com outra tela), os modos de
  sono, a medida do último sono, a bateria, o hypridle rodando e o outro bloqueador. Com fixture, nada tranca, destrava, chama o PAM,
  apaga a tela nem suspende.
- **FR-072**: Os tempos sem uso MUST poder ser encurtados por uma opção de teste do lab, que nunca existe no catálogo.
- **FR-073**: `yorha ipc lock dump` MUST dar o estado pros testes: trancada (e se o compositor confirmou), quem tranca, a tela do cartão, o
  estado do cartão, quantos caracteres, o tempo travado que falta, os tempos sem uso, os pedidos pra tela não apagar que o produto vê, a
  tampa, o modo de sono e a última medida. Nunca a senha.
- **FR-074**: O shell MUST escrever no log cada troca de estado, sem a senha, e sem erro de QML num ciclo normal.

### Key Entities

- **Sessão trancada**: o estado que o compositor confirma, o `LockedHint` do logind e quem tranca (o produto ou outro).
- **Cartão**: o estado da conferência (pronto, digitando, conferindo, senha errada, travado), o que foi digitado (só na memória) e a tela
  em que está.
- **Contador sem uso**: os quatro tempos (aviso, bloquear, apagar, suspender), parados enquanto um programa pede pra tela não apagar.
- **Tampa**: aberta ou fechada, se a máquina tem uma, e o que a regra do sistema faz com ela em cada caso.
- **Modo de sono**: os modos que o sistema oferece, o que está em uso, e a última medida, quando confiável.
- **Linhas do produto**: Screen off after, Lock after, Suspend after, Never sleep (emenda de 12.11), Lock before suspend, Lock
  clock, Lock information.
- **Inibidor da tampa** (emenda de 12.11): o filho `systemd-inhibit --what=handle-lid-switch --mode=block`, vivo enquanto Never
  sleep está ligado e o shell no ar; se o logind recusou.

### O que o plano precisa provar antes (sondagens)

Na VM, no Hyprland 0.56.2 e no 0.57, sem o shell quando der, como a `prova-base` da 019.

| # | Pergunta | Se não der |
|---|---|---|
| B1 | O `WlSessionLock` do Quickshell 0.3 cobre todas as telas em menos de 1 s e cria a superfície de uma tela nova? O compositor confirma o bloqueio sem nenhuma tela ligada? | O plano muda como cobre; sem tela, volta pro dono |
| B2 | Com `misc:allow_session_lock_restore` no arquivo do produto, o shell reiniciado tranca de novo? O que aparece até lá? | Só o caminho do TTY, dito no README |
| B3 | Como o shell ouve o logind (`Lock`, `Unlock`, `PrepareForSleep`) e segura o atraso sem programa novo? Como sabe, ao subir, que a máquina dormiu sem ele? | O plano escolhe outro caminho; a FR-040 vira limite |
| B4 | No Hyprland, o segundo bloqueador recebe a recusa (`finished`), nos dois sentidos, com o hyprlock? | Volta pro dono |
| B5 | Qual serviço do PAM (`login`, um arquivo na pasta do produto)? O `faillock` conta e trava num bloqueio sem root (os arquivos são do usuário, mas a pasta é do root)? Que texto chega, e dá pra saber quanto falta? | FR-014: o shell conta com os números do `faillock.conf` |
| B6 | Que pedidos de "não apagar" o monitor de ociosidade vê: os do Wayland, os do logind (`systemd-inhibit --what=idle`), os do D-Bus (`org.freedesktop.ScreenSaver`, que ninguém atende sem o hypridle)? | O que não for visto vai pras notas da release |
| B7 | Apagar e acender a tela pelo adaptador; uma tecla acende com o shell fora do ar? | O shell acende ao subir; o resto é limite |
| B8 | Uma tampa falsa por `uinput` na VM é vista pelo logind e pelos binds `switch:` do Hyprland? | A tampa só por fixture, e o resto na lista do dono |
| B9 | Apagar a embutida dentro do compositor, sem o shell, com a sessão trancada; o estado da tampa ao começar a sessão; os workspaces voltam ao abrir? | Volta pro dono |
| B10 | Com a tampa fechada, o logind suspende sozinho quando a última tela de fora sai? Em quanto tempo? | O produto pede a suspensão (FR-043) |
| B11 | A VM suspende e acorda (S3 ou s2idle no QEMU com OVMF, acordar pelo QMP), e o `lab/burst` captura depois? | O sinal de dormir por fixture, e o sono na lista do dono |
| B12 | A medida do sono do hardware (`/sys/power/suspend_stats/last_hw_sleep`) diz algo no `s2idle` e no `deep`? Qual comando do `deep` copiar? | Sem medida (FR-051), e o comando fica o candidato |
| B13 | Os triângulos de entrada numa camada por cima, sem um quadro do desktop entre eles e o bloqueio, com as teclas presas; os de saída depois de destravar | Volta pro dono, com o corte no lugar |
| B14 | No Hyprland, o teclado vai pra superfície de bloqueio da tela do ponteiro? As teclas chegam no cartão de qualquer tela? | O plano encaminha as teclas |
| B15 | Como saber que o hypridle ou o swayidle está rodando, e que outro bloqueador tranca a sessão | O plano escolhe |
| B16 | Como saber que o arquivo da pessoa tem um bind de tampa ou muda `allow_session_lock_restore` (a mesma técnica da 018 S1) | Sem detecção, os dois binds valem, e as notas dizem |

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Em 20 bloqueios por `loginctl lock-session`, pelo tempo e por fixture de suspender, toda tela fica coberta em menos de 1 s, e
  nenhuma captura (uma a cada 0,25 s) mostra o desktop depois do pedido. Em 20 pelo menu, a cobertura termina em menos de 1 s, e nenhuma
  captura depois dos triângulos mostra o desktop. **Evidência:** `lab/burst`, tempos, nos dois perfis.
- **SC-002**: 20 de 20 desbloqueios com a senha certa voltam com as janelas no lugar, e 20 de 20 tentativas erradas são recusadas com a
  mensagem. **Evidência:** `results.txt`, dump.
- **SC-003**: As tentativas travadas aparecem com o tempo que falta, e a senha certa desbloqueia depois. **Evidência:** dump, `faillock`.
- **SC-004**: Em 5 quedas do shell com a sessão trancada, nenhuma captura mostra o desktop, e a tela de bloqueio volta em até 10 s.
  **Evidência:** `lab/burst`, tempos.
- **SC-005**: Com os tempos encurtados, cada ação sem uso (aviso, bloquear, apagar, suspender) acontece no tempo, com no máximo 5 s de
  diferença, e nenhuma acontece com cada pedido de não apagar que a B6 confirmou. **Evidência:** tempos em `results.txt`.
- **SC-006**: Se a B11 provar, em 10 suspensões da VM com Lock before suspend ligado, nenhuma captura depois de acordar mostra o desktop.
  **Evidência:** `lab/burst`.
- **SC-007**: Em nenhuma rodada o produto aparece com `sleep` em `block` no `systemd-inhibit --list`; com `handle-lid-switch` em
  `block`, só nas rodadas com Never sleep ligado (FR-086). **Evidência:** a lista gravada a cada segundo.
- **SC-008**: Com duas telas, as duas ficam cobertas, o cartão fica na tela do foco depois de cliques e do ponteiro na outra, e muda de
  tela só quando a dele sai. **Evidência:** dump, screenshots das duas.
- **SC-009**: Cada caso da tampa da User Story 6 dá a ação certa, na VM (B8) ou por fixture. **Evidência:** `results.txt`.
- **SC-010**: Em 10 ciclos de bloquear e desbloquear, o log não tem erro de QML, e a senha de teste não aparece em log, dump, arquivo
  de estado nem linha de comando. **Evidência:** a busca, o log.
- **SC-011**: As capturas de cada estado das fixtures saem iguais em duas rodadas, nos dois perfis, e o dono aprova contra o protótipo.
  **Evidência:** `lab/diffshot`, a aprovação.
- **SC-012**: A lista de hardware fica com o dono, marcada item por item, e nenhum item se diz pronto sem ele (P1). **Evidência:** a lista
  na entrega.
- **SC-014** *(emenda de 12.11)*: Com Never sleep ligado, em 3 fechamentos da tampa falsa de 1 min sem outra tela, a
  `suspend_stats/success` não muda, a sessão tranca e a embutida apaga em todos; com o modo desligado, a mesma tampa suspende. Depois
  de 3 `kill -9` do shell, o inibidor volta em até 5 s cada vez. **Evidência:** `results.txt`, a lista gravada, dump.
- **SC-015** *(emenda de 12.11, FR-090)*: Com Never sleep ligado, a tampa falsa fechada na bateria (de teste) suspende; na tomada,
  não; tirar da tomada com a tampa fechada suspende em até ~5 s (com o pedido da FR-043 no log) e a `suspend_stats/success` sobe;
  um sensor de teste acima do limite com a tampa fechada na tomada suspende em até 15 s. **Evidência:** `results.txt`, a lista,
  o `lid dump`, o log.
- **SC-013**: A `check-017` e as 003, 007, 008, 018 e 019 passam em 1080 e em 1,25, nas duas versões do Hyprland, com o log sem WARN nem
  ERROR, cada rodada medida. **Evidência:** `results.txt`, log, resumo do `lab/perf`.

### A lista do dono (hardware)

1. Fechar a tampa sem o Dell, com a tela bloqueada e sem: a máquina suspende, e a medida do sono (se a B12 deixar) diz que dormiu. A
   mochila fica fria.
2. Fechar a tampa com o Dell: só a tela do notebook apaga, as janelas vão pro Dell, e voltam ao abrir.
3. Desplugar o Dell com a tampa fechada: bloqueia e suspende.
4. Ligar e logar com a tampa fechada, com o Dell e sem.
5. O aviso do sono profundo, o comando copiado, e o notebook acordando do `deep` (o risco da NVIDIA não está provado; é isto que prova).
6. A senha da sua conta, a trava do `faillock`, o Caps Lock físico.
7. O padrão de Suspend after com a bateria de verdade.
8. Notebook 1,25 + Dell 1: o cartão fica na tela do foco.
9. O vídeo no navegador segurando o apagar.
10. Never sleep: a tampa fechada 1 min sem o Dell, no modo seguro, acorda trancada sem ter suspendido (emenda de 12.11).

## Assumptions

- **Público:** o da 015 (Arch, Hyprland 0.56+ com config em Lua). Niri e Mango depois (019).
- **O usuário da sessão** é quem desbloqueia. Não há "Other user…".
- **O Quickshell 0.3** traz o bloqueio de sessão, o monitor de ociosidade e o PAM (lido nos tipos instalados, 0.3.1).
- **A regra do sistema pra tampa** é a do logind. No Arch, o padrão já é a regra do dono (suspender sem outra tela, ignorar com outra).
  Por isso a parte de suspender pode não precisar de nada do produto. O que o logind faz quando a última tela sai com a tampa fechada é a
  B10.
- **Os números do protótipo** (os tempos das animações, o 60% do aviso, os 10 s) valem até o plano medir.
- **Nada roda na máquina do dono.** Os fatos dela nesta spec foram lidos, só leitura, em 06.11.
- **Fora desta spec:** o agente de polkit (a outra metade da U5), digital e outros jeitos de entrar, trocar de usuário, botões de energia
  na tela de bloqueio, notificações, música e OSD por cima do bloqueio, um papel de parede próprio, usuários sem senha, perfis de energia
  e o que fazer com o carregador ligado ou não.
- O plano técnico pode mudar nomes de chaves e de arquivos; os comportamentos e as evidências, não.

## Decisões do dono

- **D1.** Entra na 0.1.0 e passa pelo adaptador, como o resto. O plano parte da `019-sistema-real`.
- **D2.** O bloqueio tranca de verdade, com o bloqueio seguro do próprio shell, não o hyprlock. A queixa: bloquear e fechar a tampa deixa
  o notebook quente na mochila.
- **D3.** Escolhas do protótipo (03.11): direção A (Login); relógio grande; informações recomendadas (bateria, transmissões, hora do
  bloqueio); a senha em quadrados, um por caractere; entrada com triângulos só no bloqueio manual (por tempo ou ao suspender, o corte,
  sem janela destravada); saída com triângulos; senha errada com a interferência do boot, não o rasgo do login; sem véu ao digitar; sons
  de erro e de Enter ligados; aviso antes do bloqueio por tempo: escurecer e contar; a outra tela com papel e relógio; movimento reduzido
  respeitado. Nenhum som de digitação, nunca, nem como opção.
- **D4.** Duas telas: o cartão fica na tela que tinha o foco ao bloquear e não segue o ponteiro. Se essa tela sai, ele vai pra uma que
  sobrou.
- **D5.** A tampa: "se tem tela conectada, quando fechar a tampa só desativa o monitor do notebook. se não tiver, quando fechar a tela
  entra tudo em suspensão profunda."
- **D6.** O sono profundo: o produto nunca muda o modo de sono do sistema. A linha mostra o modo e, com o `deep` disponível e fora de uso,
  avisa e oferece o comando. Bloquear e fechar a tampa têm que terminar com a máquina dormindo.
- **D7.** Screen off after e Suspend after com o monitor de ociosidade do Quickshell, sem programa novo e sem o hypridle. Os tempos e o
  resto da FR-030 são padrão do coordenador, que o dono pode mudar ao revisar.
- **D8.** O produto tem o próprio bloqueio e não edita a config de ninguém (a pergunta da FR-002 do rascunho).
- **D9.** "Vale pra todas" (019 D2) e "o produto só muda alguma coisa da primeira vez que ela é nova".
- **D10.** Os textos "LOCKED -Session" e "SESSION LOCKED", em inglês: padrão do coordenador, que o dono vê na revisão.
- **D11 (09.11, P1 superada).** O dono usa o YoRHa-Shell todo dia no notebook dele (NVIDIA; eDP-1 2560x1600@240 em 1,25 + Dell
  DP-2 1920x1080@100; systemd-boot com UKI; `[s2idle] deep`; logind no padrão, `HandleLidSwitch=suspend`,
  `HandleLidSwitchDocked=ignore`) e recebe cada merge pelo `yorha update` de um canal local. As provas de hardware (tampa, sono,
  `deep`, bateria, duas telas) são dele, a cada entrega, com uma lista curta. Não há rodada separada antes da release pra 017.
- **D12 (09.11, P2).** Só Lock clock e Lock information viram opções no SYSTEM, como recomendado.
- **D13 (09.11).** O Serpantinum saiu da máquina do dono. Hoje SUPER+L e a tecla de energia rodam `hyprlock` (sem
  `hyprlock.conf`), não há hypridle, nada tranca sozinho, e o `hyprpolkitagent` sobe pela config dele. O produto não edita essa
  config: o plano dá ao dono as linhas pra ele trocar.
- **D14 (09.11, as perguntas do plano).** Q1: o arquivo do produto liga `allow_session_lock_restore` (aceita). Q2: **nenhum
  `yorha unlock`** (rejeitada): "não acho uma boa ideia isso. yorha unlock.... talvez abra uma brecha... melhor não fazer". O
  produto não tem comando que destrave sem a senha; o caminho do TTY é a FR-021. Q3: os pedidos de não apagar por D-Bus ficam
  fora da 0.1.0, com uma linha nas notas da release e o vídeo no navegador na lista do dono (aceita). Q4: a frente C espera a
  018 na `main` (aceita).
- **D15 (12.11, Never sleep).** Pedido do dono, desenho aprovado: uma linha nova em Power, Never sleep, On/Off, padrão Off. Ligada,
  o tempo sem uso só tranca e apaga a tela, fechar a tampa tranca e apaga a embutida, e tudo continua rodando por baixo. Continuam
  valendo o Suspend do menu e a suspensão da bateria crítica. O mecanismo da tampa é um inibidor `handle-lid-switch` do logind
  segurado pelo shell, sem editar a config de ninguém. As escolhas do coordenador (Suspend after esmaecida em Never; com outra tela
  nada muda; o bind da pessoa vence; o shell não solta nada pela bateria) estão em `plano-sem-suspensao.md`, pro dono revisar.
