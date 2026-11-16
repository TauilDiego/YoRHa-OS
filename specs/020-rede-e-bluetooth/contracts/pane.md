# Contrato: lista viva, adaptadores e componentes comuns (frente 0)

## Catálogo
Uma categoria com `"pane": "network"` ou `"pane": "bluetooth"` ganha a lista viva embaixo das linhas.

## Adaptador (`NetworkPane.qml`, `BluetoothPane.qml`, QtObject)
| Membro | O que a página usa |
|---|---|
| `active` (escrito pela página) | a categoria está na tela |
| `caption`, `busy`, `emptyText` | legenda, anel, texto da lista vazia |
| `rows` | `[{ id, label, text, dim }]`: `text` é o valor à direita |
| `cardAt(i)` | `{ title, text, note, meta[] }` do item |
| `actionsAt(i)` | `[{ id, label }]`; uma ação → Enter roda direto; mais → menu de ações |
| `run(i, id)` | roda a ação |
| `ask` | `{ mode: "secret" \| "confirm", title, text, note }` ou null |
| `answer(ok, secret)` | resposta do diálogo |

## Componentes (ds/composites)
- `LiveList`: legenda + contagem + `LoadingRing`, `OptionList` de linhas info (rolagem por linhas inteiras, roda),
  texto de vazio; `fitHeight(room)`, `rowAt(i)`, `list` (o OptionList).
- `SecretDialog`: tinta + Card; `mode` secret (PasswordSquares, Tab mostra, Backspace) ou confirm; `note` em alerta;
  `submitted(secret)`, `confirmed()`, `cancelled()`; `handleKey(event)`; `dumpState()` (sem o segredo).
- Menu de ações: o `ChoicePopup` da página (`actionMenu`).

## `settings dump` (IPC)
- `pane`: `{ pane, count, item, rows ["label | text"], actions, empty, busy, scroll {top, visibleRows, overflows}, list, row, bottomY }`
- `dialog`: `{ shown, mode, title, note, count, reveal }` ou null
- `option`: `"item:<id>"` com o foco num item.
