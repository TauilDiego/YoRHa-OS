# Contrato: o lado do compositor (acréscimos da 017)

## `yorha-shell.lua`

Antes do resto, com `pcall`, e sempre antes da config da pessoa (que vence, D2):

```lua
pcall(hl.config, { misc = { allow_session_lock_restore = true,       -- 017 R1 (B2)
                            key_press_enables_dpms = true,           -- 017 R7 (B7)
                            mouse_move_enables_dpms = true } })
```

O comentário do topo passa a citar as três opções.

## `yorha-displays.lua` (da 018): a tampa

Emenda ao `specs/018-monitores/contracts/lado-do-compositor.md`, feita na frente C com a 018 na `main` (Q4).

| Ponto | Regra |
|---|---|
| Achar o switch | `hl.get_devices()` (0.57) pelo switch de tampa; sem ele, `"Lid Switch"` (o nome do driver ACPI, B8) |
| Bind da pessoa (FR-048) | O embrulho da 018 anota `hl.bind` durante a leitura; um bind `switch:` de tampa da pessoa desliga a parte do produto, e `status().lid.personBind = true` |
| Registrar | `switch:on:<nome>` e `switch:off:<nome>` no `config.reloaded`/`hyprland.start`, depois da leitura, com `{ locked = true }` |
| Fechar | Com outra tela ligada (`hl.get_monitors()`, sem a embutida): `hl.monitor({ output = <embutida>, disabled = true })`, `lid.offByLid = <embutida>`; não grava o estado, não é mudança de conjunto (018 FR-043); os workspaces vão pra outra tela (B9). Sem outra tela: nada |
| Abrir | `disabled = false` na mesma regra (o seletor funde, B9) e a restauração do conjunto (que devolve os workspaces), salvo se o arranjo do conjunto mandar a embutida desligada |
| FR-049 da 018 | Com `lid.closed`, a embutida não conta como "tela que pode acender": a guarda de "nenhuma tela" não a acende |
| A última outra tela sai com a tampa fechada | Nada acende (FR-043, FR-044); o logind ou o shell (`Lid`) suspende |
| A sessão começa fechada | O ajudante `yorha displays sync` lê `LidClosed` (`busctl get-property`) e o Lua aplica a mesma regra |
| `status().lid` | `{ closed, offByLid, personBind, device }` |
