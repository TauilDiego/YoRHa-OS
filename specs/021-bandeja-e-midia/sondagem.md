# Sondagens da frente 0 (spec 021)

Feitas em 06.12.2026 pelo U132, nas VMs `t-021-56` (Hyprland 0.56.2) e `t-021-57` (0.57.0), Quickshell 0.3.2, 4 CPUs e 4 GB
cada. Uma linha por sondagem: o resultado e a evidência (id do relatório do `lab/perf` em `YoRHa-OS-relatorios/runs/`, e a pasta
`central/spec-021/frente-0/<sondagem>-<versão>/` da branch `lab-021`). O que muda texto foi pra `research.md` (e, na spec, só o
resultado da FR-025 e a tabela "O espaço").

## Portões

| Portão | Resultado |
|---|---|
| **G1** (T3: parada do processo principal > 100 ms com menu lento ou morto) | **Passou.** Maior parada 37 ms (0.56) e 27 ms (0.57); `createObject` ≤ 1 ms. O `QsMenuOpener` é assíncrono. |
| **J4** (> 450 ms do clique ao papel, camada nascendo no `LazyLoader`) | **Passou.** Nascimento ≤ 68 ms (escala 1) e ≤ 37 ms (1,25); papel estimado 328 ms e 297 ms. |
| **Quickshell 0.3.1** (falta propriedade necessária) | **Passou.** Tudo o que a 021 usa está nos `.qmltypes` do 0.3.1 (lido, sem rodar). |

Nenhum portão parou a frente 0.

## Bandeja

- **T1** (aparecer, sumir, Passive, ícones, `id`): item aparece 1–2 ms depois do registro (p50 1) e some 221–266 ms depois de o
  app morrer (p50 231); **Passive vem em `SystemTray.items`** (o `Tray` filtra); ícone por nome vira `image://icon/<nome>`, por
  pixmap `image://qspixmap/N/1`, nome inexistente `image://icon/<nome>` (o `AppIcon` precisa do `fallback`); o `id` é estável
  quando o app sai e volta. `2026-12-06T045015…t1-t4-t5-sonda-bandeja-0-56`, `bandeja-0.56.2/`.
- **T2 / FR-025** (reiniciar o shell com apps já no ar, TERM 3× e KILL 1×): o app que registra uma vez **não volta**; o que registra
  de novo quando o vigia aparece **volta**; o `nm-applet --indicator` **volta**. Shell de pé em 736–809 ms. `2026-12-06T045132…t2-
  sonda-reinicio-0-56`, `reinicio-0.56.2/`.
- **T3 / G1** (menu normal, lento 5 s, morto; 20× cada): parada máxima 34/33/37 ms (0.56) e ≤ 27 ms (0.57), base 17–20 ms; menu
  normal chega em 3–16 ms, o lento em 5007–5023 ms, o morto nunca (os `children` ficam vazios, sem sinal); aos 150 ms os `children`
  estão vazios em 20/20 (lento, morto) e 0/20 (normal): "ainda não chegou" = `children` vazio. O Quickshell chama `AboutToShow` e
  `GetLayout` sem bloquear. `2026-12-06T044339…sonda-menu-0-56` e `…-0-57`, `menu-0.56.2/`, `menu-0.57.0/`.
- **T4** (ações): `Activate(0,0)`, `SecondaryActivate`, `Scroll(120,'vertical')` e `Scroll(-120,'horizontal')` chegam ao app;
  `triggered()` manda `Event opened/clicked/closed`; caixa = `buttonType` 1, rádio = 2, marcado = `checkState` 2; submenu com 5
  filhos depois de abrir; `onlyMenu` chega. Mesmo relatório da T1.
- **T5** (outro vigia, `waybar`): com o waybar vigia o shell vê os itens e o menu funciona; o waybar sai → o shell vira o vigia, mas
  **os itens registrados no waybar somem** (só voltam apps que registram de novo; item novo aparece). Log da sonda sem erro; waybar,
  4 linhas de erro dele. Mesmo relatório da T1.

## Janelinha

- **J1** (cliques e teclado, duas telas, `Exclusive` × `OnDemand`): nas duas, o clique fora (na mesma tela ou na outra) fecha e não
  chega ao app de baixo, e o clique na faixa da barra chega à barra; **só com `Exclusive` o Esc fecha sem clicar antes** (`OnDemand`:
  o app de baixo fica com o teclado). `kill -9` com a janelinha aberta: nenhuma camada sobra e o teclado volta ao app. Escala 1 e
  1,25. `2026-12-06T045644…j4-j1-sonda-camada-0-57-escala-` (e `…045415…`), `camada-0.57.0/1080/` e `hidpi/`.
- **J2** (bloqueio com a janelinha aberta, menu e corte): o cartão fecha no mesmo instante de `Lock.covering = true` (0–1 ms) e o
  objeto é destruído em ≤ 1 ms; em 30 quadros, nenhum mostra cartão e bloqueio juntos. `2026-12-06T050348…j2-sonda-bloqueio-0-56-2`,
  `bloqueio-0.56.2/`.
- **J3** (meio-triângulos do `TriangleReveal` sobre um cartão de 392 × 301): **inconclusiva.** A cópia do produto que a sonda usa
  não desenhou o cartão durante as fases (só no quadro parado), então as contagens de borda e de vazamento não medem o cartão. Log
  sem aviso. Fica pra a frente B medir com o `BarPopupCard` de verdade (T050 em diante). `2026-12-06T045846…j3-sonda-triangulos-0-57`,
  `triangulos-0.57.0/`.
- **J4** (clique → primeiro quadro com o cartão, camada nascendo no `LazyLoader`; 0.57): fria 37–68 ms (p50 50) e usada 32–66 ms
  (p50 40) em escala 1; fria 13–24 ms e usada 10–37 ms em 1,25; `Component.onCompleted` ≤ 1 ms. Papel = nascimento + 260 ms (haste
  160 + grade 100) = 328 ms e 297 ms, abaixo de 450. **A camada precisa de `no_anim`** (sem ela o Hyprland faz o fade da camada nova
  e o cartão sai translúcido nos primeiros quadros): regra `yorha-bar-popup-noanim` em `system/hypr/yorha-shell.lua` e no
  `lab/guest/hyprland.lua`. `2026-12-06T045644…`, `camada-0.57.0/`.

## Estado

- **E1** (rede com SYSTEM › Network fechado, só `Quickshell.Networking`): `nmcli radio wifi off/on` chega em 73/22 ms (desconecta
  em 72 ms; reconecta em 3,97 s, tempo do NetworkManager); `rfkill block` de fora chega em 61 ms (desconecta em 84 ms; `wifiHw`
  continua true: bloqueio por software), `unblock` em 18 ms; NetworkManager parado: primeiro evento em 12–15 ms, de volta em
  93–95 ms; **cabo fora pelo QMP `set_link`: nenhum evento em 6 s, nem na volta**; o sinal da rede conectada não muda sem varredura.
  `2026-12-06T050147…e1-e3-sonda-estado-0-56-2`, `estado-0.56.2/`.
- **E2** (UPower e Bluetooth): com o `dbusmock` do UPower, `timeToEmpty` 11520 → 7200 chega em 6–8 ms, e carregando (`State` 1,
  `TimeToFull` 2700) chega em 6–7 ms; **`percentage` vem de 0 a 1** (0,87), não de 0 a 100. Bluetooth: inconclusiva (a sonda já
  estava de pé antes do mock do bluez e não viu o adaptador; a check-020 já cobre o Bluetooth real com o mesmo mock).
  `2026-12-06T051526…e2-e3-sonda-estado-0-56-4`, `estado-0.56.2/`.
- **E3** (roda): a roda do QMP chega como `angleDelta.y` ±120 (3 acima, 2 abaixo, `pixelDelta` ±15, sem `inverted`); a VM não emula
  touchpad, então os deltas pequenos só se veem no aparelho do dono. Mesmo relatório da E2.

## Clima

- **W1** (Open-Meteo): previsão 200 em 0,29–0,32 s, com o User-Agent do produto e com o padrão do `curl`; os campos `current`
  (`temperature_2m`, `weather_code`, `is_day`, `apparent_temperature`) e `daily` (4 dias) vêm como o plano diz; busca de cidade 200
  em 0,55–0,57 s, com `name`, `admin1`, `country`, `country_code`, `latitude`, `longitude`, `timezone`; `°F` volta com unidade
  `°F`. `2026-12-06T045633…w1-w4-sonda-clima-0-56`, `clima-0.56.2/`.
- **W2** (localização por IP; só chaves e tipos, nenhum valor guardado): **`ipapi.co` não resolve** (DNS falha na VM e no host do
  lab); `ipwho.is` 200 em 0,04 s, sem chave, `latitude`/`longitude` numéricos, `success`, termos: 1.000 pedidos por dia no grátis, uso
  comercial permitido, sem garantia de disponibilidade; `ipinfo.io` 200 em 0,29 s, sem token, `loc` como texto "lat,lon", o plano
  Lite pede crédito. Nenhum devolveu cabeçalho de limite. Ordem nova da cadeia em `research.md` R8. Mesmo relatório da W1.
- **W3** (`XMLHttpRequest`): `setRequestHeader("User-Agent")` não dá exceção e o servidor recebe `YoRHa-Shell/0.0.14` (200 em 2 ms);
  contra um servidor de 12 s, o `Timer` + `abort()` desiste em 10.000 ms, com `status` 0 (sem motivo). `2026-12-06T052632…w3-sonda-
  clima-0-56-4`, `clima-0.56.2/`.
- **W4** (a rede voltar): `Networking.connectivity` muda sozinho: cabo fora 6 s pelo QMP e de volta → `None` em 6,1 s (só quando o
  link volta), `Limited` em 6,3 s, `Full` em 6,7 s. A parte do `nmcli networking off` foi tirada da sonda: ela derruba a rede da VM
  junto com o SSH (e o estado fica gravado no NetworkManager, até depois de reiniciar; a VM voltou com `nmcli networking on`
  digitado pelo QMP). `2026-12-06T051615…w3-w4-sonda-clima-0-56-2` (fechado como fail por isso), `clima-0.56.2/`.

## Espaço

- **G** (larguras na escala da barra, `s` = 0,7021, Interface scale 100%, iguais nos perfis 1080 e hidpi): abas 5 × 67 até x = 389
  (margem 10); data 131 + 10 + hora 103 = 244; vão entre blocos 18; clima: glifo 17 + 6 + texto em caixa de `−88°C` 70 (`−88°F`
  69, `23°C` 54, traço 21) = 93; ícone (bandeja ou estado) 17 + vão 6; setinha 8; layout `US` 21 (`WW` 27); número da bateria em
  caixa de `100` 29; UPDATE `0.0.13` 124 (`0.10.13` 133). Tabela refeita na spec ("O espaço") e na `research.md` (R1). Os tempos da
  gaveta ficam nos tokens (`drawerHover` 150, `drawerOpen` 200, `drawerStagger` 33, `drawerGrace` 300, `drawerClose` 135).
  `2026-12-06T050329…front-0-esqueletos-carga-do-she` (a sondagem rodou dentro desta sessão), `espaco-0.57.0/`.

## Armadilhas achadas (pra os blocos das frentes)

- `pkill -f` com o padrão na mesma linha de comando do `lab/ssh` mata o próprio shell (passou na J1, na E2 e na W3): um `pkill` por
  chamada, padrão que não case com a linha (`python3 /home/arch/nier/021/[w]eather-fake`).
- `nmcli networking off` pelo SSH derruba a rede de usuário da VM e o SSH não volta, nem reiniciando (o NetworkManager grava o
  estado): não usar; pra testar "sem rede", `set_link` do QMP.
- O `waybar` (da camada `tray` do lab) puxa o `upower` pra VM; com ele, o `Battery` pode ler um UPower real sem bateria.
- O mock do UPower precisa de uma política de D-Bus só do lab (`/etc/dbus-1/system.d/zz-lab-021-upower-mock.conf`, apagada no fim);
  `/etc/dbus-1/system.d` não existe na VM até ser criado.

## Regressão com os esqueletos (T042)

Checks antigas com o shell da `021-bandeja-e-midia` nos esqueletos (relatórios `…-u132-021-regressao-check-<n>-0-5x-<rodada>`).

| Check | 0.56.2 | 0.57.0 | Notas |
|---|---|---|---|
| check-003 | 25/0 | 24/1 → 25/0 | a 1ª rodada na 0.57 pegou avisos do qmllint nos arquivos novos (ids que sombreiam propriedades); corrigido |
| check-004 | 63/1 | 63/1 | FAIL "pasta criada depois": a correção `fix-papel-pasta-nova` (6abb338) ainda não está na `main` (a check é da `lab-fix-gifs`) |
| check-007 | 77/2 | 77/2 | FAIL "busca na descrição" e "busca de verdade": a correção `fix-apps-busca` (f840f12) ainda não está na `main` |
| check-008 | 111/0 | 111/0 | |
| check-013 | 181/2 | 181/2, 180/3 | FR-009 (tempo dos triângulos, oscilação conhecida); FR-008 "o kitty abriu 0 de 7": igual na `main` a6a1201 nessas VMs (bloco `open`, 10/1, `…-base-check-013-open-na-main-a6a`), não é do esqueleto; FR-008 "a tinta some" só numa rodada (tempo) |
| check-014 | não rodada | não rodada | pede a camada t015 (`lab/015/prep`), o canal e cria um branch descartável com commit no repo público (`t014-canal`): fora das branches deste agente |
| check-015 | não rodada | não rodada | o mesmo (o `c-rename` cria `t015-fake` com commit) |
| check-settings-rapido | 10/0 | 10/0 | |
| check-021 `contrato` | 38/0 | 38/0 | nos dois perfis, com `log_check` |

`ui.log` com os esqueletos (0.56, perfis 1080 e hidpi, com e sem `hud-default`): nenhum WARN nem ERROR.
