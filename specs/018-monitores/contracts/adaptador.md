# Contrato: o adaptador (acréscimos da 018)

Soma-se a `specs/007-menu-de-pausa/contracts/compositor.md` e a `specs/019-sistema-real/contracts/compositor-adapter.md`.
Tudo que a aba pede ao compositor passa por aqui (019 FR-044); o único arquivo que fala `hyprctl` continua sendo
`shell/services/compositor/HyprlandBackend.qml`.

## Capacidade

| Capacidade | Hyprland | `none` | Usada por |
|---|---|---|---|
| `monitorSet` | **sim** (o backend tem um lado de lá) | não | A aba DISPLAYS, o atalho Arrange displays… (`requires: monitorSet`) |
| `monitorInfo` | fica até a junção (T039, Q4) | não | nada no catálogo depois da FR-058; sai na junção com a busca como evidência |

**`monitorSet` é do backend, não do include.** Se dependesse de o lado de lá responder, a FR-027 (sem o include, a aba
aparece com Apply apagado e o motivo) e a FR-061 (com `none`, a aba some) não valeriam juntas. Então: `monitorSet`
diz se o backend sabe fazer (Hyprland sim, `NullBackend` não; esconde a aba e o atalho), e `displays.available` diz
se o lado de lá respondeu na versão certa (`reason` diz por que não; apaga Apply). Decisão da frente 0, 09.11.

Com o domínio de fixture `monitors` ou `displays`, `supports("monitorSet")` é verdadeiro e nada é aplicado (FR-062).
No `NullBackend`, falso: a aba e o atalho somem (019 FR-045), e o `pause dump` lista `displays` em `hiddenTabs`.

## Fachada (`Compositor.qml`)

| Membro | Regra |
|---|---|
| `displays: DisplaysStatus` | A última leitura (`data-model.md`). Do fixture, se houver. `reason` é um código: `none` (o backend não tem lado de lá), `missing` (o include não carregou), `version` (outra versão dele), `unreadable` (a resposta não deu pra ler); o texto é do serviço (`Strings.displays.reasons`) |
| `displaysWatching` | O serviço liga enquanto a aba está à vista; o backend relê depois de eventos de tela e de reload só então |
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

- `status()` por `hyprctl repl 'return YORHA_DISPLAYS and YORHA_DISPLAYS.status and YORHA_DISPLAYS.status() or "null"'`,
  que devolve **JSON** (`JSON.parse`; o plano previa Lua serializado e um leitor próprio, que não existe). `"null"`:
  `available = false`, "include ausente"; `version` diferente: "outra versão". As telas vêm de `hyprctl monitors all -j`
  (lido junto, não zera o `configerrors`), com `id`, `saved`, `fileRule` e `substitute` do `status()` por nome; os
  `fields` de `fileRule` só com os campos do menu (nada de `vrr` no shell, FR-011).
- Nenhum `repl` durante uma leitura de config que compara, nem até 1,5 s depois de um `configreloaded` (o ajudante e a
  019 leem o `configerrors` nessa janela).
- `displaysTry(arrangement, ms)`: `arrangement = { screens: { "<porta>": { mode: "WxH@Hz", scale, position: "XxY",
  transform, disabled, mirror } }, main: "<porta>" }`, e vai como `hyprctl repl 'return YORHA_DISPLAYS.try({ screens =
  { ["eDP-1"] = { scale = 1.25 } }, main = "eDP-1" }, 15000)'`. Os nomes e valores entram no literal validados
  (`^[A-Za-z0-9_.:-]+$`, `Number()`, `WxH@Hz`); um inválido não manda nada e responde `displaysDone("try", false, …)`.
  Um pedido por vez; os outros esperam na fila.
- Eventos: `monitoradded`/`monitorremoved` do socket2 (já tratados) pedem `refreshDisplays()` 1,2 s depois (depois da
  restauração do lado de lá); `configreloaded` também.
  *Emenda de 15.11 (fix-monitores-prevalece, FR-030 emendada):* **com a aba fechada**, o `displays` vem do arquivo que o
  lado do compositor reescreve (`$XDG_RUNTIME_DIR/yorha-shell/displays-status.json`, um `FileView` com `watchChanges` e uma
  releitura a cada 3 s, como o `lid.json`), junto com o `hyprctl monitors all -j`, e nunca de um `repl`: um `repl` a cada
  evento zeraria o `configerrors` (a primeira versão desta correção fazia isso, e a US4.7 da `check-018` pegou). Com a aba
  à vista, as leituras de sempre. O serviço só escreve no log uma diferença que ainda vale 2 s depois (com a aba à vista,
  pedindo uma releitura) (`console.info`, `displays: the kept arrangement didn't hold: …` e
  `displays: the kept arrangement holds again`); a página mostra a diferença na placa do mapa enquanto ela valer
  (`page.shown` no dump: o que a placa mostra).
- Com `YORHA_COMPOSITOR=none`, nada disso existe.

## `NullBackend.qml`

`monitorSet: false`, `displays: { available: false, reason: Strings.displays.noCompositor }`, métodos vazios.

## O serviço (`shell/services/Displays.qml`, interface congelada na frente 0)

`screens` (numeradas, com `number`, `label`, `flags`), `screenSet` (`{ key, ids, label }`; no dump sai como `set`,
porque o nome `set` é a função), `mainId`, `draft`, `dirty`, `messages`, `trial`, `drift`, `available`, `reason`,
`applyReason`, `watching`; `set(id, campo, valor)`, `apply()`, `keep()`, `revert()`, `discard()`, `forgetSet()`,
`identify()`, `dump(page)`. O comentário do topo do arquivo é a referência; um membro novo passa por quem coordena.
