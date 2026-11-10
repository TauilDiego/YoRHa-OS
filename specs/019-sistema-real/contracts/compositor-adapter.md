# Contrato: o adaptador (acréscimos)

Soma-se a `specs/007-menu-de-pausa/contracts/compositor.md`. Tudo que depende do compositor (FR-044) entra por aqui.

## Capacidades novas do backend

| Capacidade | Hyprland | `none` | Usada por |
|---|---|---|---|
| `keyboardLayouts` | sim | não | Layouts |
| `keyboardOptions` | sim | não | Caps Lock, Repeat delay, Repeat rate |
| ~~`monitorInfo`~~ | — | — | **Retirada na 018** (Q4 do plano de lá): as três linhas de leitura saíram de Display |
| `shortcutsList` | sim | não | Shortcuts |
| `configFile` | sim | não | `FileWins` |

Etapas 2 e 3 acrescentam `monitorSet`, `cursorSize` e `lidSwitch`.

**Emenda da 017 (junção, T043):** a 017 acrescenta `sessionLock` (o `Lock`; sem ela, POWER › Lock fica com `loginctl
lock-session` e Lock clock/information somem), `screenPower` (o `Idle`; sem ela, Screen off after some) e `lidSwitch` (o `Lid`;
verdadeira quando o lado de lá escreveu o `lid.json` desta sessão), todas falsas no `none`, e na fachada `lockRestore`,
`lockRestoreKnown`, `signal lockRestoreRead()`, `focusedScreen` (no lugar do `focusedMonitorInfo`, que saiu na 018),
`setScreenPower(on, screens)`, `screenPowerStates` e `lidState`. O detalhe está em
`specs/017-tela-de-bloqueio/contracts/adaptador.md`.

**`monitorSet` (018):** o backend tem um lado de lá no compositor que guarda e aplica o arranjo de monitores (no
Hyprland, `system/hypr/yorha-displays.lua`); é do backend, não da resposta: `HyprlandBackend` sim, `NullBackend` não. Sem
ela, a aba DISPLAYS e Arrange displays… somem (018 FR-061). Se o lado de lá responde, na versão certa, é
`Compositor.displays.available` (018 FR-027). Com os fixtures `monitors` ou `displays`, `supports("monitorSet")` é
verdadeiro e nada chega no compositor (018 FR-062). Os membros (`displays`, `refreshDisplays`, `displaysTry`/`Keep`/
`Revert`/`ForgetSet`, `displaysDone`, `focusMonitor`) estão em `specs/018-monitores/contracts/adaptador.md`.

## Fachada (`Compositor.qml`)

| Membro | Regra |
|---|---|
| `supports(cap): bool` | Capacidade do backend real. Com o domínio `input`, as de teclado são verdadeiras; com `monitors` ou `displays`, `monitorSet` (018) |
| ~~`focusedMonitorInfo`~~ | **Sai na 018** (Q4): não tinha mais uso depois que as três linhas de Display saíram |
| `sessionId` | Do backend; `""` no `none` |
| `configValues` | Última leitura: `{ repeatDelay, repeatRate, kbOptions, kbLayout }` |
| `readConfig(trigger)` | Pede uma leitura; `trigger` é `start`, `reload` ou `poll` |
| `setConfigValues(map): string` | `"ok"` ou `"error: …"`; só as chaves do mapa |
| `signal configRead(values, trigger, errors)` | Uma por leitura terminada; `errors` é o `configerrors`, sem as linhas vazias. Leitura que não veio inteira não emite nada (nada é comparado) |
| `signal configWriteDone(ok, error)` | Uma por `setConfigValues` terminado; `error` é o que o compositor disse. A 1C usa pra voltar ao real e dizer no card (FR-002) |
| `shortcuts` / `shortcutModifier` | Lista `{ id, keys, usesMod }`; o modificador, ou `""` se o compositor não disse |
| `keyboardLayoutsNote` | **Sai.** A linha some, no lugar da nota (FR-045) |

## `HyprlandBackend.qml`

- `monitors` guarda `width`, `height` e `refreshRate`, em px físicos e Hz (FR-023).
- `readConfig`: `hyprctl --batch` com `j/getoption` das 4 opções e `j/configerrors`, um pedido só, e uma leitura pedida no meio roda
  depois, com o gatilho mais forte (P4). `[[EMPTY]]` vira `""`; o `configerrors -j` sem erro é `[""]` (P9, `sondagem.md`).
- `configreloaded` chama `readConfig("reload")`, que lê na hora (`sondagem.md`); `Component.onCompleted`,
  `readConfig("start")`.
- `setConfigValues`: um `eval` de `hl.config({ input = { … } })`. Inteiros validados; `kb_options` e `kb_layout` só com
  `^[a-z0-9_:,]*$`, porque entram no comando, como `setKeyboardLayouts` já faz. Saída que não começa com `ok` é erro. Vale o último pedido,
  e nunca roda no meio de uma leitura que compara: o que ela acha tem que ser o valor do arquivo.
- A leitura `mismatch → reaplica` dentro de `layoutQuery` **sai** (1C): quem decide reaplicar é o `FileWins`.

## `NullBackend.qml`

Todas as capacidades acima falsas, `sessionId: ""`, `readConfig` não faz nada, `setConfigValues` responde `error: no compositor`.
Os valores salvos ficam guardados: nada é comparado nem esquecido sem compositor.
