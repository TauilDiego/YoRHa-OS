# Contrato: quem mexe em qual arquivo (020)

A base (frente 0) está no commit da `020-rede-bluetooth` citado no tasks.md. A e B partem dele, cada um com
worktree (`020-a-wifi`, `020-b-bluetooth`) e VM próprios. A junção só precisa juntar arquivos separados.

| Arquivo | Dono | Regra |
|---|---|---|
| `shell/services/Network.qml` | **A** | Preencher o objeto `real`; a interface pública (contracts/network-service.md) não muda sem combinar |
| `shell/services/SysNetwork.qml` | **A** | Livre |
| `shell/settings/NetworkPane.qml` | **A** | Livre, mantendo as propriedades/funções do contrato pane.md |
| `shell/fixtures/network-*.json` | **A** | Pode acrescentar campos e arquivos novos |
| `Strings.qml` › `component NetworkStrings` | **A** | Só dentro do bloco |
| `settings-default.json` › categoria `network` | **A** | Só dentro do bloco da categoria |
| `lab/020/block-wifi.sh` (lab-020) | **A** | Novo |
| `shell/services/Bluetooth.qml` | **B** | Preencher o objeto `real`; interface (contracts/bluetooth-service.md) congelada |
| `shell/services/SysBluetooth.qml` | **B** | Livre |
| `shell/settings/BluetoothPane.qml` | **B** | Livre, mantendo o contrato pane.md |
| `shell/fixtures/bluetooth-*.json` | **B** | Pode acrescentar |
| `Strings.qml` › `component BluetoothStrings` | **B** | Só dentro do bloco |
| `settings-default.json` › categoria `bluetooth` | **B** | Só dentro do bloco da categoria |
| `lab/020/block-bluetooth.sh` (lab-020) | **B** | Novo |
| `shell/settings/SettingsPage.qml` | **ninguém** (frente 0/J) | Precisa mudar? Anote no relatório; a junção aplica |
| `shell/ds/composites/LiveList.qml`, `SecretDialog.qml` | **ninguém** | Idem |
| `shell/shell.qml`, `services/qmldir`, `SysProviders.qml`, `SettingsModel.qml` | **ninguém** | Entradas das duas frentes já criadas |
| `Strings.qml` › `LiveStrings` | **ninguém** | Idem |
| `lab/check-020`, `lab/020/block-base.sh` | **ninguém** | A e B rodam `--only base,wifi` / `--only base,bluetooth` |
| `specs/020-rede-e-bluetooth/*` | cada frente marca só as tarefas dela no tasks.md | — |

Se uma frente precisar de algo de um arquivo "ninguém" (ex.: uma tecla nova no SettingsPage), faz a menor
mudança possível, num commit separado com "020 junção:" no título, e diz no relatório.
