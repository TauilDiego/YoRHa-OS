# Quickstart: como a 017 se prova

Tudo no lab privado (branch `lab-017` e as das frentes), dentro de `lab/perf begin`/`end`, com `NIER_LAB_CPUS=4
NIER_LAB_MEM=4G`, em 1080 e 1,25, e na 0.56.2 (`hypr-iso`) e na 0.57 (`hypr-057`). Nada na máquina do dono.

## Preparar uma VM

```bash
lab/new t-bloqueio-x --from hypr-057        # ou hypr-iso
lab/provision-step sound                    # camada nova precisa pro shell subir
lab/provision-step notify
lab/ssh 'echo "arch:<senha de teste>" | sudo chpasswd'     # só na camada descartável; nunca a do .creds
```

A senha de teste fica numa variável do roteiro e nunca vai pra log, dump ou nome de arquivo (FR-015; a check procura).

## Os instrumentos (já no lab)

| Instrumento | O que faz |
|---|---|
| `lab/017/tampa-falsa.py` | Uma tampa "Lid Switch" por `uinput`, num FIFO (`close`/`open`); roda com `sudo systemd-run` na VM |
| `systemd-inhibit --what=handle-lid-switch …` | Segura o logind pra provar o caso "com outra tela" sem suspender |
| `qmp <vm> '{"execute":"system_wakeup"}'` | Acorda a VM suspensa (`deep`); nunca `s2idle` (trava a VM) |
| `lab/017/sonda-inibe` | Uma janela que pede pra tela não apagar (Wayland) |
| `hyprctl output create headless …` | A segunda tela |

## `lab/check-017`

| Bloco | Prova | Evidência |
|---|---|---|
| `contrato` | Esqueletos respondem; `lock dump`; capacidades com `none` | dump, log |
| `bloqueio` | US1 (menu, `loginctl`, kitty sem teclas, volta das janelas) | `lab/burst`, `LockedHint`, `clients -j` |
| `senha` | US2 (errada, travada com o tempo, Caps Lock, campo vazio) | dump, `faillock --user arch`, `journalctl` |
| `queda` | US3 (`kill -9`, `kill -STOP`, o shell que não volta e o `yorha shell restart` pelo TTY seguido da senha, opção falsa no arquivo de teste) | `lab/burst`, tempos, `LockedHint`, `lab/key` no TTY |
| `telas` | US8 (headless, cartão fixo, teclas pela outra tela, tela saindo) | dump, screenshots |
| `visual` | US10 e FR-008 a FR-013 (estados por fixture, duas rodadas iguais, reduce motion) | `lab/diffshot`, screenshots |
| `sem-uso` | US4 (tempos encurtados, aviso, apagar, os pedidos de não apagar) | dump, `dpmsStatus`, tempos |
| `sono` | US5 (suspender a VM, ordem `PrepareForSleep` → `secure` → solta → kernel, sem `block`) | log, `journalctl -o short-unix`, `systemd-inhibit --list` a cada 1 s |
| `convivencia` | US9 (hypridle de verdade; o outro bloqueador como segunda instância do Quickshell, porque o hyprlock aborta na VM) | dump, log |
| `tampa` | US6 (tampa falsa, com e sem headless, shell parado, sessão que começa fechada, bind da pessoa, `HandleLidSwitch=lock` de teste) | `monitors all -j`, `workspaces -j`, dump |
| `deep` | US7 (fixtures dos modos; o "não dormiu" com um `block` de teste); `/etc` e `/sys/power` iguais antes e depois | dump, `sha256sum`, screenshot |

## O que fica com o dono

A lista por entrega do `plan.md` ("O que muda na máquina do dono"), em `TESTES-DO-DONO.md` na junção.
