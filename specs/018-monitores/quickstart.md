# Quickstart: validar a 018

Tudo roda no lab privado (`YoRHa-OS-private/lab/`, branch `lab-018`), nunca no host. Cada rodada: `NIER_LAB_VM=<vm>
NIER_LAB_CPUS=4 NIER_LAB_MEM=4G`, com `lab/perf begin "<teste>"` antes (e `lab/perf status` logo depois, pra conferir
que a sessão abriu) e `lab/perf end --result …` depois. Nos dois perfis (1080 e `hidpi`, escala 1,25) e nas duas versões
(`hypr-iso` 0.56.2, `hypr-057` 0.57.0).

## Preparar

```
lab/new t-displays-<x> --from hypr-iso        # ou --from hypr-057
NIER_LAB_PROFILE=hidpi lab/up t-displays-<x>  # pelo portão: gated_up, ou o próprio check
YORHA_REPO=<worktree> lab/sync
```

A segunda e a terceira tela são saídas `headless` (`hyprctl output create headless <nome>`): sem descrição, uma lista de
modos (1920x1080@60) mas aceitam qualquer modo, e disparam `monitor.added`/`monitor.removed` (S5). Elas provam a lógica;
modelo e serial de verdade ficam na lista do dono.

## As sondagens (feitas; a rerodar só se o lado de lá mudar de desenho)

```
lab/018/sondagens t-displays-56; lab/018/sondagens t-displays-57
```

**Esperado:** `results.txt` sem FAIL (os INFO são achados), `sondagens.md` atualizada.

## Rodar a check-018

```
lab/check-018 [--only lado,tentativa,arquivo,conjuntos,aba,mapa,visual,telas,principal,avisar,colagem,display] [--profile 1080|hidpi|both] [--hypr 056|057] [pasta]
```

| Bloco | Cenários | Esperado em poucas palavras |
|---|---|---|
| `lado` | FR-027, FR-061, S0 | `YORHA_DISPLAYS.version` igual ao do shell; sem o include, Apply apagado com o motivo; `yorha displays dump` responde com o shell parado |
| `tentativa` | US2.1 a US2.13, SC-002, SC-003 | 20 rodadas por caso (normal, `kill -STOP`, `kill -9`): tudo de volta em até 18 s; `sha256sum` do estado igual sem Keep; reload e tela saindo encerram; VM desligada à força e o login seguinte |
| `arquivo` | US4.1 a US4.11, SC-004 | Reload sem edição mantém o menu com **0 transições** de estado; cada tipo de edição esquece só o seletor editado; `sha256sum` do `hyprland.lua` igual; erro de config não esquece |
| `conjuntos` | US5.1 a US5.11, SC-005 | Com o shell parado (`pgrep`), 20 idas e voltas da headless, cada uma restaurada em até 3 s; nunca todas apagadas (SC-006) |
| `aba` | US1.2 a US1.6, US1.8, US2.1 a US2.3, US2.10, US2.12, US4.11, US5.4, SC-001 (fixtures) | Cada linha igual ao fixture ou apagada com motivo; VRR, Flip e "This menu wins" ausentes (busca); CONFIG; telas iguais |
| `telas` | US1.1, US1.2, US1.5 a US1.7, US1.9, US5.10, SC-001 (sem fixture) | Cada linha igual ao `monitors all -j`; a headless entrando com a aba aberta |
| `mapa` | US3.1 a US3.10 | Colagem sem buraco nem sobreposição (contas no `monitors all -j`), arrastar 1:1 (`lab/burst` + `lab/click`), M, S, espelho tracejado, Identify |
| `principal` | US6.1 a US6.5 (a US6.3 confere o limite documentado da FR-055: o ponteiro dentro da tela que sobrou) | `workspaces -j`, `clients -j`, `cursorpos` depois de um login |
| `avisar` | US7.1 a US7.3, SC-007, FR-030/031 (emenda de 15.11) | Com um `hl.on` que re-cola: o arranjo mantido fica e em 30 s o produto não pediu nada além do Apply; sem ele, uma mudança de fora (`hyprctl eval`): não briga, o log avisa com a aba fechada, a aba e a placa avisam; reload: o aviso some |
| `colagem` | FR-031 (emenda de 15.11), SC-007 | O `monitors.lua` do dono (com a auto-colagem, adaptado à VM) e o estado dele: o arranjo salvo fica no login, no reload (sem piscar), com o Dell fora e de volta, 30 s sem laço, e num novo arranjo pela aba |
| `display` | US8.1 a US8.4 | Display com 3 linhas; Arrange displays… abre a aba; `none` esconde as duas; check-003 passa |
| `visual` | US9.1 a US9.6, SC-010 | `geometry` sem corte, 280 ms no `lab/burst`, Reduce motion parado, contraste 4,5:1 |

## A rodada inteira (SC-008)

Em 1080 e em 1,25, nas duas versões, cada uma medida: `check-003`, `004`, `007`, `008`, `013`, `014`, `015`, `019` e
`018`. **Esperado:** sem FAIL, `ui.log` sem WARN nem ERROR além dos marcados `expected-warn`.

## Antes e depois (SC-010)

Um screenshot por estado da aba (lista, opções, mapa, diálogo, OFF, espelho, CONFIG, aviso) e de SYSTEM › Display, antes
e depois, nas duas telas, em `out/018-antes-depois/`. Quem abre no Chrome do dono é quem coordena.

## A lista do dono (SC-009)

`TESTES-DO-DONO.md`, marcada item por item na entrega, com a data da rodada no hardware dele (P1 da spec).
