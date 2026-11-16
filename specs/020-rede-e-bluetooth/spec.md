# Feature Specification: Rede e Bluetooth de verdade (SYSTEM › Network e SYSTEM › Bluetooth)

**Feature Branch**: `020-rede-bluetooth`
**Created**: 15.11.2026
**Status**: Base (frente 0) entregue; frentes A e B em andamento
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
