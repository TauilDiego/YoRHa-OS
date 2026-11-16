# Contrato: `Network` (shell/services/Network.qml), congelado pela frente 0

Estado (só leitura para a UI):
| Propriedade | Tipo | Significado |
|---|---|---|
| `available` | bool | NetworkManager responde |
| `reason` | string | por que não (vazio = usar `Strings.network.noService`) |
| `wifiPresent` | bool | há interface Wi-Fi |
| `wifiBlocked` | bool | rfkill de hardware |
| `wifiEnabled` | bool | rádio Wi-Fi ligado |
| `airplane` | bool | modo avião |
| `scanning` | bool | procurando (anel na legenda) |
| `networks` | array | `{ id, ssid, signal 0–100, bars 0–4, secure, security, known, connected, state, ip }`, `state` ∈ idle/connecting/connected/failed; já ordenada (conectada, conectando, salvas, sinal). Vazia com Wi-Fi off/ausente/serviço parado |
| `current` | obj/null | a conectada |
| `wired` | obj | `{ present, cable, connected, ip, speed (Mb/s), name }` |
| `ask` | obj/null | senha pedida: `{ id, ssid, reason: "" \| "wrong" \| "short" }` |

Funções: `setWifi(bool)`, `setAirplane(bool)` (chama `Bluetooth.setAirplane` primeiro; o mesmo modo duas vezes não faz nada; sem fixture, o estado de antes dos dois rádios fica no `network.json` da pasta de estado — junção, 16.11), `scan()`, `connectTo(id)` (protegida
e não salva → `ask`), `submitSecret(id, secret)`, `cancelSecret()`, `disconnectFrom(id)`, `forget(id)`.
Sinal: `failed(id, why)`. Helpers: `barsOf(signal)`, `sorted(list)`.

Fixture (domínio `network`): os mesmos campos (`available`, `reason`, `wifiPresent`, `wifiBlocked`, `wifiEnabled`,
`airplane`, `scanning`, `wired`, `networks[] {ssid, signal, security ("Open" = aberta), known, connected, state, ip}`,
`ask`) e `wrongSecret` (true ou um ssid: a senha sempre falha).
