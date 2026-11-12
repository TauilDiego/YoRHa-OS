# Plano curto: Never sleep (emenda de 12.11, FR-079 a FR-088)

**Branch**: `017-sem-suspensao`, criada a partir da `fix-bloqueio-acordar` (604bac6: U70 + FR-078, ainda fora da `main`), porque
mexe nos mesmos `Idle`, `Logind` e `Lid`. Lab: `lab-017-sem-suspensao`, criada a partir da `lab-fix-bloqueio-acordar`, que já tem a
`check-017` com a tampa falsa, o `vm_sleep_wake` e a VGA padrão. Quando a `fix-bloqueio-acordar` entrar na `main`, esta branch é
rebaseada nela antes do merge.

## As decisões (do coordenador; o dono revisa)

| # | Pergunta | Decisão | Por quê |
|---|---|---|---|
| N1 | A linha Suspend after com o modo ligado | **Fica esmaecida, mostrando "Never", com o motivo "Never sleep is on."** O valor gravado não muda e volta ao desligar. | É o mesmo visual da FR-054 (o hypridle): a pessoa vê por que a linha não vale e onde foi parar o tempo dela. Sumir com a linha confunde ("onde está meu Suspend after?") e mexe na rolagem da coluna. Gravar Never perderia o valor. |
| N2 | A bateria crítica | **O shell não solta nada.** O inibidor é só `handle-lid-switch`: ele tira a ação da tampa do logind e nada mais. A ação da bateria crítica é do UPower (`upower.conf` da pessoa), que chama o logind direto (`Suspend`/`HybridSleep`/`Hibernate`), e isso não passa por um inibidor de tampa. O mesmo vale pro Suspend do menu e pro `systemctl suspend`. | Não há nada a soltar, e não há corrida. O produto não tem suspensão de bateria própria. Na máquina do dono (12.11): `PercentageAction=2.0`, `CriticalPowerAction=Auto` (não 3%; o "3%" é só o texto da transmissão de exemplo). Aprovado pelo dono em 12.11. |
| N3 | A FR-047 ("a regra do sistema sempre vence") | **Continua valendo como "o produto não edita arquivo nenhum".** O inibidor é a interface do logind pra isso, a mesma que o GNOME (`gsd-power`) e o KDE (PowerDevil) seguram o tempo todo. Os inibidores de tampa valem com qualquer `LidSwitchIgnoreInhibited`. Desligado (o padrão) ou com o shell fora do ar, a regra do sistema volta na hora. A FR-037, a US5.5 e a SC-007 ganham a exceção: `block` só como `handle-lid-switch` e só com o modo ligado. | A pessoa escolheu, na linha do produto, uma coisa que o logind deixa o ambiente gráfico escolher. |
| N4 | O bind de tampa da pessoa (`Lid.personBind`) | **O shell segura o inibidor, mas não tranca nem apaga nada pela tampa:** o bind dela roda como sempre, inclusive se suspender. A linha diz "Your config handles the lid." | D2: a config da pessoa vence. O inibidor só tira a ação do próprio logind (um bind que só tranca deixava a máquina suspender pelo logind; com o modo, deixa de suspender, que é o que ela pediu). |
| N5 | A tampa com outra tela ligada | **Nada muda (FR-042):** só a embutida apaga, nada tranca. | Na mesa com o Dell, fechar a tampa e ser trancado seria um passo atrás. O modo é sobre não dormir, e com outra tela já não dorme. |
| N6 | Máquina sem tampa | **Só o tempo sem uso muda.** O inibidor é segurado assim mesmo (não custa nada e evita depender de saber se há tampa). Lid closed continua apagada. | Simples, e a VM é esse caso. |
| N7 | Onde fica a linha | Logo abaixo de Suspend after. | Lida de cima pra baixo: o tempo de suspender, e o que o anula. |

## Arquivos a mexer (fase 2)

| Arquivo | O quê |
|---|---|
| `shell/services/Settings.qml` | A chave `power.neverSleep` (`bool`, `fallback: false`, `config: ["power", "neverSleep"]`) e `powerNeverSleep` |
| `shell/fixtures/settings-default.json` | A linha `never-sleep` (`toggle`, `setting: power.neverSleep`) abaixo de `suspend`; em `suspend`, `"overriddenBy": "power.neverSleep"` |
| `shell/services/SettingsModel.qml` | O `overriddenBy`: esmaecer com o motivo, mostrar o último valor (`Never`), sem gravar; o `toolReason` vem antes. A validação do catálogo aceita o campo |
| `shell/strings/Strings.qml` (`PowerStrings`) | `labels`/`descs` de `power.neverSleep` (a descrição da FR-079), `neverSleepOn` ("Never sleep is on."), `neverSleepNote` (FR-084), `lidHoldRefused` ("The system didn't let YoRHa-Shell hold the lid: closing it still follows the system's rule.") |
| `shell/services/Logind.qml` | O segundo filho, `lidHold`: `["setpriv", "--pdeathsig", "TERM", "systemd-inhibit", "--what=handle-lid-switch", "--mode=block", "--who=YoRHa-Shell", "--why=Never sleep is on: closing the lid locks", "cat"]`, `stdinEnabled: true`; `lidHoldWanted`, `holdingLid`, `lidHoldRefused`, o pedido de novo em 1 s (como o `holdAgain`), uma recusa logo ao nascer (código ≠ 0 em menos de 1 s) vira `lidHoldRefused` sem laço; segurado no `start()` antes do resto (FR-087), solto no `stop()`; no `dump()` |
| `shell/services/Idle.qml` | `suspendOverridden`; `limits.suspend` nulo com ele; `keepOff(name)`/`releaseOff()` e a lista que `resumed()`, `turnOn()` e `lightAll()` pulam (FR-044, FR-082); no `dump()` |
| `shell/services/Lid.qml` | `neverSleep`; `action` → `lockOnly` com o modo (sem outra tela, sem bind); `staysAwake` e `note()`; `askForSleep()` e `sayDidNotSleep()` saem cedo com o modo; o `lockOnLid` (tranca com `Lock.lock("lid")`, apaga a embutida no `lockConfirmed`, ou em 1,5 s como o `offAfterLockTimer`; acende ao abrir); o guarda que reapaga a embutida em até 1 s quando ela acende com a tampa fechada (no `Idle.resumed` e numa releitura do `screenPowerStates` a cada 1 s só enquanto `lockOnLid`); no `dump()` |
| `shell/services/SysPower.qml` | Nada além do que já delega ao `Lid` (o valor e a nota mudam lá) |
| `shell/shell.qml` | `neverSleep` no `lock dump` (já monta `lid` e `idle` dos serviços) |
| `README.md` | Uma frase em "A tela de bloqueio": o que o Never sleep faz e o aviso da mochila |

**O que se reaproveita:** o padrão do filho `delay` do `Logind` (pipe + `setpriv`, pedido de novo, log); o caminho "tranca e
depois apaga" do `Idle` (`pendingOff`, `offAfterLockTimer`, `onLockConfirmed`); o `Lock.lock("lid")`, que já existe no contrato;
o `aloneClosed` do `Lid` (que já cobre a última tela de fora saindo e a sessão começando fechada); o esmaecer com motivo da
FR-054 no `SettingsModel`; a `inner` do `Compositor.lidState`. Nenhum programa novo (FR-067): `systemd-inhibit` e `setpriv` já
são usados.

## Sondagens antes do código (na VM, com a tampa falsa)

| # | Pergunta | Se não der |
|---|---|---|
| S1 | O logind recusa o `handle-lid-switch` em `block` pra uma sessão ativa sem root (o polkit do Arch, `allow_active`)? O `hold_lid` do lab roda com `sudo`; aqui é o usuário. | A nota da FR-081 e o caminho sem tampa; volta pro dono |
| S2 | Com o inibidor do usuário e a tampa falsa fechada, o logind não suspende (journal: "Lid closed" sem "Suspending")? E quando o inibidor some com a tampa ainda fechada (o shell morrendo), o logind suspende na hora, depois de um tempo ou só na próxima mudança? | Documenta o que for no limite da FR-087 |
| S3 | A embutida em DPMS off com a tampa fechada e a sessão trancada: o `mouse_move_enables_dpms` acende? Em quanto tempo o guarda reapaga? | Se piscar muito, desligar a embutida pelo lado do compositor (como o `offByLid` com outra tela) em vez de DPMS: volta pro dono antes |

## Testes de lab

Tudo dentro de `lab/perf begin "017 never sleep: <bloco>"` … `lab/perf end --result …`, com o resumo do relatório na entrega.
**No máximo 2 VMs**, cada uma `NIER_LAB_CPUS=4 NIER_LAB_MEM=4G`, ambas com **`lab/up --stdvga`** (a VGA padrão, onde a imagem
volta depois de uma suspensão de verdade, B11 resolvida em 11.11). VM 1: Hyprland 0.56.2 (`hypr-iso`); VM 2: 0.57 (`hypr-057`).

**Bloco novo da `check-017`: `nunca-dormir`** (`lab/017/block-nunca-dormir.sh`, `--only nunca-dormir`). Sem fixture, com a tampa
falsa (`tampa close|open`), a tela da VM como embutida (`YORHA_LID_OUTPUT=Virtual-1`, como o bloco `tampa`), `YORHA_IDLE_SCALE` pra
encurtar os tempos, e **sem** `hold_lid` nem `hold_sleep` (eles mascarariam o inibidor do produto): a VM pode suspender de
verdade, e a prova é a `/sys/power/suspend_stats/success` antes e depois. A lista do logind gravada a cada segundo
(`inhibit_list_every_1s`) durante o bloco todo.

| Caso | Passos | PASS quando |
|---|---|---|
| `nd-linha` | `settings set power.neverSleep true`; `settings dump` | Suspend after em `dimmed` com o motivo, mostrando Never; o `settings.json` com o valor de antes; Lid closed "Lock only" (com a tampa falsa) |
| `nd-inibidor` | Com o modo ligado | A lista tem `YoRHa-Shell` com `handle-lid-switch` `block`; nunca `sleep` `block` (FR-086, SC-007) |
| `nd-tampa` (US11.1) | Sem outra tela, a tampa fecha, 60 s, abre; 3 vezes | A contagem igual; `lock dump` trancado com `source lid`; `dpmsStatus` 0 na embutida durante; nenhuma transmissão "didn't sleep"; nenhum "asking logind to suspend" no log; ao abrir, `dpmsStatus` 1 e a tela de bloqueio (`lab/shot`) |
| `nd-mouse` (S3) | Tampa fechada, `lab/key` mexe o ponteiro | A embutida volta a `dpmsStatus` 0 em até 1 s |
| `nd-ultima-tela` (US11.9) | Com uma `headless`, a tampa fecha (nada tranca), a `headless` sai | A embutida não acende, a sessão tranca, a contagem igual |
| `nd-outra-tela` (US11.8) | Com a `headless`, a tampa fecha | Só a embutida apaga, `lock dump` aberto |
| `nd-sem-uso` (US11.3) | Lock after 1m, Screen off 2m, Suspend after 5m, `YORHA_IDLE_SCALE=10`; parada 45 s | `idle dump` com `lock` e `off` em `events`, sem `suspend`; a contagem igual |
| `nd-desliga` (US11.5) | `settings set power.neverSleep false`; a tampa fecha sem outra tela | O inibidor some da lista em até 2 s; a VM suspende (a contagem sobe 1), acorda pelo QMP, trancada; Suspend after volta ao valor de antes |
| `nd-reinicio` (US11.6) | Modo ligado, tampa aberta, `pkill -9 -x qs`, 3 vezes | O inibidor some e volta em até 5 s depois da subida, cada vez; nenhum `systemd-inhibit` órfão (`pgrep -a systemd-inhibit`) |
| `nd-reinicio-fechada` (S2, informativo) | Modo ligado, tampa fechada, `pkill -9 -x qs` | `info` com o que o logind fez (a contagem, o journal); a sessão volta trancada |
| `nd-menu` (US11.7) | Modo ligado, `systemctl suspend` (o caminho do Suspend do menu) | A contagem sobe 1, acorda trancada |
| `nd-sem-tampa` (US11.12) | Sem a tampa falsa | Lid closed apagada; só o `idle` muda |
| `nd-recusa` | Uma regra polkit de teste na camada descartável negando `inhibit-handle-lid-switch` | `neverSleep.refused` não vazio, a nota na linha, sem laço no log |

**Os blocos de antes, de novo** (o modo desligado não pode mudar nada): `--only contrato,sem-uso,sono,tampa,acordar,vt-sono`, e
a `check-019` (o catálogo ganhou uma linha). O `tampa` usa `hold_lid` e continua igual. Log sem WARN nem ERROR de QML.

**Perfis:** o bloco `nunca-dormir` só em 1080 nas duas VMs (a lógica não depende da escala); os blocos de antes em 1080 e 1,25
como sempre. Screenshots de Power com o modo ligado e desligado nos dois perfis, pro antes/depois no Chrome do dono.

## O que fica com o dono

O item "Never sleep" do `TESTES-DO-DONO.md`, no modo seguro: a tampa fechada 1 min com o modo ligado acorda trancada sem ter
suspendido (`/sys/power/suspend_stats/success` igual), e desligar devolve o sono.

## Resultado das sondagens (12.11, U74, VM `t-u74-56`, Hyprland 0.56.2, `--stdvga`)

- **S1:** o logind aceita o `handle-lid-switch` em `block` do shell (usuário `arch`, sessão gráfica ativa), na lista em ~250 ms.
- **S2:** com a tampa fechada e o modo ligado, um `kill -9` do shell solta o inibidor, e o logind suspende a VM logo em seguida
  (contagem 0→1); ao acordar, a sessão volta trancada e o shell novo segura o inibidor de novo. É o limite da FR-087, como previsto.
- **S3:** com a tampa fechada, mexer o mouse acende a embutida (o `mouse_move_enables_dpms` do Hyprland) e o guarda apaga de novo
  em 0,6 a 0,9 s (4 de 5 movimentos acenderam). **Pisca** por baixo da tampa; vai pro coordenador decidir se fica assim (dentro
  do 1 s da FR-082) ou se a embutida passa a ser desligada pelo lado do compositor.
- **A recusa do polkit (FR-081):** uma regra de teste negando `org.freedesktop.login1.inhibit-handle-lid-switch` (com o polkit
  reiniciado) não fez o logind recusar o inibidor do shell na VM, nas duas versões. O caminho da recusa (a nota na linha, sem
  laço) está no código, mas fica sem prova de lab.
- **Regressão:** Lid closed passou a ser a 8ª linha de Power; os blocos `contrato`, `deep` e `tampa` da `check-017` (e o
  `c-lock.sh`) navegavam por 6 setas e foram ajustados pra 7 na `lab-017-sem-suspensao`.
