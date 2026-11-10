# Contrato: `settings dump` (acréscimos)

Soma-se a `specs/003-settings-popup/contracts/ipc.md`. Os campos antigos não mudam de forma.

| Campo | Forma | Requisito |
|---|---|---|
| `live` | Inclui as linhas `sys.*` | FR-010 |
| `dimmed` | Inclui `available` falso | FR-004 |
| `reasons` | `{ "cat.opt": "motivo" }`, das linhas apagadas por `available` | FR-004 |
| `hidden` | `["cat.opt"]` das linhas que somem; uma categoria vazia não entra em `values` | FR-045 |
| `backend` | `Compositor.backendName` | US7.2 |
| `fileBase` | `{ compositor, shell }` | SC-009 |
| `watching` | A categoria à vista, ou `""` | R5 |
| `card.meta` | `[{ label, value }]`, as linhas do card (o `pause dump` e o `settings dump`) | FR-005 |

`values` traz só as linhas visíveis. Com a janelinha aberta, o `pause dump` traz `system.choice` com `readOnly`, e `pause choice
pick` responde `error` nela numa lista só de leitura. O `choiceGeometry` ganha `first` (a primeira linha à vista) e `overflows`.

**Espera na subida:** como hoje, o `settings dump` pode responder antes de o catálogo ser lido; quem testa abre o menu uma vez.

**Luz noturna (acréscimo de 09.11, `luz-noturna/`, FR-066):** o `settings dump` ganha `night`, do `SysNight.dump()`:

```json
"night": { "mode": "schedule", "start": "20:00", "end": "06:00", "warmth": "medium", "kelvin": 4000, "asked": 4000,
           "warm": true, "next": "06:00", "why": "", "sunrise": "05:10", "sunset": "17:26", "zone": "America/Fortaleza",
           "place": "Fortaleza", "tool": true, "foreign": "", "running": true, "error": "" }
```

`kelvin` é o da Warmth escolhida; `asked`, o último pedido ao adaptador (0 = normal). `why` é `""` ou o caso de borda (`same`,
`noplace`, `polarday`, `polarnight`). Starts at e Ends at fora de Scheduled entram em `dimmed`, e o
motivo ("Choose Scheduled in Night light first.") vem no `card.note` com o foco nelas; `reasons` continua só com o que falta na
máquina.
