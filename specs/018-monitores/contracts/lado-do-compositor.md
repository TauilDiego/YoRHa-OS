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
| `version` | O shell confere a versão do lado de lá (FR-027) | A versão **do contrato** (`"1"`), não a do pacote: sobe quando esta API ou a forma do `status()` muda. Diferente da do shell, Apply fica apagado |
| `rules`, `ws_rules`, `late_rules` | A base (FR-033) | Só as chamadas feitas durante a leitura entram em `rules`; as de `hl.on` da pessoa ficam em `late_rules` e não contam (S1) |
| `state`, `state_error` | O arquivo de estado lido | Ilegível: `.bak`, `state = nil`, `state_error` diz |
| `set_key()`, `monitors()` | O conjunto | `monitors()` é o que o Lua vê; o conjunto confirmado vem do ajudante |
| `try(arrangement, ms)` | Apply (FR-018) | `arrangement = { screens = { ["<porta>"] = { mode, scale, position, transform, disabled, mirror } }, main = "<porta>" }` (um `{ ["<porta>"] = {…} }` sem `screens` também vale). Os campos são validados (`Y.clean`); porta desconhecida, campo desconhecido ou `all off` (FR-049) recusam sem mudar nada. Relógio **antes** da primeira regra; snapshot do estado de antes. Responde `"ok N"` (N regras emitidas) ou `"error: …"`. `ms` de 1 a 60 s |
| `keep()` | Keep (FR-021) | Cancela o relógio **primeiro**; grava só no conjunto da tentativa (FR-045) os campos que a `try` levou, por cima do que já estava salvo pra tela (um campo ausente é "o menu não mexeu"); atômico, `.bak`; `"ok"` ou `"error: not saved: …"` (o arranjo fica na sessão). Depois da volta: `"error: no trial (reverted or none)"` |
| `revert(why)` | Revert, Esc, o timer (FR-022) | Emite o snapshot; `"ok"` |
| `forget_set()` | Forget this arrangement (FR-029) | Uma `try` com as regras da pessoa; o `keep` dela apaga `sets[conjunto]` |
| `status()` | O adaptador, `yorha displays dump` | **Um texto JSON** (uma linha) com o `DisplaysStatus` de `data-model.md`, mais `stateError`, `sync`, `base`, `lateRules`, `lastRestore`, `lastRevert`, `lastTrialEnd`, `emitError`, `loadPhase`, `session`. **Frente A acrescentou** (sem mudar `version`: nada saiu nem mudou de forma): `screens[].substitute = { asked, using }` (FR-048); `setHow` (`saved`, `inherited` pra um conjunto nunca visto, FR-047, ou `none`); `compare` (a última comparação: `changed`, `forgotten`, `hadBase`, ou `skipped` = `"config errors"`/`"no facts"`, FR-033 a FR-035); `savedBase`; `emitted` (as regras que o lado de lá mandou desde a leitura, SC-007); `lastRevert.refused = { screen, id, asked, got }` (FR-026), `lastRevert.diff` (o que sobrou diferente 1 s depois de voltar, FR-022) e `lastRevert.allOffFixed`; `lastRestore.how`, `.substitutes`; `stateFile` também `"missing"`. JSON, e não Lua serializado como o plano dizia: o shell lê com `JSON.parse` e os testes com `jq`, sem um leitor próprio. O `ser` (Lua) fica só pro arquivo de estado |
| `sync(text, token)` | O ajudante entrega os fatos | Chamado **pelo próprio Lua**, lendo `displays-sync.lua`; nunca por `eval`. `request_sync(why)` pede o ajudante com um token novo e espera o arquivo **com aquele token** (100 ms, até 2 s) |
| `known()`, `set_key()` | O conjunto inteiro | `hl.get_monitors()` + os fatos do ajudante + o que o próprio lado de lá apagou ou espelhou (`hidden`); uma tela que os fatos dão como ligada e o Lua não vê saiu |
| `person_rule_for(m)`, `rule_for(m, campos)` | A regra da pessoa e a emitida | Ver "Regras de emissão" |
| `real_monitor`, `restore(why)`, `revert(why)` | Testes e o próprio lado de lá | `revert` sem tentativa: `"error: no trial (reverted or none)"` |
| `plan(mons, key)` | (frente A) O que um conjunto recebe | Os campos por porta (salvos, ou herdados num conjunto nunca visto), com o substituto da FR-048, o espelho sem fonte desfeito (FR-050), a recolagem e a FR-049. A tela principal não está aqui: é a seção da frente C, que embrulha `try`, `revert`, `keep` e `restore` por fora |

**O que a frente A fixou no comportamento** (09.11):

- `try` arma, além do relógio, uma releitura em 1 s (FR-026): um modo pedido que a tela não tem (`hl.monitor` em tempo
  de execução aplica no ciclo seguinte, não dentro da chamada) volta a tentativa inteira na hora, com
  `lastRevert.refused`. Uma tela espelhando a si mesma é recusada.
- `revert` relê 1 s depois: o que sobrou diferente vai em `lastRevert.diff`, e se sobrou tudo apagado a embutida, ou a
  primeira, acende.
- A restauração (login, reload, troca de conjunto) só emite o que difere do estado da tela: um reload ou uma troca que
  acha tudo no lugar não manda regra nenhuma.
- A comparação (FR-033 a FR-036): depois do reload e do login, com os fatos do ajudante sem erro de config, a base nova
  (as chamadas `hl.monitor` da leitura, `base.monitors` no estado) contra a do estado; um seletor diferente esquece, em
  todos os conjuntos, as telas que ele pega (a reserva, as sem regra própria; as portas guardadas em `sets[*].ports` no
  Keep acham as telas de outros conjuntos). A base da principal (FR-056) é da frente C (`sets[*].main_base`). Durante a leitura, uma regra que já difere da base
  vai como a pessoa escreveu (sem o salvo fundido): a edição vale sem passar pelo valor velho. Com erro de config nada é
  comparado e o valor do menu volta (FR-035).
- No login a restauração espera o ajudante (a comparação primeiro: uma edição feita com a sessão desligada conta); os
  `monitor.added` do começo da sessão não são troca de conjunto.
- Uma tela em que o lado de lá mexeu, ao sair, ganha por nome a regra da pessoa: as regras que ele mandou ficam na lista
  do Hyprland e seriam aplicadas no instante em que ela voltasse, antes de o conjunto ser conhecido (SC-006).
- `FALLBACK` (a saída que o Hyprland cria sem tela nenhuma ligada) nunca entra no conjunto.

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
- A regra emitida por nome leva junto **todos** os campos da regra da pessoa que vale pra tela, com os salvos por cima:
  `rule_for(m, saved)` (FR-038, S1d). **Correção do protótipo:** o spike levava só a lista da FR-038 (`vrr`, `bitdepth`,
  `cm`, `sdr*`, `icc`, `reserved*`, …); como a última regra vale inteira, um campo do menu que não foi salvo (o `mode` da
  pessoa, com só a escala salva) caía no padrão. A regra da pessoa é a que o Hyprland escolhe: a última específica que
  casa (porta ou `desc:` por prefixo), fundida com as anteriores do mesmo seletor; sem ela, a reserva `""`.
- Duas telas que a mesma regra `desc:` pega (telas iguais, FR-044): a regra da pessoa vai como está, e cada uma ganha a
  sua regra por nome logo depois (aí a fusão não dá).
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

Um subcomando do `bin/yorha` (`lib/yorha/displays.sh`, sem shell, sem compositor em Lua), `yorha displays sync
[<token>]`, pedido por `hl.exec_cmd` no `config.reloaded`, no `hyprland.start` e depois do 1 s sem evento de tela. O
token (letras, dígitos, `-`, `_`) volta no arquivo, e o Lua só aceita o arquivo com o token que pediu. Ele lê, **nesta ordem**, `hyprctl configerrors -j`,
`hyprctl monitors all -j`, `hyprctl workspacerules -j` e `hyprctl getoption -j cursor:default_monitor`, e escreve
`$XDG_RUNTIME_DIR/yorha-shell/displays-sync.lua` (atômico):

```lua
return { session = "<HYPRLAND_INSTANCE_SIGNATURE>", token = "<token>", t = <epoch>, errors = { … },
         monitors = { { name, id, description, make, model, serial, disabled, mirrorOf, availableModes, … } },
         workspace_rules = { … }, cursor_default_monitor = { option, str, set } }
```

É o JSON das quatro respostas do `hyprctl` passado pra construtor de tabela Lua por um `awk` (sem `jq`, que não está
em `system/deps`, FR-070); o Lua carrega com `load(…, "t", {})`. Um arquivo de outra sessão é ignorado.

O Lua lê o arquivo num `hl.timer` (a cada 100 ms, até 2 s) e chama `sync`. **Nunca** o ajudante usa `hyprctl eval`:
`eval`, `repl` e `dispatch` zeram o `configerrors` que o `FileWins` do shell lê logo depois do `configreloaded` (019). O
`configerrors` lido pelo ajudante vem antes de qualquer chamada dessas na sequência dele.

## `yorha displays forget`

Renomeia `displays.lua` pra `displays.lua.bak`. Sem compositor, sem shell; vale no próximo reload ou login (FR-028).

## `yorha displays dump`

Imprime o `status()` pros testes quando o shell não está no ar (`hyprctl repl`), além do `yorha ipc displays dump` da
aba (FR-064).
