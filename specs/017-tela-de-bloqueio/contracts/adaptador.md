# Contrato: o adaptador (acréscimos da 017)

Soma-se a `specs/019-sistema-real/contracts/compositor-adapter.md` e a `specs/018-monitores/contracts/adaptador.md`.

## Capacidades

| Capacidade | Hyprland | `none` | Usada por |
|---|---|---|---|
| `sessionLock` | sim | não | `Lock` (sem ela, POWER › Lock fica como hoje: `loginctl lock-session`, e as linhas Lock clock/information somem) |
| `screenPower` | sim | não | `Idle` (sem ela, Screen off after some) |
| `lidSwitch` | sim, com a 018 (`monitorSet`) | não | `Lid` (sem ela, Lid closed só diz a regra do sistema) |

## Fachada (`Compositor.qml`)

| Membro | Regra |
|---|---|
| `lockRestore: bool` | `getoption misc:allow_session_lock_restore`, lido na subida e no `configreloaded`, **antes** de qualquer bloqueio. Desconhecido = falso |
| `focusedScreen: string` | O nome da tela em foco (já existe em `focusedMonitorInfo`) |
| `setScreenPower(on: bool, screens: list)` | `hl.dsp.dpms({ action = "on"\|"off" })`; `"ok"` ou `"error: …"` |
| `screenPowerStates` | `{ <tela>: bool }`, do `dpmsStatus` |
| `lidState` | `{ closed, offByLid, personBind }` do `YORHA_DISPLAYS.status().lid` (018), ou `null` |

O `WlSessionLock` em si não passa por `hyprctl`: é Wayland, e qualquer compositor com `ext-session-lock-v1` o atende; a
capacidade `sessionLock` diz se o backend garante o que a 017 precisa (a opção de restaurar e o comando de destravar).

## `NullBackend`

As três capacidades falsas, `lockRestore` falso, `setScreenPower` responde `error: no compositor`, `lidState` `null`.
