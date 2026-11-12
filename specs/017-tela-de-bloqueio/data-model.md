# Data model: bloqueio, tempo sem uso e tampa

## Sessão trancada (`Lock.qml`)

| Campo | Tipo | Regra |
|---|---|---|
| `state` | `open`, `requested`, `entering`, `locked`, `leaving`, `heldByOther` | Ver as transições abaixo |
| `confirmed` | bool | O `secure` do `WlSessionLock` (o compositor confirmou) |
| `source` | `menu`, `logind`, `idle`, `sleep`, `lid`, `restore` | Só `menu` tem os triângulos (FR-005) |
| `lockedAt` | hora | "Locked at 13:37" (FR-009) |
| `cardScreen` | nome da tela | A tela em foco ao trancar (FR-059); muda só quando ela sai (FR-062) |
| `restoreAllowed` | bool | O valor efetivo de `misc:allow_session_lock_restore`, pelo adaptador |
| `restoreBlocked` | bool | Havia marca ao subir e a opção era falsa: o shell não tentou (B2) |
| `other` | string | O processo do outro bloqueador, ou `""` |

### Cartão

| Campo | Tipo | Regra |
|---|---|---|
| `card` | `ready`, `typing`, `checking`, `failed`, `lockedOut` | `checking` trava o campo e o Enter (FR-016) |
| `length` | int | Quantos caracteres; o texto fica só num `property string` do serviço, zerado depois de cada conferência e ao destravar |
| `capsLock` | bool | "Caps Lock is on." |
| `lockoutUntil` | hora ou `null` | Hora do último erro da série (`faillock --user`) + `unlock_time` (padrão 600 s) |
| `message` | string | Uma de `Strings.lock.*`; nunca o texto cru do PAM na tela |

### Transições

```text
open --lock(src)--> [outro bloqueador? → heldByOther]
open --lock(src)--> requested (marca escrita) --src=menu--> entering (triângulos 0,3 s) --> locked
                                              --outro src--> locked (corte)
locked: WlSessionLock.locked = true; confirmed quando secure; LockedHint = true
locked --senha certa | Unlock do logind--> leaving (painéis saem 120 ms, triângulos 0,23 s) --> open (marca apagada, LockedHint = false)
heldByOther --o outro some--> open
subida: marca ∧ restoreAllowed → lock("restore")
        marca ∧ ¬restoreAllowed → open, restoreBlocked = true (nada é pedido ao compositor)
        sem marca ∧ suspend_stats.success > marca.sleepCount ∧ lockBeforeSuspend → lock("sleep")
```

## A marca (`$XDG_RUNTIME_DIR/yorha-shell/lock.state`)

Linhas `chave=valor`, escrita por `mv` atômico: `locked=1`, `source=<src>`, `requestedAt=<epoch>`, `sleepCount=<n>`. Escrita no
pedido (US3.3: o shell que morre antes de trancar tranca ao voltar). Apagada por um desbloqueio de verdade (a senha certa, ou o
`Unlock` do logind com o shell no ar) ou pelo logout (pasta de execução). Nenhum comando do produto a apaga (Q2).
`sleepCount` é atualizado ao subir e a cada `PrepareForSleep(false)`.

## Contador sem uso (`Idle.qml`)

| Campo | Tipo | Regra |
|---|---|---|
| `limits` | `{ warn, lock, off, suspend }` em s, ou `null` | De Lock after (−10 s pro aviso), Screen off after, Suspend after; divididos por `YORHA_IDLE_SCALE` |
| `held` | bool | Inibidor `idle`/`block` do logind, ou hypridle/swayidle rodando, ou fixture |
| `heldBy` | lista | `[{ who, why, kind }]`, `kind` em `wayland` (inferido: o monitor não dispara), `logind`, `tool` |
| `screenOffByUs` | lista de telas | O que o shell apagou; acende ao subir |
| `generation` | int | Sobe a cada recriação dos monitores (B6) |

Regras: aviso só com a tela acesa (FR-033); bloquear vence apagar quando vencem juntos (FR-034); com a tela trancada, apagar e
suspender continuam valendo.

## Tampa e sono (`Logind.qml`, `Lid.qml`)

| Campo | Tipo | Fonte |
|---|---|---|
| `hasLid` | bool | Um switch de tampa no compositor (`lidSwitch`) ou `LidClosed` mudando |
| `lidClosed` | bool | `LidClosed` do logind |
| `docked` | bool | `Docked` do logind (conectores, não telas ligadas) |
| `rule` | `{ lid, docked, external }` | `HandleLidSwitch`, `HandleLidSwitchDocked`, `HandleLidSwitchExternalPower` |
| `otherScreenOn` | bool | Uma tela ligada além da embutida, no arranjo valendo (FR-041), pelo adaptador |
| `action` | `turnOff`, `suspend`, `hibernate`, `lockOnly`, `nothing`, `personConfig` | O valor da linha Lid closed (FR-046, FR-048) |
| `sleepModes` | `{ available: [..], inUse }` | `/sys/power/mem_sleep` |
| `deepOffer` | bool | `deep` disponível e fora de uso |
| `lastHwSleep` | µs ou `null` | `/sys/power/suspend_stats/last_hw_sleep`, só se existir (B12) |
| `sleepCount` | int | `/sys/power/suspend_stats/success` |

Do lado do compositor (só na memória do Lua, nunca no arquivo de estado da 018): `lid = { closed, offByLid = "<embutida>" | nil }`.

## Linhas do produto (`settings.json`, chaves de `Settings.keys`)

| Chave | Valores (ids) | Padrão | `shell.json` |
|---|---|---|---|
| `power.screenOff` | `1m`, `2m`, `5m`, `10m`, `15m`, `30m`, `never` | `5m` | `power.screenOff` |
| `power.lockAfter` | `1m`, `2m`, `5m`, `10m`, `15m`, `30m`, `never` | `5m` | `power.lockAfter` |
| `power.suspendAfter` | `5m`, `10m`, `15m`, `30m`, `60m`, `never` | `15m`, ou `never` sem bateria interna, decidido na primeira subida | `power.suspendAfter` |
| `power.lockBeforeSuspend` | bool | `true` | `power.lockBeforeSuspend` |
| `power.neverSleep` | bool | `false` | `power.neverSleep` (emenda de 12.11, FR-079) |
| `lock.clock` | `big`, `small`, `none` | `big` | `lock.clock` |
| `lock.info` | `recommended`, `minimum`, `none` | `recommended` | `lock.info` |
| `firstRun.power.suspendAfter` | id | gravado uma vez | — (FR-066: um update que mude o padrão não muda quem já instalou) |

`settings reset` volta as sete ao padrão (com Never sleep, emenda de 12.11) (o de Suspend after volta ao valor de `firstRun`). Saem de `retired`:
`settings.power.screen-off`, `settings.power.suspend`, `settings.power.lid` (os valores falsos da 019).

## Fixtures (schema de `specs/001-yorha-base-hud`)

| Domínio | Forma |
|---|---|
| `lock` | `{ state, card, length, capsLock, lockoutLeft, cardScreen, source, other, clock: "13:37" }` (US10); com ele, nada tranca, chama o PAM, apaga nem suspende |
| `idle` | `{ warnLeft, held, heldBy, tool: "hypridle" \| null }` |
| `lid` | `{ hasLid, closed, otherScreenOn, rule: { lid, docked, external }, personBind }` |
| `sleep` | `{ modes: ["s2idle","deep"], inUse, lastHwSleep, didNotSleep: { who, why } \| null }` |
| `battery` | já existe (019) |
