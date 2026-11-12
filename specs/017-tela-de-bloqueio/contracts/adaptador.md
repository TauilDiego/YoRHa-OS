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
| `lockRestore: bool` | `getoption misc:allow_session_lock_restore`, lido na subida e no `configreloaded`, **antes** de qualquer bloqueio. Desconhecido = falso. A 0.56.2 e a 0.57 respondem `"bool"` (T003); o adaptador aceita `"int"` também |
| `lockRestoreKnown: bool` | O `getoption` já respondeu desde a subida |
| `focusedScreen: string` | O nome da tela em foco (o `focusedMonitor`; o `focusedMonitorInfo` saiu na 018, e a junção conferiu que nada mais o usa) |
| `setScreenPower(on: bool, screens: list)` | `hl.dsp.dpms({ action = "on"\|"off", monitor = "<tela>" })` por tela (lista vazia: sem `monitor`, todas); `"ok"` ou `"error: …"`; com fixture, `error: fixtures are active` |
| `screenPowerStates` | `{ <tela>: bool }`, do `dpmsStatus` |
| `lidState` | `{ closed, offByLid, personBind }` do `YORHA_DISPLAYS.status().lid` (018), ou `null` |

O `WlSessionLock` em si não passa por `hyprctl`: é Wayland, e qualquer compositor com `ext-session-lock-v1` o atende; a
capacidade `sessionLock` diz se o backend garante o que a 017 precisa (a opção de restaurar, lida em `lockRestore`).

## `NullBackend`

As três capacidades falsas, `lockRestore` falso, `setScreenPower` responde `error: no compositor`, `lidState` `null`.

**Frente C (09.11):** `lidSwitch` é verdadeira quando o lado de lá escreveu o `lid.json` desta sessão; `lidState` traz, além de
`{ closed, offByLid, personBind }`, `device`, `hasLid`, `inner`, `otherOn`, `registered`, `last` e `seq`, lidos do arquivo.

**Emenda de 12.11 (Never sleep, FR-082):** `refreshScreenPower(): void` relê o `dpmsStatus` agora (no Hyprland, o mesmo
`hyprctl monitors -j` de sempre). O `Lid` chama a cada 1 s e a cada movimento só enquanto segura a embutida apagada sob a
tampa fechada, porque o Hyprland acende a tela sozinho com uma tecla ou o mouse. No `NullBackend`, não faz nada.
