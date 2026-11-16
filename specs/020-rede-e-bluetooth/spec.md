# Feature Specification: Rede e Bluetooth de verdade (SYSTEM › Network e SYSTEM › Bluetooth)

**Feature Branch**: `020-rede-bluetooth`
**Created**: 15.11.2026
**Status**: Frentes 0, A e B entregues; junção J (U84, 16.11) feita, esperando a revisão e os testes do dono
**Input**: dono, 15.11: "implementa também logo uma tela pra configuração de wifi e bluetooth nos ajustes."
Autorização do dono (dormindo): "te autorizo a só ir fazer as telas da maneira que ficar melhor, quero tudo
funcional amanhã pela manhã". As decisões abaixo foram tomadas pelo agente U80 pelo recomendado e
estão marcadas **[D-n]** para o dono rever.

É a onda 3 da spec 019 (linhas Network e Bluetooth da tabela de opções, hoje de mentira). A emenda do
princípio II da constituição já permite ler e mudar rede e Bluetooth em tempo de execução; nunca
instalar driver nem editar arquivo do sistema.

## Decisões de desenho

- **[D-1] Fica em SYSTEM**, nas categorias Network e Bluetooth. Cada categoria vira uma tela de verdade:
  as linhas fixas em cima (liga/desliga e estado) e, embaixo, uma **lista viva** (redes ou aparelhos),
  com legenda e contagem, que cabe na área e rola por linhas inteiras (teclado e roda), sem invadir o
  rodapé (regra do dono). O cursor desce das linhas para a lista com ↓ e volta com ↑; uma só coluna.
- **[D-2] Network**: linhas Wi-Fi (liga/desliga), Wired (o IP do cabo, ou "Cable unplugged"), Airplane mode
  (desliga Wi-Fi e Bluetooth; desligar devolve o que estava ligado). Lista: conectada primeiro, depois as
  salvas, depois por sinal; valor da linha = estado (Connected, Saved, Secured, Open, Connecting…) e o
  sinal em 4 quadrados. Cartão da rede: sinal (None/Weak/Fair/Good/Excellent), segurança e, conectada, o IP.
  Enter: com uma ação só (Connect), conecta direto; com mais (Disconnect, Forget), abre o menu de ações
  (o pop-up de escolha do jogo, colado na linha).
- **[D-3] Senha na tela**: rede protegida e não salva pede a senha num diálogo do jogo (tinta + cartão),
  com os quadrados da tela de bloqueio (PasswordSquares); Tab mostra/esconde; sem som de digitação.
  Senha curta (< 8) ou errada volta a pedir, com o motivo em alerta.
- **[D-4] VPN fica fora desta entrega**: a linha some (era de mentira). Volta numa spec própria se o dono
  quiser; o `nmcli` já liga uma VPN existente, mas criar uma é configuração do sistema.
- **[D-5] Bluetooth**: linhas Bluetooth (liga/desliga) e Pair a device (liga/desliga: procura enquanto
  ligado e enquanto a tela está aberta; sair da categoria para a busca). Lista: pareados sempre (conectado
  primeiro, com a bateria quando o aparelho informa), e os próximos enquanto procura. Ações: Pair (não
  pareado), Connect/Disconnect e Forget (pareado). Código de pareamento: confirmação na tela ("Does X show
  the code 482 913?", Enter/Esc) ou PIN digitado no mesmo diálogo de segredo.
- **[D-6] Sem adaptador ou sem serviço**: as linhas apagam com o motivo no cartão (padrão da 019) e a lista
  diz por quê ("No Wi-Fi adapter on this machine.", "NetworkManager is not running…", "No Bluetooth
  adapter…", "bluez is not running"). A máquina do dono hoje não tem Wi-Fi (iwlwifi falha no probe):
  Wi-Fi apagada com "No Wi-Fi adapter", Wired mostra o cabo e o IP dele, a lista diz o motivo.
- **[D-7] Back-ends**: Quickshell 0.3.2 (o que ele tem de fato está em `plan.md`), completado por `nmcli`,
  `rfkill` e um agente de pareamento onde falta. Nenhuma dependência nova obrigatória.
- **[D-8] Valores falsos antigos** (`settings.network.*`, `settings.bluetooth.*`) são apagados na partida,
  como a 019 fez (FR-007).

## Frente A (U82, 15.11): o que o back-end real faz e as decisões

O que vem do **Quickshell.Networking 0.3.2** (lido no código-fonte da tag v0.3.2 e conferido na VM): os
aparelhos (Wi-Fi, cabo), as redes com sinal, segurança, salva, conectada e estado; `connect()`,
`connectWithPsk()` (com perfil salvo, troca a senha dele e reativa; sem, cria e ativa), `disconnect()`,
`forget()`; o motivo da falha (`connectionFailed`); o liga/desliga do Wi-Fi (`wifiEnabled`), a chave de
hardware (`wifiHardwareEnabled`); o cabo (`hasLink`, `linkSpeed`). O que vem **por processo**: se o
NetworkManager tem o nome no barramento (`busctl`), os endereços (`ip -4 -o addr`), as placas com fio sem
NetworkManager (`/sys/class/net`) e o rfkill (`rfkill -rn`), num `sh` que roda a cada 2 s só com SYSTEM ›
Network na tela (e logo depois de cada ação).

- **[D-A1] Não tocar no `Networking` sem o NetworkManager no ar.** Tocado sem ele, o Quickshell 0.3.2 escreve
  uma linha crítica no log ("Network will not work…") e fica sem back-end a sessão inteira. O serviço só lê
  `Networking.devices` depois que o `busctl` diz que o nome existe; se o NetworkManager para e volta, o
  Quickshell volta a achar os aparelhos sozinho (provado: linhas e lista voltam sem reiniciar o shell).
- **[D-A2] Senha errada.** O NetworkManager sem agente de segredos responde `NoSecrets` quando o aperto de mão
  falha; isso (e `WifiClientFailed`/`WifiAuthTimeout`) volta a pedir a senha com "Wrong password". O perfil
  que a tentativa criou é apagado na hora, pra a rede não ficar "Saved" com a senha errada. Uma rede salva
  cuja senha mudou também pede de novo (e o `connectWithPsk` troca a senha do perfil dela).
- **[D-A3] Modo avião = `rfkill block wlan`** (o lado do Wi-Fi; o Bluetooth é o `Bluetooth.setAirplane` da
  frente B). Como o próprio NetworkManager bloqueia o rádio por rfkill quando o Wi-Fi é desligado, o rfkill
  sozinho não separa "Wi-Fi desligado" de "modo avião": o modo avião é uma flag do shell, guardada em
  `~/.local/state/yorha-shell/network.json` (com o estado do Wi-Fi a devolver), e só vale enquanto o rádio
  continua bloqueado (desbloqueado por fora, acabou). Sem acesso ao `/dev/rfkill`, `nmcli radio wifi`.
  Ligar o Wi-Fi durante o modo avião sai do modo avião.
- **[D-A4] O IP vem do `ip`** (iproute2, sempre instalado), não do `nmcli`: serve também sem NetworkManager.
- **[D-A5] Wired não depende do NetworkManager.** Sem ele, o cabo, a velocidade e o IP vêm do kernel
  (`/sys/class/net/*/carrier`, `speed`, placas com `device`), e a linha continua acesa; Wi-Fi e Airplane
  apagam com o motivo. O cartão do Wired ganha a placa (Device).
- **[D-A6] Wi-Fi da pessoa = o aparelho Wi-Fi que o NetworkManager gerencia** (um rádio que ele deixa de lado,
  ex. servindo de ponto de acesso, não conta).
- **[D-A7] Rede corporativa (EAP) não salva**: sem ação, com a nota "This network needs a company sign-in, set
  up outside the shell." (o shell não monta perfil 802.1X). Senha aceita: 8 a 64 caracteres.
- **[D-A8] Medidor de sinal (A06)**: 4 quadrados desenhados depois do estado, cheios na tinta da linha e vazios
  a 25%, no lugar do texto ■□. Precisa de um campo novo opcional na lista viva (`meter`), que é arquivo da
  junção: patch 02 em `pra-juncao/`.
- **Defeito da frente 0 achado** (patch 01 em `pra-juncao/`): depois do diálogo de senha fechar, nenhuma tecla
  chegava mais na página.

## User Scenarios & Testing

### US1 — Conectar no Wi-Fi pela tela (P1)
A pessoa abre SYSTEM › Network, desce até a rede, Enter, digita a senha, Enter: a linha vira
Connecting… (anel) e Connected; o cartão mostra o IP.
1. Rede aberta: Enter conecta sem pedir nada.
2. Senha errada: o diálogo volta com "Wrong password. Try again."
3. Rede salva: Enter abre Disconnect/Forget; Forget tira o "Saved".
4. 30+ redes: a lista rola por linhas, o cursor sempre à vista, nada passa do rodapé; a roda rola.

### US2 — Ligar e desligar rádios (P1)
Wi-Fi off esvazia a lista com o motivo; Airplane mode desliga Wi-Fi e Bluetooth e, ao sair, devolve.

### US3 — Cabo (P2)
Wired mostra o IP com o cabo, "Cable unplugged" sem ele, apagada sem placa de rede com fio.

### US4 — Aparelhos Bluetooth (P1)
Pareados sempre na lista; Connect/Disconnect/Forget; bateria quando informada.

### US5 — Parear (P1)
Pair a device ligado procura; o próximo aparece; Enter → Pair; confirmação do código na tela; pareia e
conecta. Sair da categoria desliga a busca.

### US6 — Sem adaptador / sem serviço (P1)
Os estados de D-6, legíveis, sem erro no log.

## Requirements

- **FR-001** As duas categorias têm linhas fixas e uma lista viva abaixo, numa coluna só (D-1).
- **FR-002** A lista cabe na área e rola por linhas inteiras (teclado, roda); nunca invade o rodapé.
- **FR-003** A lista muda em tempo real e o cursor fica no mesmo item, ou num que ainda existe.
- **FR-004** Network: Wi-Fi, Wired, Airplane mode; lista ordenada (D-2); cartão com sinal, segurança, IP.
- **FR-005** Conectar pede a senha na tela quando precisa; senha curta/errada volta a pedir com o motivo (D-3).
- **FR-006** Disconnect e Forget por rede.
- **FR-007** Airplane mode desliga Wi-Fi e Bluetooth e devolve o estado anterior ao sair.
- **FR-008** VPN fora (D-4).
- **FR-009** Bluetooth: liga/desliga; Pair a device procura só com a tela aberta (D-5).
- **FR-010** Pareamento com confirmação de código ou PIN na tela; cancelar desfaz o pareamento.
- **FR-011** Connect, Disconnect, Forget por aparelho; tipo e bateria no cartão.
- **FR-012** Sem adaptador/serviço: linhas apagadas com motivo e a lista com o motivo (D-6).
- **FR-013** Nenhuma escrita em arquivo do sistema; nenhuma dependência nova obrigatória (D-7).
- **FR-014** Valores falsos antigos apagados na partida (D-8).
- **FR-015** Sem som de digitação; o anel Loading_Circle é a animação de carregar; texto cortado rola.
- **FR-016** Tudo funciona com fixture (domínios `network` e `bluetooth`), nos dois perfis.

## Success Criteria
- **SC-001** `lab/check-020 base` PASS nos dois perfis (fixtures).
- **SC-002** `lab/check-020 wifi` (frente A, mac80211_hwsim + hostapd) e `bluetooth` (frente B) PASS.
- **SC-003** check-003 e check-019 catalog sem FAIL novo.
- **SC-004** O dono conecta no Wi-Fi e pareia um aparelho na máquina dele (quando tiver Wi-Fi).
