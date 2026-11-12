# Contrato: os serviços do bloqueio

Congelado na frente 0 (T014). Mudar depois é parar as frentes e avisar quem coordena. Todos são singletons em
`shell/services/`, no `qmldir`. Com `Fixtures.active`, nenhum fala com o sistema nem com o compositor.

## `Lock`

| Membro | Regra |
|---|---|
| `state`, `confirmed`, `source`, `lockedAt`, `cardScreen`, `restoreAllowed`, `restoreBlocked`, `other` | `data-model.md` |
| `card`, `length`, `capsLock`, `lockoutLeft` (s), `message` | O cartão; nunca a senha |
| `lock(source: string): void` | Pede o bloqueio. Já trancado ou entrando: não faz nada (um bloqueio só). Outro bloqueador: `heldByOther`. A exceção (junção, T042): `lock("lid")` durante os triângulos da entrada (`entering`) termina a entrada na hora, o corte vence (a borda "a tampa fecha durante os 0,3 s dos triângulos"); é por ele que o `Lid` pede, sem chamar nada fora do contrato |
| `type(text: string)`, `backspace()`, `clear()`, `submit()` | Do teclado de qualquer superfície (B14). `submit` com campo vazio não chama o PAM |
| `unlockedBySystem(): void` | O `Unlock` do logind (chamado pelo `Logind`) |
| `screenGone(name: string)` | A tela do cartão saiu: passa pra primeira que sobrou na numeração da 018 |
| `signal lockConfirmed()`, `signal unlocked()` | `Logind` solta o sono no primeiro; `Idle` recomeça no segundo |
| `locked: bool`, `covering: bool` | `locked`: `state == locked` (o que B lê). `covering`: há uma tela de bloqueio na tela (`requested`, `entering`, `locked`, `leaving`); o `shell.qml` fecha menus e transmissões quando vira verdadeiro (FR-007) |
| `preview: bool` | Há fixture `lock`: as superfícies vão pras janelas `yorha-lock-preview`, nada tranca |
| `setSecure(secure: bool)` | Do `LockScreen` (o `secure` do `WlSessionLock`); emite `lockConfirmed` |
| `setFixtureState(name): string` | O `lock fixture <estado>` |
| `dump(): var` | `contracts/ipc.md` |
| `sleepStarting()`, `woke()` | Emenda de 11.11 (FR-075): o `Logind` chama no `PrepareForSleep(true)` (depois de pedir o bloqueio) e no `(false)`. Ligam o vigia de fora e a conferência dos quadros |
| `surfaceUp(name)`, `surfaceDown(name)`, `surfaceFrame(name)`, `keyArrived()`, `signal wakeFrameWanted()`, `signal viewsRebuildWanted()`, `noKeysHint` | Do e pro `LockScreen` (FR-075 a FR-077): as superfícies vivas, os quadros que cada uma apresenta, as teclas contadas, o pedido de quadro, refazer as vistas e a dica do rodapé |
| `testWake(mode): string` | O `lock testWake` (só com `YORHA_LOCK_TEST=1`) |

## `Idle`

| Membro | Regra |
|---|---|
| `limits`, `held`, `heldBy`, `warning` (bool), `warnLeft` (s), `screenOffByUs` | `data-model.md` |
| `toolRunning: string` | `"hypridle"`, `"swayidle"` ou `""` (FR-054); as três linhas usam como motivo (no catálogo, `"otherTool": "idle"`) |
| `scale`, `generation` | `YORHA_IDLE_SCALE` (≥ 1) e quantas vezes os monitores foram refeitos |
| `rebuild(): void` | Recria os monitores (B6); chamado por toda mudança |
| `dump(): var` | |

## `Logind`

| Membro | Regra |
|---|---|
| `sessionPath` | O caminho desta sessão (`XDG_SESSION_ID`) |
| `lidClosed`, `docked`, `rule`, `sleepCount` | Propriedades lidas (B12), com notify; `readSleepCount()` relê o `suspend_stats/success` |
| `lockedHint: bool` | O `LockedHint` da sessão, lido ao subir e atualizado por `setLockedHint` |
| `holdingSleep: bool` | O filho `systemd-inhibit --mode=delay` está vivo; nunca `block` (FR-037) |
| `setLockedHint(on: bool)` | `busctl call` |
| `suspend(): void` | `systemctl suspend` |
| `signal prepareForSleep(start: bool)`, `signal lockRequested()`, `signal unlockRequested()` | Do `gdbus monitor` |

## `Lid`

| Membro | Regra |
|---|---|
| `hasLid`, `action`, `otherScreenOn`, `sleepModes`, `deepOffer`, `deepCommand`, `lastHwSleep` | `data-model.md` |
| `metaOf()` | As linhas do card de Lid closed antes de NOW: os dois casos, o modo de sono, a última medida (se houver) |
| `note(): string` | A nota do card: a máquina fica acordada (FR-047) ou o aviso do `deep` (FR-049) |
| `personBind`, `staysAwake` | A config da pessoa cuida da tampa (FR-048); com a tampa fechada e sem outra tela, a máquina não dorme |
| `dump()`, `sleepDump()` | `lid dump` e o `sleep` do `lock dump` |
| `copyDeepCommand(): void` | Copia (Enter na linha); nunca roda |
| `signal didNotSleep(who: string, why: string)` | Ao abrir a tampa (FR-052) |

## `SysPower` (acréscimo)

`levelOf("lid")` = o texto de `Lid.action` (vazio sem tampa); `available("lid")` falso sem tampa, com "No lid on this machine.";
`metaOf("lid")` = `Lid.metaOf()`; `note("lid")` = `Lid.note()`. Feito na frente 0 como delegação; a frente C enche o `Lid`.

## `Session` (acréscimo)

`idleInhibitors`: os inibidores `idle` em modo `block` da lista que POWER já lê; `refreshInhibitors()` relê a lista fora de
POWER (pro `Idle`). POWER › Lock chama `Lock.lock("menu")` quando o compositor tem `sessionLock`; senão, `loginctl lock-session`.
Até a frente A, o esqueleto do `Lock` responde ao `menu` rodando o mesmo `loginctl lock-session` de antes.

## `Compositor` (acréscimo)

`lockRestore`, `lockRestoreKnown`, `signal lockRestoreRead()`, `focusedScreen`, `setScreenPower(on, screens)` (lista vazia = todas),
`screenPowerStates`, `lidState` (`contracts/adaptador.md`).

**Frente C (09.11, acréscimos):** `Lid.closed` (o do compositor; com o bind da pessoa, `Logind.lidClosed`), `Lid.canAsk`,
`Lid.aloneClosed`, `Lid.lastAsk`, `Lid.lastDidNotSleep`; `copyDeepCommand()` devolve `bool`; `SysPower.activate("lid")`
(Enter na linha de leitura, que o `SettingsModel.activate` passa a chamar pras linhas `info` cujo provedor tem `activate`). A
tampa que fecha durante os triângulos chama `Lock.lock("lid")` (na junção; antes, `Lock.entryDone()` por nome). O
pedido de suspensão da FR-043 usa um `systemctl --no-ask-password suspend|hibernate` do próprio `Lid` (pra ter o código de
saída no log), e não o `Logind.suspend()`.

## Emenda de 12.11: Never sleep (FR-079 a FR-088)

| Serviço | Membro | Regra |
|---|---|---|
| `Settings` | `powerNeverSleep: bool` | A chave `power.neverSleep` (bool, padrão `false`, `shell.json` `power.neverSleep`) |
| `Logind` | `lidHoldWanted: bool` | `!Fixtures.active && Settings.powerNeverSleep` (com ou sem tampa: o inibidor não custa nada numa máquina sem uma) |
| `Logind` | `holdingLid: bool` | O filho `systemd-inhibit --what=handle-lid-switch --mode=block --who=YoRHa-Shell … cat` está vivo. Mesma forma do `delay` (pipe do shell, `setpriv --pdeathsig TERM`), pedido de novo 1 s depois de terminar sozinho enquanto `lidHoldWanted`. O único `block` do produto (FR-086) |
| `Logind` | `lidHoldRefused: string` | O stderr do filho que terminou com erro logo ao nascer (o polkit recusou), ou `""`; enquanto não vazio, não tenta de novo até o modo ser desligado e ligado (sem laço) |
| `Idle` | `suspendOverridden: bool` | `Settings.powerNeverSleep`; com ele, `limits.suspend` é `null` (o monitor de Suspend after não existe), sem mudar `Settings.powerSuspendAfter` |
| `Idle` | `keepOff(name: string)`, `releaseOff()` | A tela que o shell segura apagada pela tampa: `resumed()`, `turnOn()` e `lightAll()` a deixam de fora; acendida mesmo assim (o Hyprland, com o mouse), o `Lid` apaga de novo |
| `Lid` | `neverSleep: bool` | `Settings.powerNeverSleep` |
| `Lid` | `lockOnLid: bool` | `neverSleep && aloneClosed` (sem outra tela, sem bind da pessoa, sem fixture): tranca (`Lock.lock("lid")`) e, com `lockConfirmed`, `Idle.keepOff(<embutida>)` + `Compositor.setScreenPower(false, [<embutida>])`. Ao abrir: `Idle.releaseOff()` + acender a embutida |
| `Lid` | `action` | Com `neverSleep`, sem outra tela e sem bind da pessoa: `lockOnly` |
| `Lid` | `staysAwake`, `note()` | Com `neverSleep`: `staysAwake` verdadeiro, e a nota é `Strings.settings.power.neverSleepNote` |
| `Lid` | `askForSleep()`, `sayDidNotSleep()` | Não rodam com `neverSleep` (FR-082) |
| `SettingsModel` | `"overriddenBy": "power.neverSleep"` no catálogo | Uma linha `choice` esmaecida com o motivo `Strings.settings.power.neverSleepOn` e o valor mostrado `Never` (o último dos `values`) enquanto a chave nomeada está ligada; o valor gravado não muda. O motivo da FR-054 (`otherTool`) vem antes |

A embutida (`<embutida>`) é a `inner` do `Compositor.lidState`. Sem o lado do compositor (sem `lidState`), o modo ainda tranca pela
`Logind.lidClosed` e apaga a única tela ligada.

## Emenda de 12.11: Never sleep seguro (FR-090)

Revisa a tabela acima: onde ela diz `neverSleep` pro comportamento da tampa, vale `neverHolds` (o modo ligado **e** na tomada).

| Serviço | Membro | Regra |
|---|---|---|
| `Battery` | `onAC: bool`, `acSource: string` | A fonte: `test` (o arquivo de `YORHA_POWER_SOURCE`, texto `ac`/`battery`, relido quando muda), `upower` (`!UPower.onBattery`, quando o serviço do UPower existe), `sysfs` (alguma fonte `Mains`/`USB*` `online` em `/sys/class/power_supply`, lida a cada 3 s só com o modo ligado), `none` (conta como na tomada). Log a cada troca |
| `Logind` | `lidHoldWanted: bool` | `!Fixtures.active && Settings.powerNeverSleep && Battery.onAC`: na bateria nada é segurado, e sair da tomada solta na hora |
| `Lid` | `onAC`, `neverHolds: bool` | `Battery.onAC`; `neverSleep && onAC`. `aloneAction` (`lockOnly`), `lockOnLid` e a supressão da FR-043/FR-052 passam a usar `neverHolds` |
| `Lid` | `holdReason: string` | `off`, `fixture`, `battery`, `refused`, `held` ou `pending` |
| `Lid` | `onNeverHoldsChanged` | Ficou falso com `aloneClosed` (o modo desligou, ou saiu da tomada): `aloneAt`/`aloneCount` de novo e o `askTimer` da FR-043 (5 s com o modo desligado; `askOffACAfter`, 2 s, ao sair da tomada), que confere o `LidClosed` antes de pedir; `lastAsk.why` `offAC` |
| `Lid` | `canAsk` | Como antes, ou, na bateria com fonte conhecida (`acSource` ≠ `none`), só a `HandleLidSwitch` |
| `Lid` | `aloneLabel()`, `actionLabel()` | O valor de Lid closed (e da linha WITHOUT do card): com o modo, `Strings.settings.power.lockOnlyOnAC` ("Lock only (on AC)") ou `onBattery.arg(<ação da regra>)` ("Suspend (on battery)"); `SysPower.levelOf("lid")` usa `actionLabel()` |
| `Lid` | `note()` | Com o modo: `neverSleepNote` na tomada, `neverSleepBattery` na bateria |
| `Lid` | `askForHeat(sensor)` | No `Thermal.tooHot`: com `aloneClosed`, o modo ligado, o `LidClosed` do logind e sem pedido rodando, `systemctl suspend` (o mesmo `runAsk` da FR-043, que confere o `LidClosed`), `lastThermal` e `lastAsk.why = "thermal"`; uma transmissão `Strings.lock.tooHot` por fechamento |
| `Thermal` (novo) | `watching: bool` | `Lid.neverSleep && Lid.aloneClosed`. Lê a cada 15 s (e ao começar) por um `sh -c` só de leitura, com a raiz como argumento (`YORHA_THERMAL_ROOT` ou `/sys`) |
| `Thermal` | `sensors`, `nearest`, `over`, `lastOver`, `tooHot(sensor)` | Um sensor = `{ id, kind: "zone"\|"hwmon", name, temp, limit }` em °C; `limit` = min(90, trip `hot`/`critical` − 10, `YORHA_THERMAL_LIMIT` se houver). `tooHot` com o sensor mais acima do limite, só com `watching` |
| `Thermal` | `dump()` | `{ watching, every, ceiling, testLimit, root, reads, readAt, sensors (quantos), max, nearest, limit, over, lastOver, list }` |

