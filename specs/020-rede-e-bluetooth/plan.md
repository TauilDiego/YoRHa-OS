# Plano: 020 Rede e Bluetooth

**Branch**: `020-rede-bluetooth` (de `017-never-sleep-seguro`, 2290a77) · **Lab**: `lab-020` · **Spec**: [spec.md](spec.md)

## O que o Quickshell 0.3.2 tem de fato (lido nos `.qmltypes` instalados, 15.11)

**Quickshell.Networking** (só back-end NetworkManager):
- `Networking`: `devices`, `backend`, `wifiEnabled` (gravável), `wifiHardwareEnabled`, `connectivity`, `checkConnectivity()`.
- `NetworkDevice` (`WifiDevice`, `WiredDevice`): `type`, `name`, `address` (MAC), `connected`, `state`, `networks`,
  `nmManaged`, `autoconnect`, `disconnect()`; Wi-Fi: `scannerEnabled`, `mode`; cabo: `hasLink`, `linkSpeed`, `network`.
- `Network`/`WifiNetwork`: `name`, `connected`, `known`, `state`, `stateChanging`, `signalStrength`, `security`,
  `connect()`, `connectWithPsk(psk)`, `disconnect()`, `forget()`, sinal `connectionFailed(reason)` com
  `NoSecrets`, `WifiClientFailed`, `WifiAuthTimeout`…
- **Falta**: endereço IP (→ `nmcli -t -f IP4.ADDRESS device show <dev>`), modo avião/rfkill (→ `rfkill block|unblock
  wifi bluetooth` ou `nmcli radio`), VPN.

**Quickshell.Bluetooth** (bluez):
- `Bluetooth`: `defaultAdapter`, `adapters`, `devices`.
- `BluetoothAdapter`: `enabled` (gravável), `state` (Disabled/Enabled/Blocked…), `discovering` (gravável),
  `discoverable`, `pairable`, `devices`.
- `BluetoothDevice`: `address`, `name`, `icon`, `state`, `connected`, `paired`, `bonded`, `pairing`, `trusted`,
  `batteryAvailable`, `battery`, `pair()`, `cancelPair()`, `connect()`, `disconnect()`, `forget()`.
- **Falta**: agente de pareamento (passkey/PIN). Sem agente, o bluez pareia só aparelhos "Just Works".
  Frente B: agente por processo (`bluetoothctl` com `agent KeyboardDisplay` + `default-agent`, lendo os
  pedidos `Confirm passkey`) ou um agente D-Bus mínimo; sem dependência nova obrigatória.

## Arquitetura

- `shell/services/Network.qml` e `Bluetooth.qml`: singletons com a interface congelada (contracts/). Com o
  domínio de fixture, tudo vem do fixture e as ações rodam em memória; sem ele, o objeto `real` dentro de cada
  um (hoje um esboço "indisponível") é o que A e B preenchem.
- `SysNetwork.qml` / `SysBluetooth.qml`: as linhas fixas do catálogo (`sys.network.*`, `sys.bluetooth.*`).
- `shell/settings/NetworkPane.qml` / `BluetoothPane.qml`: adaptadores (QtObject) que dizem o que a lista mostra
  (linhas, cartão, ações, diálogo). Categoria com `"pane"` no catálogo liga o adaptador.
- `SettingsPage.qml` (frente 0): desenha a lista (`LiveList`), o menu de ações (o `ChoicePopup`) e o
  `SecretDialog`; `option` percorre as linhas e depois os itens; o `settings dump` ganha `pane` e `dialog`.

## Constituição
- II (emenda): só tempo de execução, por NetworkManager/bluez/rfkill; nada de arquivo do sistema. OK.
- Nada roda no host; tudo provado na VM com fixtures (base) e rádios virtuais (A e B). OK.

## Como A e B provam de verdade
- **A**: `modprobe mac80211_hwsim radios=2` na VM, `hostapd` em `wlan1` (uma rede WPA2, uma aberta),
  NetworkManager real em `wlan0`. Cabo: a placa virtio (`ip link set … down` = cabo fora). Camada descartável.
- **B**: `python-dbusmock` com o template `bluez5` (org.bluez falso no barramento do sistema) para lista,
  conexão e bateria; `btvirt`/`hci_vhci` (emulador do bluez) para um adaptador "real" e o agente.
