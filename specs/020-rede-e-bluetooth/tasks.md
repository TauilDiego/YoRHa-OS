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

## Frente A — Wi-Fi e cabo [P] (worktree e VM próprios) — U82, 15.11 (branch `020-a`, lab `lab-020-a`)
- [x] A01 `real` de `Network.qml` com `Quickshell.Networking` (lista, sinal, segurança, conhecida, estado, connect/connectWithPsk, forget, disconnect)
- [x] A02 IP (nmcli por processo, só enquanto a categoria está aberta: `SettingsModel.watching`)
- [x] A03 Senha: `connectionFailed(NoSecrets|WifiClientFailed|WifiAuthTimeout)` → `ask` com `reason: "wrong"`
- [x] A04 Airplane mode por rfkill/`nmcli radio` (e Bluetooth.setAirplane já é chamado)
- [x] A05 Cabo: `WiredDevice.hasLink`, `linkSpeed`; sem placa com fio → `present: false`
- [x] A06 Sinal em 4 quadrados de verdade (hoje texto ■□; trocar por um medidor no `NetworkPane`/linha se ficar melhor)
- [x] A07 Sem NetworkManager / sem Wi-Fi (o caso do dono) legíveis
- [x] A08 `lab/020/block-wifi.sh` com mac80211_hwsim + hostapd
  - Como ficou (decisões D-A1 a D-A8 na spec): o IP sai do `ip` (iproute2), não do `nmcli`; o modo avião é
    `rfkill block|unblock wlan` (`nmcli radio wifi` se o rfkill recusar) com a flag guardada em
    `network.json` (pasta de estado); o medidor (A06) e um defeito de foco do SecretDialog ficaram como
    patches pra junção (`central/rede-bluetooth-020/frente-a/pra-juncao/` no repo privado).
  - Prova (15.11, com os patches 01 e 02 aplicados numa cópia): `check-020 --only base,wifi` no Hyprland 0.57,
    dois perfis, 132 PASS / 2 FAIL (wifi 44/0 em cada perfil; os 2 FAIL são do bloco base, Bluetooth "confirmar
    pareia e conecta", os mesmos da frente 0); `check-020 --only wifi` no 0.56, dois perfis, 90/0. ui.log limpo.

## Frente B — Bluetooth [P] (worktree e VM próprios)
- [x] B01 `real` de `Bluetooth.qml` com `Quickshell.Bluetooth` (adaptador padrão, lista, bateria, tipo pelo `icon`)
- [x] B02 Busca só com a categoria aberta (o `BluetoothPane.active` já desliga ao sair)
- [x] B03 Agente de pareamento (passkey/PIN) → `ask`; cancelar = `cancelPair()`
- [x] B04 Bloqueado por rfkill → `blocked`
- [x] B05 `lab/020/block-bluetooth.sh` com python-dbusmock (bluez5) ou btvirt

- Decisões e o que cada prova não prova: [frente-b.md](frente-b.md); acréscimos ao contrato em contracts/bluetooth-service.md

## Junção J — U84, 16.11 (branch `020-rede-bluetooth`, lab `lab-020`)
- [x] J01 Merge A e B na `020-rede-bluetooth` e `lab-020-a`/`lab-020-b` na `lab-020` (sem conflito). Patches de junção:
  02-medidor-de-sinal (A06, LiveList/OptionRow; o nível virou `gaugeLevel` porque `meter` sombreava o id do slider,
  qmllint), FR-003 cursor segue o item (SettingsPage), block-base-pin-so-em-bluetooth (lab). O 01 (foco do
  SecretDialog) já estava na `020-b`.
- [x] J04 Modo avião de ponta a ponta (FR-007): `Network.setAirplane` chama `Bluetooth.setAirplane` primeiro, ignora o
  mesmo modo pedido duas vezes e guarda o estado do Bluetooth (`btWas`) no `network.json` junto com o do Wi-Fi, então
  sair do avião depois de reiniciar o shell devolve os dois. Fixture: o Wi-Fi volta ao que era. Prova: bloco novo
  `airplane` da `check-020` (hwsim + NetworkManager e bluez do dbusmock juntos).
  Fica de fora (anotado): desligar o avião por fora (`rfkill unblock` de outra ferramenta) encerra o modo sem religar o
  Bluetooth; ligar o Wi-Fi pela linha durante o avião também encerra o modo e deixa o Bluetooth como estava.
- [x] J05 Rodapé: com o diálogo de senha/código aberto, as dicas ficam só no diálogo (o rodapé da página fica vazio),
  como o KeepDialog da 018.
- [x] J06 Consertos da auditoria U81: textos de Never sleep (o calor só com a tampa fechada sem outra tela), Lid closed
  (Never sleep na tomada só tranca) e Wired; `settings.keyboard.layout` e `settings.sound.ui-sounds` na limpeza da
  partida (as de network/bluetooth já estavam desde a frente 0); o item "Hz real em Display › Refresh rate" saiu dos
  testes do dono da 019. Language e Cursor size ficam (dependem do dono).
- [x] J02 check-020 (base, wifi, bluetooth, airplane) nos dois perfis, Hyprland 0.57 e 0.56; check-003, check-007 e
  check-019 (catalog, contract, reads) sem FAIL novo (os FAIL que sobram existem na base 2290a77). Números no relatório
  da junção (`central/rede-bluetooth-020/juncao/LEIA.md`, repo privado).
- [x] J03 Capturas pra página de revisão em `central/rede-bluetooth-020/juncao/` (repo privado); a página é do
  coordenador. Testes do dono: `central/rede-bluetooth-020/juncao/TESTES-DO-DONO.md`.
