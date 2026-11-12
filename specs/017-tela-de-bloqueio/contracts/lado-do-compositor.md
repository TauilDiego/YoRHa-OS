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

**Frente C (09.11, U63):** feito como está acima, numa seção no fim do `yorha-displays.lua`; a emenda está em
`specs/018-monitores/contracts/lado-do-compositor.md` ("A tampa"). Acréscimos ao que esta tabela diz: o `status().lid` também
traz `hasLid`, `inner` (a embutida), `otherOn`, `registered` e `last`; o estado vai também pra
`$XDG_RUNTIME_DIR/yorha-shell/lid.json` (o shell lê dali, sem `repl`; o Lua relê depois de um reload); os globais de teste
`YORHA_LID_OUTPUT` e `YORHA_LID_SWITCH`. Na 0.57 o `hl.get_devices()` é uma lista de `HL.Device` (`name`, `type` = `"switch"`);
o ajudante dá o `hyprctl devices -j` onde ele não existir.

**Emenda de 12.11 (FR-089, `fix-tampa-estado`):** a memória da tampa é conferida com o `LidClosed` do logind ao subir e a cada
reload (o ajudante) e, enquanto ela diz fechada, a cada 3 s por `yorha displays lid <token>` (`hl.exec_cmd`, o arquivo
`lid-logind.lua` lido a cada 100 ms até 2 s, como o `displays-sync.lua`). Aberta no logind é `Y.lid_open("logind")`. O
`lid.json` ganha `check` (`{ status, at, logind }`, a última conferência) e `reconciled` (`{ at, why }`, quando a conferência
abriu a tampa). Um `YORHA_DISPLAYS_HELPER` de teste desliga a conferência periódica, a menos que `YORHA_DISPLAYS_LID_HELPER`
também seja posto.
