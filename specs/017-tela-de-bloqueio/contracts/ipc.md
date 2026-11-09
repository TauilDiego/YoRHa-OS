# Contrato: IPC e CLI (acréscimos da 017)

## `yorha ipc lock …`

| Chamada | Resposta |
|---|---|
| `lock lock [menu\|cut]` | `ok`; `menu` com os triângulos (o atalho do dono pode usar) |
| `lock dump` | JSON (abaixo); nunca a senha |
| `lock fixture <estado>` | Só com fixture: põe a tela no estado (US10) |
| `idle dump` | `Idle.dump()` |
| `lid dump` | `Lid.dump()` |

`lock dump`: `{ state, confirmed, source, lockedAt, cardScreen, screens: [{ name, card, geometry }], card, length, capsLock,
lockoutLeft, message, restoreAllowed, restoreBlocked, other, lockedHint, holdingSleep, idle: { limits, held, heldBy, warning,
warnLeft, screenOffByUs, toolRunning }, lid: { hasLid, closed, otherScreenOn, action, rule }, sleep: { modes, inUse, deepOffer,
lastHwSleep, sleepCount } }` (FR-073).

## Nada destrava sem a senha

O CLI não ganha comando que destrave a sessão (Q2, rejeitada pelo dono em 09.11). O caminho do TTY é o da FR-021: `yorha shell
restart` (que já existe) e a senha na tela de bloqueio, ou encerrar a sessão.

## `settings dump` (acréscimo)

`reasons` ganha o motivo "outra ferramenta" (`hypridle is handling idle time.`) nas três linhas de tempo.
