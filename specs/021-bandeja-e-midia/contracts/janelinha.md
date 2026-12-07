# Contrato: a janelinha (congelado pela frente 0)

É o contrato que as frentes B, C e D desta spec e a spec 023 usam. Mudar este arquivo durante o paralelo: a frente para e avisa quem
coordena. A frente 0 entrega `Popups.qml` com esta interface e um caminho simples (abre um cartão sem animação), pra C e D
desenharem os conteúdos antes de a B terminar.

## O controlador: `shell/services/Popups.qml` (singleton)

| Propriedade | Tipo | Notas |
|---|---|---|
| `kind` | string | `""` (nenhuma) ou o `kind` aberto |
| `phase` | string | `closed` \| `opening` \| `assembling` \| `open` \| `swapping` \| `closing` (data-model) |
| `screen` | string | nome da tela |
| `anchor` | var | `{ x, w }` em px lógicos da tela, ou `null` (centrada) |
| `trigger` | string | id do gatilho aberto (`status:sound`, `tray:<id>`, `clock`, `update`, `arrow`) |
| `byKeyboard` | bool | aberta por atalho ou IPC |
| `ring` | list | os `kind` da volta do Tab, na ordem da barra, só os que existem agora |
| `interactive` | bool | `true` a partir de `assembling` |

| Função | O que faz |
|---|---|
| `toggle(kind, trigger, screen, anchor)` | fechada → abre; a mesma aberta → fecha; outra aberta → troca |
| `open(kind, trigger, screen, anchor, byKeyboard)` | abre ou troca |
| `close()` | fecha com animação (na hora com Reduce motion) |
| `closeNow()` | fecha sem animação (bloqueio, o menu de pausa abrindo, o app do menu sumindo) |
| `step(dir)` | Tab (+1) / Shift+Tab (−1) na `ring` |
| `register(kind, spec)` | `spec = { component, available: () => bool, trigger: string }`; chamado pelo `Registry` |
| `dump()` | o campo `popup` do `hud dump` |

**Sinais:** `opened(kind)`, `closed(kind)`.

**Regras:** uma só em todas as telas; `Lock.covering` → `closeNow()`; abrir o menu de pausa → `closeNow()`; `available()` falso →
`open` não faz nada e o `kind` sai da `ring` (FR-011 da 021, FR-006 da 023).

## O conteúdo (um componente por `kind`)

`shell/popup/contents/Registry.qml` registra cada `kind` com seu componente. A 023 acrescenta `sound`, `network`, `bluetooth` e
`power` ali (uma linha cada). O cartão (`BarPopupCard`) cria o conteúdo num `Loader` e lê dele:

| Propriedade do conteúdo | Tipo | Notas |
|---|---|---|
| `title` | string | o título da faixa em caixa alta (`""` = cartão sem faixa: o menu do app) |
| `summary` | string | o valor à direita da faixa (`64%`, `MUTE`, o nome da rede) |
| `footer` | var | `{ label: "SYSTEM › Sound", category: "sound", row: "" }` ou `null` |
| `wide` | int | largura em px de jogo (padrão 560) |
| `rows` | list | as linhas pra montagem em cascata e pro dump: `[{ id, label, value, dimmed, reason }]` |
| `list` | var | lista rolável, ou `null`: `{ items, first, last, cut, cutBottom, busy }` |
| `loops` | list | laços que o conteúdo mantém vivos enquanto aberto (`["network.probe"]`); vazio na 021 |
| `keys(event)` | função | recebe ↑↓←→, Enter, Esc antes do cartão; devolve `true` se tratou |
| `enter()` / `leave()` | funções | a cascata da montagem e a saída da troca (o cartão chama nos tempos dele) |

O cartão cuida de: faixa (título digitando, valor), corpo com teto entre a barra e a borda de baixo, rolagem por linha inteira
(teclado e roda: 1 entalhe = 1 linha), sombra dura, rodapé com o atalho (`shell.openSystemAt(category, row)`), pipa, Tab/Esc.
O conteúdo nunca muda medidor pela roda (FR-012 da 021, FR-008 da 023).

## Linhas ligadas ao SYSTEM

Um conteúdo que mostra linhas do SYSTEM usa `OptionRow` com a mesma entrada do catálogo (`SettingsModel.rowById("<categoria>/<id>")`)
e o mesmo provedor `sys.*`. Mexer na janelinha muda o SYSTEM e vice-versa (FR-024 da 021, FR-007 da 023). Um conteúdo pode trocar o
`step` de um medidor (`stepOverride`), pela resposta à pergunta P1.

## Gatilhos

| Gatilho | `trigger` | `kind` |
|---|---|---|
| Relógio ou clima (com local) | `clock` | `date` |
| Selo UPDATE | `update` | `update` |
| Setinha da gaveta (esquerdo ou direito) | `arrow` | `tray` |
| Clique direito num ícone da bandeja (ou esquerdo com `onlyMenu`) | `tray:<id>` | `traymenu` (o `id` vai em `Popups.menuItem`) |
| Ícone de estado | `status:<kind>` | o da 023, se registrado; senão `shell.openSystemAt(categoria)` |

## IPC

`yorha ipc popup toggle <kind>` / `open <kind>` / `close` / `dump`: abre no monitor focado, com `byKeyboard = true` (FR-017).

## Congelamento (06.12, frente 0)

Congelado com o esqueleto (`shell/services/Popups.qml`, `shell/popup/BarPopupLayer.qml`, `BarPopupCard.qml`,
`shell/popup/contents/`). Acréscimos que o esqueleto trouxe e que valem como contrato:

- `register(kind, spec)`: `spec` também aceita `order` (int, a ordem da barra na `ring`) e `ring: false` (fora da volta do Tab:
  `traymenu`). `Registry.qml` registra `date` (sempre), `update` (`Updater.available`), `tray` (Tray On e algo na gaveta) e
  `traymenu` (Tray On, fora da volta).
- `menuItem` (string): com `kind` `traymenu`, o `id` do item (vem de `trigger` `tray:<id>`).
- `openSystem(footer)` e o sinal `systemRequested(category, row)`: o rodapé e o traço do clima chamam `Popups.openSystem({ category,
  row })`; o `shell.qml` liga o sinal a `shell.openSystemAt(category, row)` (o SYSTEM abre na categoria com o foco na linha).
- `detail`: função posta pela camada (`() => ({ box, summary, rows, list, menu, loops })`), lida por `dump()`.
- Conteúdo: a base `shell/popup/contents/PopupContent.qml` tem os membros da tabela acima (e `s`, `menu`); cada conteúdo é um
  `PopupContent { … }`.
- O esqueleto abre e fecha na hora (`phase` só `open`/`closed`); as outras fases e os tempos são da frente B.

## Acréscimos das frentes, registrados na junção (06.12)

Só acréscimos; nada do congelado mudou de nome nem de sentido.

- `Popups` (frente B): `serial` (conta aberturas e trocas), `at` e `closingAt` (ms do relógio do processo em que a última
  abertura/troca e o último fechamento começaram), `pending` (troca pedida durante a abertura), `anchors` (onde cada gatilho foi
  clicado, por tela: `"<trigger>@<tela>"` → `{ x, w }`; a volta do Tab usa e, sem registro, centra), `quick` (`Tokens.instant` ou
  Popup pace Direct), `openOn`/`triangles`/`pace` (as chaves da Top bar), `advance(from, to)` (o cartão diz que uma fase acabou),
  `hoverEnter(kind, trigger, tela, anchor)`/`hoverLeave()`/`cardHover(dentro)` (Open on: Hover; com Click não fazem nada).
- `toggle` do `traymenu`: o mesmo ícone fecha, outro ícone troca.
- Gatilhos com hover (junção): relógio e clima (DATE), ícones de estado com janelinha registrada (a 023), selo UPDATE. A bandeja
  fica de fora: o hover da setinha já abre a gaveta, e o do ícone mostra a dica.
- `Registry`: `tray` existe com Tray On e algum app vivo na bandeja (só fixados ou só ocultos também: a setinha continua e abre a
  TRAY; frente C).
- `PopupContent.maxBody` (junção, pedido da C): a altura que sobra pro corpo (a tela menos a barra, as margens, a faixa e o
  rodapé); o cartão põe e o conteúdo se limita a ela (`TrayMenu`, `TrayPopup`/`TrayAppRows`).
- `TrayMenu.forItem` (junção): o menu de um item sem passar pelo `Popups` (a galeria).
- **Teclado e máscara da camada (frente B, 0.56.2):** uma camada com teclado `Exclusive` recebe todo clique de todas as telas e a
  máscara não deixa a faixa da barra de fora. A janela da janelinha começa sob a barra (margem de cima inteira, em px lógicos e
  físicos), sem máscara, e o teclado é `Exclusive` por 150 ms depois de cada abertura ou troca e `OnDemand` depois (o Hyprland
  mantém o teclado na camada: o Esc segue fechando sem clicar antes). A placa do gatilho fica logo abaixo da borda da barra.
- Submenu do app (frente C): abre **no lugar** do menu, com uma primeira linha `◂ <nome>` que volta (← também), e não ao lado
  (uma janelinha por vez; decisão do dono na página da junção).
