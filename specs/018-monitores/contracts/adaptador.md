# Contrato: o adaptador (acréscimos da 018)

Soma-se a `specs/007-menu-de-pausa/contracts/compositor.md` e a `specs/019-sistema-real/contracts/compositor-adapter.md`.
Tudo que a aba pede ao compositor passa por aqui (019 FR-044); o único arquivo que fala `hyprctl` continua sendo
`shell/services/compositor/HyprlandBackend.qml`.

## Capacidade

| Capacidade | Hyprland | `none` | Usada por |
|---|---|---|---|
| `monitorSet` | sim, **se** o lado de lá responder (`YORHA_DISPLAYS.version` igual à do shell) | não | A aba DISPLAYS, o atalho Arrange displays… (`requires: monitorSet`) |
| `monitorInfo` | fica (019) | não | nada no catálogo depois da FR-058; o plano tira se ninguém mais usar |

Com o domínio de fixture `monitors` ou `displays`, `supports("monitorSet")` é verdadeiro e nada é aplicado (FR-062).
No `NullBackend`, falso: a aba e o atalho somem (019 FR-045), e o `pause dump` lista `displays` em `hiddenTabs`.

## Fachada (`Compositor.qml`)

| Membro | Regra |
|---|---|
| `displays: DisplaysStatus` | A última leitura (`data-model.md`). Do fixture, se houver |
| `refreshDisplays()` | Pede uma leitura (`status()`); a aba chama ao abrir, a cada 1 s enquanto à vista (FR-052) e nos eventos de monitor |
| `signal displaysRead(status)` | Uma por leitura terminada |
| `displaysTry(arrangement, ms): void` | Apply; a resposta vem em `displaysDone("try", ok, text)` |
| `displaysKeep()`, `displaysRevert()`, `displaysForgetSet()` | Idem, com `"keep"`, `"revert"`, `"forget"` |
| `signal displaysDone(op, ok, text)` | `text` é o que o compositor respondeu (`"ok 2"`, `"error: no trial (reverted or none)"`) |
| `setMainScreen(id)` | Entra no `arrangement` da `try` (`main`); separado só pra ler: `displays.main` |
| `focusMonitor(name)` | `hl.dsp.focus({ monitor })`, já usado pela check-019; a aba usa pra Identify e pro diálogo |
| `monitorInfo`/`focusedMonitorInfo` | **Sai** com a FR-058, se a busca não achar outro uso (`shell.qml` usa `refreshFocusedMonitor`, que fica) |

Os métodos nunca lançam. Um pedido no meio de uma leitura de config que compara (`readConfig` da 019) espera ela
terminar, porque `repl` zera o `configerrors` (a mesma regra do `setConfigValues`).

## `HyprlandBackend.qml`

- `status()` por `hyprctl repl 'return YORHA_DISPLAYS.status()'`, convertido de Lua serializado pra objeto por um
  leitor pequeno (só `{}`, `[k] = v`, strings `%q`, números, booleanos; é o formato do `ser` do lado de lá). Falha, ou
  `nil`: `displays.available = false` com `reason`.
- `displaysTry`: `hyprctl repl 'return YORHA_DISPLAYS.try({ ["eDP-1"] = { scale = 1.25, … } }, 15000)'`. Os nomes e
  valores entram no literal validados (`^[A-Za-z0-9_.:-]+$`, `Number()`, `WxH@Hz`).
- Eventos: `monitoradded`/`monitorremoved` do socket2 (já tratados) pedem `refreshDisplays()` 1,2 s depois (depois da
  restauração do lado de lá); `configreloaded` também.
- Com `YORHA_COMPOSITOR=none`, nada disso existe.

## `NullBackend.qml`

`monitorSet: false`, `displays: { available: false, reason: Strings.displays.noCompositor }`, métodos vazios.
