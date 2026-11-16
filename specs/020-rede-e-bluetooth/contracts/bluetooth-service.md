# Contrato: `Bluetooth` (shell/services/Bluetooth.qml), congelado pela frente 0

| Propriedade | Tipo | Significado |
|---|---|---|
| `available` | bool | bluez responde |
| `reason` | string | por que não (vazio = `Strings.bluetooth.noService`) |
| `present` | bool | há adaptador |
| `blocked` | bool | rfkill |
| `enabled` | bool | adaptador ligado |
| `discovering` | bool | procurando (Pair a device) |
| `devices` | array | `{ id (endereço), name, kind, paired, connected, state, battery (-1 = não informa) }`; `kind` ∈ keyboard/mouse/headset/audio/phone/gamepad/other; `state` ∈ idle/connecting/pairing/connected; ordenada (conectado, pareado, nome); sem busca, só os pareados |
| `ask` | obj/null | `{ id, name, kind: "confirm" \| "pin", passkey }` |

Funções: `setEnabled(bool)`, `setDiscovering(bool)`, `setAirplane(bool)` (lembra o estado e devolve), `pair(id)`,
`confirmPasskey(id, accept)`, `submitPin(id, pin)`, `cancelPair(id)`, `connectTo(id)`, `disconnectFrom(id)`, `forget(id)`.
Sinal: `failed(id, why)`.

Fixture (domínio `bluetooth`): os mesmos campos e `pairAsk` ("confirm" | "pin" | "none": o que `pair` pede).
