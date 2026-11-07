# Contrato: o lado do compositor (`system/hypr/yorha-displays.lua`)

O que a 019 FR-044 chama de "só a leitura é do backend" não vale aqui (spec FR-061): a comparação, a volta dos 15 s e a
restauração rodam **dentro do Hyprland**, no arquivo que o `yorha-shell.lua` inclui, porque precisam valer com o shell
parado, morto ou ausente. Este contrato é o do Hyprland; Niri e Mango terão o seu quando entrarem, e só ligam
`monitorSet` se cumprirem as mesmas garantias.

## Como entra

`system/hypr/yorha-shell.lua` ganha, logo depois de achar o próprio caminho:

```lua
-- The DISPLAYS tab's compositor side (spec 018): saved arrangements, the 15 s trial and the file rule,
-- so they hold with the shell down. Its own state file only (~/.local/state/yorha-shell/displays.lua).
pcall(dofile, here .. "/yorha-displays.lua")
```

O comentário do topo deixa de dizer "It writes nothing": passa a dizer que o único arquivo que o include escreve é o
estado de monitores dele, na pasta de estado do produto, e nunca a config da pessoa.

## O que vive em `YORHA_DISPLAYS` (global Lua da sessão)

| Membro | Para | Garantia |
|---|---|---|
| `version` | O shell confere a versão do lado de lá (FR-027) | Igual à do pacote; diferente, Apply fica apagado |
| `rules`, `ws_rules`, `late_rules` | A base (FR-033) | Só as chamadas feitas durante a leitura entram em `rules`; as de `hl.on` da pessoa ficam em `late_rules` e não contam (S1) |
| `state`, `state_error` | O arquivo de estado lido | Ilegível: `.bak`, `state = nil`, `state_error` diz |
| `set_key()`, `monitors()` | O conjunto | `monitors()` é o que o Lua vê; o conjunto confirmado vem do ajudante |
| `try(arrangement, ms)` | Apply (FR-018) | Relógio **antes** da primeira regra; snapshot do estado de antes; recusa `all off` (FR-049). Responde `"ok N"` |
| `keep()` | Keep (FR-021) | Cancela o relógio **primeiro**; grava (atômico, `.bak`); `"ok"` ou `"error: …"`. Depois da volta: `"error: no trial (reverted or none)"` |
| `revert(why)` | Revert, Esc, o timer (FR-022) | Emite o snapshot; `"ok"` |
| `forget_set()` | Forget this arrangement (FR-029) | Uma `try` com as regras da pessoa; o `keep` dela apaga `sets[conjunto]` |
| `status()` | O adaptador | Um texto Lua serializado (`ser`) com o `DisplaysStatus` de `data-model.md` |
| `sync(text)` | O ajudante entrega os fatos | Chamado **pelo próprio Lua**, lendo `displays-sync.lua`; nunca por `eval` |

Chamadas do shell: `hyprctl repl 'return YORHA_DISPLAYS.<fn>(…)'` (o `repl` imprime o valor; o `eval` imprime só `ok`:
S4, rodada 1). Argumentos entram como literal Lua montado pelo backend, com nomes validados por `^[A-Za-z0-9_.:-]+$` e
números pelo `Number()`, como o `setConfigValues` da 019 já faz.

## Regras de emissão (S1, S3)

- Hyprland com config Lua: **a última regra que casa vale**, por ordem (S1c); duas regras com o **mesmo seletor
  fundem** (S1b); a reserva `""` **não** passa por cima de uma regra específica (S1e); cada `hl.monitor` chamada
  durante a leitura **aplica na hora** (S3-B: 3 aplicações).
- Por isso o lado de lá **não emite no topo**: ele embrulha `hl.monitor` e, quando a regra da pessoa casa com uma tela
  do conjunto com valor salvo, encaminha a regra **fundida** (campos dela + os salvos por cima). Depois da reserva, e no
  `config.reloaded`, emite por **nome da porta** as telas salvas que nenhuma regra alcançou. Um reload sem edição não
  muda o estado de nenhuma tela (S3-E, F, G: 0 transições).
- A regra emitida leva junto os campos da regra da pessoa que o menu não mexe (`vrr`, `bitdepth`, `cm`, `sdr*`, `icc`,
  `reserved*`, `supports_*`, `*_luminance`, e o flip do `transform`): `rule_for(m, saved)` (FR-038, S1d).
- `mirror = "<nome>"` espelha; `mirror = "none"` desfaz (S5). `disabled = true` apaga; a tela some de `hl.get_monitors`
  e dispara `monitor.removed` (S5): o lado de lá marca as telas que ele mesmo apagou e não trata esse evento como saída.

## Limites do Lua do compositor (medidos)

| Limite | Valor | Fonte |
|---|---|---|
| `hyprctl eval` | 250 ms | `ConfigManager.hpp` v0.56.2 (`LUA_TIMEOUT_EVAL_MS`); `try` de 3 telas leva 0,09 ms (S4f) |
| callback de `hl.timer` e de `hl.on` | 50 ms | idem; `revert` leva 0,07 ms, a escrita do estado 0,35 ms (S4) |
| reload | zera **todo** o estado Lua: timers, handlers, globais | `cleanTimers()` + `reinitLuaState()`; S4d |
| `io`, `os`, `load` | disponíveis (`luaL_openlibs`) | S0, S6 |
| `io.popen` | existe, **proibido aqui**: um `hyprctl` de dentro do Hyprland trava o compositor | S6 (não exercido) |
| erros de config | invisíveis pro Lua: sem função, `config.props_refreshed` dá `true` com erro | S0, S6 |

## O ajudante: `yorha displays sync`

Um subcomando do `bin/yorha` (sem shell, sem compositor em Lua), pedido por `hl.exec_cmd` no `config.reloaded`, no
`hyprland.start` e depois do 1 s sem evento de tela. Ele lê, **nesta ordem**, `hyprctl configerrors -j`,
`hyprctl monitors all -j`, `hyprctl workspacerules -j` e `hyprctl getoption -j cursor:default_monitor`, e escreve
`$XDG_RUNTIME_DIR/yorha-shell/displays-sync.lua` (atômico):

```lua
return { t = <epoch>, errors = { … }, monitors = { { name, id, description, make, model, serial, disabled, mirrorOf, … } },
         workspace_rules = { … }, cursor_default_monitor = "…" }
```

O Lua lê o arquivo num `hl.timer` (a cada 100 ms, até 2 s) e chama `sync`. **Nunca** o ajudante usa `hyprctl eval`:
`eval`, `repl` e `dispatch` zeram o `configerrors` que o `FileWins` do shell lê logo depois do `configreloaded` (019). O
`configerrors` lido pelo ajudante vem antes de qualquer chamada dessas na sequência dele.

## `yorha displays forget`

Renomeia `displays.lua` pra `displays.lua.bak`. Sem compositor, sem shell; vale no próximo reload ou login (FR-028).

## `yorha displays dump`

Imprime o `status()` pros testes quando o shell não está no ar (`hyprctl repl`), além do `yorha ipc displays dump` da
aba (FR-064).
