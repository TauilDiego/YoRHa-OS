# Contrato: IPC e CLI (acréscimos da 017)

## `yorha ipc lock …`

| Chamada | Resposta |
|---|---|
| `lock lock menu\|cut` | `ok`; `menu` com os triângulos (o atalho do dono pode usar); `cut` entra como o `loginctl lock-session` entraria (`source = logind`). O argumento é obrigatório (o `qs ipc call` não tem argumento opcional) |
| `lock dump` | JSON (abaixo); nunca a senha |
| `lock fixture <estado>` | Só com fixture: põe a tela num estado de `Lock.state` (US10); sem fixture, `error: only under a fixture` |
| `idle dump` | `Idle.dump()` |
| `lid dump` | `Lid.dump()` |

`lock dump`: `{ state, confirmed, source, lockedAt, cardScreen, screens: [{ name, card, geometry }], card, length, capsLock,
lockoutLeft, message, restoreAllowed, restoreBlocked, other, lockedHint, holdingSleep, idle: { limits, held, heldBy, warning,
warnLeft, screenOffByUs, toolRunning }, lid: { hasLid, closed, otherScreenOn, action, rule }, sleep: { modes, inUse, deepOffer,
lastHwSleep, sleepCount } }` (FR-073). A frente 0 acrescenta `restoreKnown` (o `getoption` já respondeu), `preview` (as
superfícies estão nas janelas `yorha-lock-preview` do fixture) e `capabilities` (`sessionLock`, `screenPower`, `lidSwitch`); o
`idle` vem de `Idle.dump()` (com `scale`, `generation` e `fixture`) e o `sleep` de `Lid.sleepDump()` (com `didNotSleep`).
`lid dump` é `Lid.dump()` com `sleep` dentro.

## Nada destrava sem a senha

O CLI não ganha comando que destrave a sessão (Q2, rejeitada pelo dono em 09.11). O caminho do TTY é o da FR-021: `yorha shell
restart` (que já existe) e a senha na tela de bloqueio, ou encerrar a sessão.

## `settings dump` (acréscimo)

`reasons` ganha o motivo "outra ferramenta" (`hypridle is handling idle time.`) nas três linhas de tempo.
