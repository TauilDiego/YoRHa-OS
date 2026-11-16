# Tarefas: 020 Rede e Bluetooth

## Frente 0 — base comum (U80, 15.11) ✅
- [x] T001 Spec, plano, tarefas, contratos (este diretório); 019 aponta pra 020
- [x] T002 Strings (`Strings.live`, `Strings.network`, `Strings.bluetooth`)
- [x] T003 `Network.qml`, `Bluetooth.qml` com interface congelada e caminho de fixture completo
- [x] T004 `SysNetwork.qml`, `SysBluetooth.qml` + `SysProviders` + qmldir
- [x] T005 Catálogo: Network (Wi-Fi, Wired, Airplane) e Bluetooth (Bluetooth, Pair a device), `"pane"`; VPN sai
- [x] T006 `forgetRetired`: `settings.network.*`, `settings.bluetooth.*`
- [x] T007 `LiveList`, `SecretDialog` (ds/composites); `NetworkPane`, `BluetoothPane` (adaptadores)
- [x] T008 `SettingsPage`: lista viva, menu de ações, diálogo, card, teclas, `settings dump` (`pane`, `dialog`)
- [x] T009 Fixtures `network-*`, `bluetooth-*` (cheia 35/33, desligado, sem adaptador, sem serviço, conectando, senha errada, PIN)
- [x] T010 `lab/check-020` + bloco `base`

## Frente A — Wi-Fi e cabo [P] (worktree e VM próprios)
- [ ] A01 `real` de `Network.qml` com `Quickshell.Networking` (lista, sinal, segurança, conhecida, estado, connect/connectWithPsk, forget, disconnect)
- [ ] A02 IP (nmcli por processo, só enquanto a categoria está aberta: `SettingsModel.watching`)
- [ ] A03 Senha: `connectionFailed(NoSecrets|WifiClientFailed|WifiAuthTimeout)` → `ask` com `reason: "wrong"`
- [ ] A04 Airplane mode por rfkill/`nmcli radio` (e Bluetooth.setAirplane já é chamado)
- [ ] A05 Cabo: `WiredDevice.hasLink`, `linkSpeed`; sem placa com fio → `present: false`
- [ ] A06 Sinal em 4 quadrados de verdade (hoje texto ■□; trocar por um medidor no `NetworkPane`/linha se ficar melhor)
- [ ] A07 Sem NetworkManager / sem Wi-Fi (o caso do dono) legíveis
- [ ] A08 `lab/020/block-wifi.sh` com mac80211_hwsim + hostapd

## Frente B — Bluetooth [P] (worktree e VM próprios)
- [x] B01 `real` de `Bluetooth.qml` com `Quickshell.Bluetooth` (adaptador padrão, lista, bateria, tipo pelo `icon`)
- [x] B02 Busca só com a categoria aberta (o `BluetoothPane.active` já desliga ao sair)
- [x] B03 Agente de pareamento (passkey/PIN) → `ask`; cancelar = `cancelPair()`
- [x] B04 Bloqueado por rfkill → `blocked`
- [x] B05 `lab/020/block-bluetooth.sh` com python-dbusmock (bluez5) ou btvirt

- Decisões e o que cada prova não prova: [frente-b.md](frente-b.md); acréscimos ao contrato em contracts/bluetooth-service.md

## Junção J
- [ ] J01 Merge A e B na `020-rede-bluetooth` (arquivos separados: contracts/arquivos.md)
- [ ] J02 check-020 (base, wifi, bluetooth), check-003, check-019 catalog nos dois perfis
- [ ] J03 Capturas e página de revisão pro dono
