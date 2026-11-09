# Contrato: os serviços do bloqueio

Congelado na frente 0 (T014). Mudar depois é parar as frentes e avisar quem coordena. Todos são singletons em
`shell/services/`, no `qmldir`. Com `Fixtures.active`, nenhum fala com o sistema nem com o compositor.

## `Lock`

| Membro | Regra |
|---|---|
| `state`, `confirmed`, `source`, `lockedAt`, `cardScreen`, `restoreAllowed`, `restoreBlocked`, `other` | `data-model.md` |
| `card`, `length`, `capsLock`, `lockoutLeft` (s), `message` | O cartão; nunca a senha |
| `lock(source: string): void` | Pede o bloqueio. Já trancado ou entrando: não faz nada (um bloqueio só). Outro bloqueador: `heldByOther` |
| `type(text: string)`, `backspace()`, `clear()`, `submit()` | Do teclado de qualquer superfície (B14). `submit` com campo vazio não chama o PAM |
| `unlockedBySystem(): void` | O `Unlock` do logind (chamado pelo `Logind`) |
| `screenGone(name: string)` | A tela do cartão saiu: passa pra primeira que sobrou na numeração da 018 |
| `signal lockConfirmed()`, `signal unlocked()` | `Logind` solta o sono no primeiro; `Idle` recomeça no segundo |
| `dump(): var` | `contracts/ipc.md` |

## `Idle`

| Membro | Regra |
|---|---|
| `limits`, `held`, `heldBy`, `warning` (bool), `warnLeft` (s), `screenOffByUs` | `data-model.md` |
| `toolRunning: string` | `"hypridle"`, `"swayidle"` ou `""` (FR-054); as três linhas usam como motivo |
| `rebuild(): void` | Recria os monitores (B6); chamado por toda mudança |
| `dump(): var` | |

## `Logind`

| Membro | Regra |
|---|---|
| `sessionPath` | O caminho desta sessão (`XDG_SESSION_ID`) |
| `lidClosed`, `docked`, `rule`, `sleepCount` | Propriedades lidas (B12), com notify |
| `holdingSleep: bool` | O filho `systemd-inhibit --mode=delay` está vivo; nunca `block` (FR-037) |
| `setLockedHint(on: bool)` | `busctl call` |
| `suspend(): void` | `systemctl suspend` |
| `signal prepareForSleep(start: bool)`, `signal lockRequested()`, `signal unlockRequested()` | Do `gdbus monitor` |

## `Lid`

| Membro | Regra |
|---|---|
| `hasLid`, `action`, `otherScreenOn`, `sleepModes`, `deepOffer`, `deepCommand`, `lastHwSleep` | `data-model.md` |
| `metaOf()` | As linhas do card de Lid closed: os dois casos, o modo de sono, o aviso do `deep` |
| `copyDeepCommand(): void` | Copia (Enter na linha); nunca roda |
| `signal didNotSleep(who: string, why: string)` | Ao abrir a tampa (FR-052) |

## `SysPower` (acréscimo)

`levelOf("lid")` = o texto de `Lid.action`; `available("lid")` falso sem tampa, com "No lid on this machine."; `metaOf("lid")`
= `Lid.metaOf()`.
