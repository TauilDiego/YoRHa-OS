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

## Acréscimos da frente B (U83, 15.11), sem quebrar nada acima
- `watching` (bool, escrito pelo `BluetoothPane`): SYSTEM › Bluetooth está na tela. O agente de pareamento e o vigia do
  bluez só rodam com ele.
- `agentReady` (bool, só leitura): o nosso agente é o padrão do bluez agora (o cartão de um aparelho não pareado avisa
  quando falta o `bluetoothctl`).
- `devices[].state` ganha `"disconnecting"`.
- `ask.kind` ganha `"passkey"` (dígitos digitados aqui, como o PIN), `"display"` (um código pra digitar no aparelho:
  Enter só fecha o diálogo, Esc cancela) e `"authorize"` (sim/não sem código).
- `failed(id, why)`: `why` ∈ `"pair"` | `"connect"`; o pane mostra no cartão do aparelho.
