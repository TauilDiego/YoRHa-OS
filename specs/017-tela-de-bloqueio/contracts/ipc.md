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

## `yorha unlock`

Pro TTY, com o shell morto ou travado (FR-021, R2). Roda `hyprctl --instance 0 eval 'hl.clear_crashed_lockscreen()'` (no
backend do Hyprland; noutro compositor, diz que não sabe), `busctl call … SetLockedHint b false` na sessão gráfica da pessoa e
apaga `lock.state`. Sai com 0 se destravou, 1 se não havia sessão trancada, 2 se o compositor recusou.

## `settings dump` (acréscimo)

`reasons` ganha o motivo "outra ferramenta" (`hypridle is handling idle time.`) nas três linhas de tempo.
