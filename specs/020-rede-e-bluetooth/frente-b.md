# Frente B — Bluetooth de verdade (U83, 15.11)

Decisões tomadas pelo recomendado (dono dormindo), para o dono rever:

- **[B-1] Agente de pareamento = `bluetoothctl` dirigido por processo**, não um agente D-Bus próprio. Motivo: o
  Quickshell 0.3.2 não exporta objetos D-Bus, um agente em Python pediria `python-dbus`/`python-gobject` (dependência
  nova) e o `bluetoothctl` (pacote `bluez-utils`) já está em quase toda máquina com Bluetooth no Arch (está na do dono).
  Ele roda como `bluetoothctl --agent KeyboardDisplay`, pede `default-agent` e o shell lê os pedidos (`Confirm passkey`,
  `Enter PIN code`, `Enter passkey`, `Passkey:`, `Accept pairing`, `Authorize service`, `Request canceled`). Os prompts
  não terminam em quebra de linha: um laço do bash entrega o pedaço depois de 0,25 s sem saída. `setpriv --pdeathsig`
  no bash e no `bluetoothctl`: nada fica órfão se o qs morrer. **Sem `bluetoothctl`**, aparelhos sem código (a maioria
  dos fones, como AirPods e Beats) ainda pareiam; o cartão de um aparelho não pareado diz que os com código precisam
  dele. Dependência opcional, não obrigatória (D-7).
- **[B-2] O agente vive só com SYSTEM › Bluetooth na tela** (ou enquanto um pareamento que ele começou continua). Fora
  dela, o agente da pessoa (blueman, etc.) volta a ser o padrão: o bluez passa o padrão pro próximo quando o nosso sai.
- **[B-3] O diálogo de pareamento só aparece na categoria Bluetooth** (antes aparecia em qualquer categoria). Sair da
  categoria com um pedido na tela recusa o pedido. Mudança no `SettingsPage.qml` (arquivo comum) e no teste
  `block-base.sh` (patch para a junção).
- **[B-4] Depois de parear**: marca o aparelho como confiável (`Trusted`, pra fones voltarem sozinhos) e conecta (US5).
- **[B-5] Confirmação de serviço** (`Authorize service`, um aparelho abrindo um perfil): sim para aparelho pareado que
  está conectando, não para os outros.
- **[B-6] bluez fora do ar**: o Quickshell guarda o último adaptador e os aparelhos quando o bluez sai do barramento,
  então "disponível" vem de um vigia do nome `org.bluez` (`gdbus monitor --dest org.bluez`, só com a tela aberta) e
  de uma consulta única na partida (`busctl … NameHasOwner`). O cliente do Quickshell só é criado depois que o bluez
  está no barramento (criado sem ele, avisa WARN e fica vazio). Quando o bluez volta, um `busctl --list tree` esconde o
  que o Quickshell ainda segura e o bluez novo não tem (ex.: adaptador que saiu enquanto o bluez estava parado).
- **[B-7] Bateria** = `Battery1.Percentage` pelo Quickshell (0–1 × 100). Só aparece em aparelho que informa.
- **[B-8] Busca**: `Pair a device` apagada com "Turn Bluetooth on first." com o Bluetooth desligado.
