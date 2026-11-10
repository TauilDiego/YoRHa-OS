# Data model: a aba DISPLAYS

Os nomes podem mudar na implementação; as formas e as regras, não (spec, "Assumptions").

## Onde cada coisa vive

| Coisa | Onde | Quem escreve | Quem lê |
|---|---|---|---|
| **Arranjos, principal, base e último conjunto** | `$XDG_STATE_HOME/yorha-shell/displays.lua` (+ `.bak`, `.tmp`) | **Só o lado do compositor** (`yorha-displays.lua`), por escrita atômica (`.tmp` + `os.rename`), guardando o anterior em `.bak` | O lado do compositor, na leitura da config. O shell **nunca lê o arquivo**: pergunta ao compositor pelo adaptador. `yorha displays forget` só renomeia pra `.bak` |
| **Tentativa** | Memória Lua do compositor (`YORHA_DISPLAYS.trial`) | O lado do compositor | O shell, por `status()`. Some num reload (o estado Lua é zerado: S4d) |
| **Rascunho** | Memória do shell (`Displays.draft`) | A aba | A aba, `yorha ipc displays dump` |
| **Fatos do conjunto inteiro** (telas apagadas, espelhos, erros de config) | `$XDG_RUNTIME_DIR/yorha-shell/displays-sync.lua` | O ajudante `yorha displays sync` (um processo, sem shell) | O lado do compositor, por `io.open`, num `hl.timer` depois de pedir o ajudante. **Nunca por `hyprctl eval`**: `eval`, `repl` e `dispatch` zeram o `configerrors` que o shell lê (019, 03.11) |

O arquivo de estado é **Lua** (`return { … }`), carregado com `load(texto, "=displays", "t", {})`: só texto, ambiente
vazio, então um `return os.execute(...)` plantado não roda (S6). Motivo: o único leitor e escritor é Lua, que não tem
JSON; o shell recebe o conteúdo pelo adaptador. Ilegível: vai pra `.bak`, nada é aplicado, a aba diz (FR-023).

## O arquivo de estado

```lua
return {
  version = 1,
  -- A base da regra do arquivo (FR-033): as chamadas de hl.monitor e hl.workspace_rule feitas durante a
  -- leitura da config, por seletor, com os campos delas, na última leitura sem erro. Guardada antes de comparar.
  -- (frente A) A lista na ordem das chamadas: a comparação funde por seletor, e durante a leitura confere chamada a
  -- chamada (o prefixo de cada seletor). Guardada no primeiro Keep e depois em todo reload/login sem erro que a mude.
  base = {
    monitors = { { output = "eDP-1", mode = "2560x1600@240", position = "0x0", scale = 1.25 },
                 { output = "desc:Dell Inc. DELL P2425HE", mode = "1920x1080@100", position = "2048x0", scale = 1 },
                 { output = "", mode = "preferred", position = "auto", scale = 1.0 } },
  },                      -- (a base da tela principal, FR-056, é da frente C: sets[*].main_base)
  -- O último conjunto confirmado pelo ajudante (todas as telas conectadas, ligadas ou não), e o que o Lua
  -- via sozinho na hora. Na leitura seguinte da config, se o que o Lua vê bate com `visible`, o conjunto é
  -- `key` (uma tela apagada pelo menu não sai do conjunto: FR-043; S5 mostrou que hl.get_monitors não a lista).
  last_set = { key = "Dell Inc. DELL P2425HE|eDP-1", visible = "eDP-1" },
  sets = {
    -- chave: os ids das telas conectadas, ordenados, separados por "|". id = descrição, ou a porta sem descrição
    -- (FR-044); duas telas com a mesma descrição viram "<descrição>@<porta>" (S5: duas headless têm a mesma, vazia).
    ["Dell Inc. DELL P2425HE|eDP-1"] = {
      main = "Dell Inc. DELL P2425HE",   -- a tela principal (FR-053); nil = nada salvo
      at = 1794210000,                   -- (frente A) a hora do Keep: o conjunto nunca visto herda do mais recente (FR-047)
      ports = { ["eDP-1"] = "eDP-1", ["Dell Inc. DELL P2425HE"] = "DP-1" },   -- (frente A) a porta de cada id no Keep:
                                         -- uma regra por porta editada acha as telas que pega em todo conjunto (FR-034)
      screens = {
        ["eDP-1"] = { mode = "2560x1600@240", scale = 1.25, position = "0x0", transform = 0, disabled = false },
        ["Dell Inc. DELL P2425HE"] = { mode = "1920x1080@100", scale = 1, position = "2048x0", mirror = "none" },
      },
    },
    ["eDP-1"] = { screens = { ["eDP-1"] = { scale = 1.25 } } },
  },
}
```

- **Só o que a pessoa mudou pelo menu** entra em `screens[id]` (spec, Key Entities). Um campo ausente é "o que o
  arquivo ou o compositor derem".
- `mode` é o texto que o Hyprland aceita (`WxH@Hz`, com a taxa exata da lista, FR-007); `position` em px lógicos;
  `transform` 0 a 7 (a aba muda só a rotação e mantém o flip: `(t & 4) | rot`); `mirror` é o **nome** da tela fonte ou
  `"none"` (S5: `mirror = "none"` desfaz).
- **Nunca guardados**: VRR, flip como opção, bitdepth (FR-011). Eles são **carregados** da regra da pessoa na hora de
  emitir (FR-038), nunca copiados pro estado.
- **`ports` e `at` não são campos do menu:** `Y.clean` só vale pra `screens[id]`; `ports` e `at` são do lado de lá e
  ficam fora da comparação e do shell.
- **Migrations**: `version` sobe com o formato; a leitura de uma versão antiga converte na memória e grava na próxima
  escrita (princípio III). A versão 1 é a primeira: não há dado de ninguém a migrar (FR-037).

## O que o compositor sabe de cada tela (lado de lá)

| Fonte | Campos | Limite achado |
|---|---|---|
| `hl.get_monitors()` (Lua, S0) | `name`, `description`, `serial`, `x`, `y`, `width`, `height`, `refresh_rate`, `scale`, `transform`, `available_modes[{width,height,refresh_rate,preferred}]`, `is_mirror`, `dpms_status`, `focused`, `active_workspace` | **Não lista tela apagada nem espelho** (S5); na primeira leitura da config, **vazio** (S11: `monitors_at_load=0`) |
| `hyprctl monitors all -j` (pelo ajudante, S9) | tudo acima mais `disabled`, `mirrorOf` (**o id da fonte**, não o nome, em 0.56.2: S5), `make`, `model`, `serial`, `vrr`, `currentFormat`, `dpmsStatus`, `id` | Só por processo |

## O estado que o adaptador entrega ao shell (`Compositor.displays`)

```text
DisplaysStatus {
  available: bool              // monitorSet verdadeiro, lado de lá presente e na versão certa (FR-027)
  reason: string               // por que não: "include ausente", "yorha-displays.lua de outra versão", "sem compositor"
  version: string              // a versão do lado de lá
  set: { key, ids: [id] }      // o conjunto atual (do ajudante; até ele responder, o visível)
  screens: [{
    id, name, description, make, model, serial, embedded: bool,       // embedded: name starts with eDP-, LVDS- or DSI-
    enabled: bool, mirrorOf: name|"",
    mode: { w, h, hz }, modes: [{ w, h, hz, preferred }], scale, transform, x, y, lw, lh,   // lw, lh lógicos
    saved: { mode?, scale?, position?, transform?, disabled?, mirror? } | null,  // o que o menu guardou pra ela
    fileRule: { output, fields } | null,        // a regra da pessoa que a pega (CONFIG, FR-040)
    substitute: { asked, using } | null         // FR-048: o modo salvo não existe mais
  }],
  main: id|""                  // FR-053: salvo, ou onde o workspace 1 está
  trial: { deadline: epoch, remaining_ms, arrangement, since } | null
  drift: [{ id, field, asked, got }]            // FR-030: o que ficou diferente do pedido
  lastRestore: { why, at, rules, ms }           // pros testes (SC-005)
  lastRevert: { why, at, rules, refused?, diff?, allOffFixed? }   // junção: a aba diz a tela e o modo recusados (FR-026)
  stateFile: "ok" | "missing" | "unreadable"
}
```

## O rascunho da aba (só no shell)

```text
Draft { screens: { [id]: { enabled, mode, scale, transform, x, y, mirror } }, main, dirty: int, messages: [string] }
```

`dirty` é a contagem da placa (`N CHANGES NOT APPLIED`). A colagem (FR-015) roda no rascunho a cada mudança: ordem por
`x` e `y` atuais, bordas encostadas em px lógicos (`floor(width / scale + 0.5)`, trocados em pé), menor posição em `0,0`.
Apply manda o rascunho inteiro como `try(arrangement, 15000)`.

## Fixtures (`specs/001-yorha-base-hud/contracts/fixtures.schema.json`)

| Domínio | Forma (acréscimos à 019) |
|---|---|
| `monitors` | `[{ name, description, make, model, serial, width, height, refreshRate, scale, transform, x, y, focused, disabled, mirrorOf, availableModes: ["WxH@Hz"], embedded }]` |
| `displays` | `{ status: DisplaysStatus parcial, scenario: "refused-mode" \| "mode-gone" \| "twins" \| "no-include" \| "unreadable-state" }` |

Com `monitors` ou `displays` presentes, `monitorSet` é verdadeiro no `Compositor`, e **nada é aplicado**: `try` muda só
a memória e o cenário decide a resposta (FR-062).

## Chaves que saem de `settings.json`

Nenhuma nova. `settings.display.resolution`, `.refresh` e `.scale` continuam na lista `retired` da 019 (FR-059).
`settings reset` não toca em `displays.lua` (FR-037).

## Transições

```text
leitura da config (include no topo)
  lê displays.lua → st (ilegível: .bak, st = nil, aviso)
  visíveis = hl.get_monitors()
  conjunto = st.last_set.key se visíveis == st.last_set.visible, senão a chave dos visíveis
  pra cada regra da pessoa lida (embrulho): anota na base nova;
    casa com uma tela do conjunto com valor salvo → encaminha a regra FUNDIDA (campos da pessoa + salvos)
    é a reserva ("")                              → encaminha, e emite por nome as telas salvas sem regra própria
config.reloaded
  telas salvas que nenhuma regra alcançou → emite por nome
  pede o ajudante (hl.exec_cmd "yorha displays sync"); um hl.timer lê displays-sync.lua quando ele chegar
ajudante chegou (sem erro de config)
  base nova ≠ base gravada, por seletor → esquece as telas daquele seletor em todos os conjuntos; emite a regra
    da pessoa de novo pra elas; grava (base nova, last_set)
  conjunto confirmado ≠ o que o Lua supôs → restaura pro conjunto certo
  com erro de config → não compara, não esquece (FR-035); a base gravada fica
hyprland.start
  (a primeira leitura viu 0 telas: S11) restaura o conjunto; pede o ajudante
monitor.added / monitor.removed
  encerra a tentativa (nada mantido); 1 s sem evento → restaura e pede o ajudante (FR-025, FR-046)
try(arranjo, ms)
  recusa se apagaria todas (FR-049); snapshot; timer ms; emite por nome (com carga FR-038)
keep()      cancela o timer; grava sets[conjunto]; devolve "ok" ou "error: …"
revert()    emite o snapshot; "ok"
timer       = revert("timeout")
forget_set()  volta à regra da pessoa pela mesma tentativa; no keep, apaga sets[conjunto]
```
