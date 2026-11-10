# Contrato: `yorha ipc displays dump` e o `pause dump` (FR-064)

Soma-se a `specs/007-menu-de-pausa/contracts/ipc.md` e a `specs/019-sistema-real/contracts/ipc.md`.

## `displays dump`

```text
{
  available, reason, version,            // de Compositor.displays
  set: { key, ids },
  screens: [ DisplaysStatus.screens[] + { number, label, flags: ["MAIN","CONFIG","90°","OFF","MIRROR"] } ],
  draft: Draft,                          // o rascunho (data-model.md); dirty = a contagem da placa
  dirty: int,
  messages: [ { kind: "warn"|"info"|"error", text } ],   // o que a aba está dizendo (FR-014, FR-030, FR-048, FR-051)
  trial: { deadline, remaining_ms, shownOn: [monitor] } | null,   // o diálogo "Keep this arrangement?" e onde está
  base: { … },                           // o que o lado de lá anotou do arquivo (FR-033), pra US4
  drift: [ { id, field, asked, got } ],  // FR-030
  focus: { list: "screens"|"options"|"all", screen: id, option: id },
  dimmed: { "<screen>.<option>": "<motivo>" },             // linhas apagadas e por quê (FR-006, FR-010, FR-027)
  geometry: { s, list, map, cards: [ { id, rect, header, number } ], plate, footer, dialog }   // px lógicos, como o pause dump
  lost: [ … ]                            // texto que não coube (deve ficar vazio, US9.2)
}
```

`pause dump` ganha `displays: <o mesmo objeto>` quando a aba está à vista, e `hiddenTabs: ["displays"]` quando
`monitorSet` é falso. A lista de abas do `pause dump` passa a ter 6 ids: `apps`, `windows`, `displays`, `log`,
`system`, `power` (FR-001; a check-007 conta).

## `displays` (comandos de teste, só com `NIER_FIXTURES` ou na VM)

| Comando | Faz |
|---|---|
| `yorha ipc displays open` | Abre o menu de pausa em DISPLAYS (o mesmo que `pause tab displays`: o IPC do Quickshell não tem argumento opcional, então `pause open` continua sem argumento) |
| `yorha ipc displays set <id> <campo> <valor>` | Muda o rascunho como uma tecla faria (os testes de colagem) |
| `yorha ipc displays apply` / `keep` / `revert` / `discard` | O que Apply, Keep, Revert e Z fazem |
| `yorha ipc displays identify` | O I |
| `yorha ipc displays forget` | A linha Forget this arrangement (uma `try` com as regras da pessoa) |

Cada um responde `ok` ou `error: …`, como o `pause` já faz.

## `yorha displays` (CLI, sem shell)

| Comando | Faz |
|---|---|
| `yorha displays sync [<token>]` | O ajudante do lado de lá (`contracts/lado-do-compositor.md`) |
| `yorha displays forget` | Renomeia o estado pra `.bak` (FR-028) |
| `yorha displays dump` | `hyprctl repl 'return YORHA_DISPLAYS.status()'`: o JSON como vem, pros testes com o shell parado (`… \| jq`). Sem o lado de lá, sai com 1 e diz por quê |
