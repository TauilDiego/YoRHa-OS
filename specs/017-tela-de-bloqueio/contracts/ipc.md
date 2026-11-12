# Contrato: IPC e CLI (acréscimos da 017)

## `yorha ipc lock …`

| Chamada | Resposta |
|---|---|
| `lock lock menu\|cut` | `ok`; `menu` com os triângulos (o atalho do dono pode usar); `cut` entra como o `loginctl lock-session` entraria (`source = logind`). O argumento é obrigatório (o `qs ipc call` não tem argumento opcional) |
| `lock dump` | JSON (abaixo); nunca a senha |
| `lock fixture <estado>` | Só com fixture: põe a tela num estado de `Lock.state` (US10); sem fixture, `error: only under a fixture` |
| `lock testWake ok\|stall\|stallAll\|freeze` | Só com `YORHA_LOCK_TEST=1` no ambiente (nunca no catálogo) e a sessão trancada de verdade: o caminho de acordar sem suspender (FR-075). `stall` ignora os quadros até refazer as vistas; `stallAll`, sempre (o reinício); `freeze` diz que acordou e para o shell (`kill -STOP`), pro vigia de fora reiniciar. Sem a variável: `error: only with YORHA_LOCK_TEST=1` (emenda de 11.11) |
| `idle dump` | `Idle.dump()` |
| `lid dump` | `Lid.dump()` |

`lock dump`: `{ state, confirmed, source, lockedAt, cardScreen, screens: [{ name, card, geometry }], card, length, capsLock,
lockoutLeft, message, restoreAllowed, restoreBlocked, other, lockedHint, holdingSleep, idle: { limits, held, heldBy, warning,
warnLeft, screenOffByUs, toolRunning }, lid: { hasLid, closed, otherScreenOn, action, rule }, sleep: { modes, inUse, deepOffer,
lastHwSleep, sleepCount } }` (FR-073). A frente 0 acrescenta `restoreKnown` (o `getoption` já respondeu), `preview` (as
superfícies estão nas janelas `yorha-lock-preview` do fixture) e `capabilities` (`sessionLock`, `screenPower`, `lidSwitch`); o
`idle` vem de `Idle.dump()` (com `scale`, `generation` e `fixture`) e o `sleep` de `Lid.sleepDump()` (com `didNotSleep`).
`lid dump` é `Lid.dump()` com `sleep` dentro. Emenda de 11.11 (FR-075 a FR-077): `wake: { stage, surfaces, frames: { <tela>: { frames, firstMs } }, keys, noKeysHint, guard,
testHooks }` (`stage`: `""`, `watch`, `rebuilt`, `restart` ou `done`; `guard`: o vigia de fora está vivo).

## Nada destrava sem a senha

O CLI não ganha comando que destrave a sessão (Q2, rejeitada pelo dono em 09.11). O caminho do TTY é o da FR-021: `yorha shell
restart` (que já existe) e a senha na tela de bloqueio, ou encerrar a sessão.

## `settings dump` (acréscimo)

`reasons` ganha o motivo "outra ferramenta" (`hypridle is handling idle time.`) nas três linhas de tempo.

## Emenda de 12.11: Never sleep (FR-088)

- `lock dump` e `lid dump`: `neverSleep: { on, holding, refused }` (`refused`: o texto da recusa do logind, ou `""`).
- `idle dump`: `suspendOverridden` (bool); com ele, `limits.suspend` vem `null`.
- `settings dump`: `reasons` ganha o motivo "Never sleep is on." em Suspend after, e o valor mostrado dela é `Never` enquanto o
  modo está ligado; o valor gravado aparece onde já aparece (o `settings.json`).
- Nenhum comando novo: o modo liga e desliga pela linha, pelo `shell.json` ou por `yorha ipc settings set power.neverSleep
  true|false` (o `settings set` da 013, que já pega toda chave de `Settings.keys`).

## Emenda de 12.11: Never sleep seguro (FR-090)

- `lock dump` e `logind dump`: `neverSleep` ganha `onAC`.
- `lid dump`: `neverSleep` ganha `holds` (o modo segura a tampa agora: ligado e na tomada) e `lidHoldReason` (`off`, `fixture`,
  `battery`, `refused`, `held`, `pending`); novos `power: { onAC, source }` (`upower`, `sysfs`, `test`, `none`), `thermal` (o
  `Thermal.dump()`) e `lastThermal` (`{ at, sensor, id, temp, limit }` do último pedido por calor, ou `null`); `lastAsk.why` é
  `lid`, `offAC` ou `thermal`.
- `settings dump`: o valor de Lid closed com o modo ligado é "Lock only (on AC)" ou "<ação> (on battery)".
- Nenhum comando novo. Pro lab, só ambiente: `YORHA_POWER_SOURCE`, `YORHA_THERMAL_ROOT`, `YORHA_THERMAL_LIMIT`.

## Emenda de 12.11: o estado da tampa (FR-089)

- `lid dump`: `closed` é o `LidClosed` do logind; ganha `logindRead` (as propriedades do logind já chegaram), `compositorClosed`
  (o "fechada" do `lid.json`, quando o lado do compositor tem o switch), `disagree` e `disagreements` (quantas vezes os dois
  discordaram por mais de 2 s).
- CLI: `yorha displays lid [token]` escreve só o `LidClosed` em `$XDG_RUNTIME_DIR/yorha-shell/lid-logind.lua` (o lado do
  compositor pede, enquanto acha a tampa fechada). Só leitura.
