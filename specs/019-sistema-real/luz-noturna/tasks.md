---
description: "Tarefas da 019, acréscimo: Display › Night light"
---

# Tasks: Display › Night light

**Input**: `spec.md` e `plan.md` desta pasta; o contrato da 019 (`../contracts/`).

**Formato:** como em `../tasks.md`. `[P]` roda em paralelo com as outras tarefas `[P]` da mesma fase, cada uma com worktree e
VM próprios. Toda tarefa de teste roda dentro de `lab/perf begin`/`end`, com `NIER_LAB_CPUS=4 NIER_LAB_MEM=4G`, e no máximo 4
VMs no lab inteiro (a 018 também está usando). Os caminhos `lab/…` são do repositório privado, que não recebe push. Nenhuma
tarefa roda na máquina do dono. Agentes commitam só nas branches deles.

**Começa só com a spec e o plano aprovados pelo dono.**

---

## Phase 1: Fora do caminho da 018 (pode começar já)

**Purpose**: provar o hyprsunset na VM e fazer as contas, só em arquivos novos.

- [x] L001 Criar a branch `lab-019-luz` a partir da `lab-instalacao-dono`, na worktree `YoRHa-OS-private-wt/lab-019-luz`, e uma
  camada de VM com `hyprsunset` instalado (`t-luz-1` sobre `hypr-iso`, 0.56.2; `t-luz-57` sobre `hypr-057`). **Evidência:**
  `git log -1 lab-019-luz`, `pacman -Q hyprsunset` nas duas.
  **Feito (09.11, U49):** `lab-019-luz` sai da `e22d116`; o passo novo `lab/provision-step night` instala só o `hyprsunset`
  (sem `-y`, Archive do dia). `t-luz-1`: Hyprland 0.56.2-4, hyprsunset 0.4.0-3; `t-luz-57`: 0.57.0-3, hyprsunset 0.4.0-3
  (`version.txt` em `central/luz-noturna/fase-1/sonda-05{6,7}/`). As duas VMs foram removidas no fim; o passo refaz.
- [x] L002 [P] Sondagens S1 a S4 do `plan.md` (item 6) nas duas VMs, sem o shell, por um script `lab/019/sonda-luz`, e o
  resultado em `specs/019-sistema-real/luz-noturna/sondagem.md`, com o resumo do `lab/perf`. **Evidência:** `results.txt` das
  duas versões. **Portão:** se S1 ou S3 mudarem o desenho, corrigir `plan.md` antes da L006.
  **Feito (09.11, U49):** [sondagem.md](sondagem.md). S1, S2 e S4 confirmam o desenho nas duas versões. **S3 mudou o backend:** o
  segundo hyprsunset tira o socket do primeiro (9 em 12 na 0.57), então IPC sem resposta vira parar e subir de novo; `plan.md`
  item 1 já corrigido. `results.txt` em `central/luz-noturna/fase-1/sonda-056/` e `sonda-057/`.
- [x] L003 [P] `lab/019/sol-ref`: a tabela de referência (12 fusos × 4 datas, com o polar), em Python num container `archlinux`,
  salva em `lab/019/sol-ref.tsv`. **Evidência:** a linha de Fortaleza em 2026-11-09 dá 05:10 e 17:26.
  **Feito (09.11, U49):** 49 linhas (mais Berlin em 29.03), por outro método (altura do Sol, Astronomical Almanac, bisseção);
  Fortaleza 09.11: 05:10 e 17:26. Lugares do `zone.tab` e depois do `zone1970.tab` (o segundo não tem Longyearbyen; sondagem.md).
- [x] L004 [P] `shell/services/nightsun.js`: `parseZoneTab`, `sunTimes`, `stateAt` (plano, item 3), sem QML e sem processo,
  comentários em inglês. **Evidência:** a L007.
  **Feito (09.11, U49):** e também `zoneName`, `halfHours`, `clockText`. Antes da L012, o `lab/019/sol-check` (container `node`,
  `TZ` de cada fuso): as 49 linhas dentro de 1 min, erro máximo 0,07 min, e 23 casos do `stateAt`/`zoneName`, todos PASS
  (`central/luz-noturna/fase-1/sol-check.txt`). As equações são as da planilha da NOAA: a série de Fourier errava até 8,6 min.
- [x] L005 [P] `shell/services/SysNight.qml`: o provedor do item 2 do plano, ainda fora do `qmldir` e do catálogo, e
  `lab/019/block-night.sh`, ainda fora da lista da `check-019` (os casos com fixture do item 7). **Evidência:** o arquivo carrega
  num `qs` de teste na `t-luz-1` sem erro de QML (`ui.log`).
  **Feito (09.11, U49):** numa cópia do shell com a linha no `qmldir` e um `IpcHandler night` (só na cópia), `ui.log` sem WARN nem
  ERROR, com e sem fixture (`central/luz-noturna/fase-1/l005-ui*.log`); zona, lugar, sol, salvar e limpar `night.*`, ferramenta
  de fora e o fixture `nightLight` conferidos pelo IPC (sondagem.md, "O provedor"). `block-night.sh` escrito, ainda não rodado:
  depende dos nomes da fase 2 (ids das linhas, `night` no `settings dump`), listados no começo dele.

**Checkpoint**: sondagem registrada; contas e provedor prontos, sem mudar o shell.

---

## Phase 2: Integração (depois que a 018 entrar na `main`, um agente só)

- [x] L006 Juntar a `main` (já com a 018) na `019-luz-noturna`, e a `lab` da 018 já juntada na `lab-019-luz`. **Evidência:**
  `git log --merges`; o bloco `display` com Brightness, Night light (falso) e Arrange displays….
  **Feito (09.11, U62):** `main` 0f5cb05 juntada na `019-luz-noturna` sem conflito (bc68393; `plan.md` e `spec.md` da 019 por
  merge automático). `lab-018` bf5808c (já com a `lab-019-perfil`) juntada na `lab-019-luz` (baec3e7) com um conflito só, no
  `lab/README.md`: o item da luz noturna e a seção da aba DISPLAYS no mesmo ponto; ficaram os dois. O bloco `display` antes da
  L011: Brightness, Night light (toggle falso) e Arrange displays….
- [x] L007 [US8] O adaptador: capacidade `nightLight`, `nightLightSet`, `nightLightState`, `nightLightRefresh` em
  `Compositor.qml`, `HyprlandBackend.qml` (processo, ambiente vazio, PID, órfão, tentativas, `configreloaded` e
  `monitoradded`) e `NullBackend.qml`; o acréscimo em `../contracts/compositor-adapter.md` (FR-062 a FR-065). **Evidência:**
  `hyprctl` só em `shell/services/compositor/` (busca da US7.4); a L013.
  **Feito (09.11, U62):** como no plano, mais `nightLightCleanup()` na fachada e `ready` no estado (nada sobe, e o `SysNight` não
  procura ferramenta de fora, antes de o órfão sair). **Emenda (L013):** o Quickshell terminado não para os filhos, então o
  hyprsunset sobe com `setpriv --pdeathsig TERM` (o kernel o para quando o shell sai, até com `kill -9`); o arquivo de PID e a
  conferência do órfão ficam como rede. Um fixture que entra para o hyprsunset do produto.
- [x] L008 [US8] `SettingsModel.qml`: `needs` com `"<key>=<id>"`, a ordem provedor → `needs` nas linhas `sys.*`, e
  `settings.display.night` em `retired`; `settings.schema.json` e `problemOf` aceitam `key` em choice e o `needs` novo
  (FR-050, FR-053). **Evidência:** a `check-003` passa igual (showroom); a L012.
  **Feito (09.11, U62):** `needUnmet`/`choiceIdOf` no `SettingsModel`; `problemOf` recusa `key` fora de toggle/choice e `needs`
  fora de `<key>` ou `<key>=<id>`; o schema ganhou os dois padrões. `reasons` continua só com o que falta na máquina; o motivo do
  `needs` sai no `card.note`.
- [x] L009 [US8] `Strings.settings.sys`: os motivos da FR-060 e FR-061, os avisos dos Edge Cases, a falha da FR-064, as etiquetas
  do card (`STATE`, `SUNSET`, `SUNRISE`, `PLACE`, `KELVIN`) e os textos do estado (`Warm until %1`, `Neutral until %1`).
  **Evidência:** `qs` sobe sem erro de QML.
  **Feito (09.11, U62):** os 23 textos num bloco no fim de `SysStrings`; o mapa de reserva saiu do `SysNight`.
- [x] L010 [US8] Registrar `SysNight` no `qmldir` e em `SysProviders` (`case "night"`); ligar ao `Compositor`; o `night` do
  `settings dump` e o acréscimo em `../contracts/ipc.md` e `../contracts/system-provider.md` (a chave `sys.night.*`, que fala com
  `SettingsState`) (FR-051, FR-066). **Evidência:** `settings dump` com `night`.
  **Feito (09.11, U62):** e `shell.qml` cita `SysNight` na subida (a luz volta sem abrir o menu).
- [x] L011 [US8] `shell/fixtures/settings-default.json`: a linha `night` vira as 4 do `plan.md` (item 4), com `requires`, `key`,
  `needs` e a entrada no mapa `needs`; o domínio `nightLight` no schema de fixtures; os 5 fixtures `sys-night-*.json`; e a linha
  do hyprsunset em `system/deps` (FR-047, FR-048, FR-049, FR-059). **Evidência:** os JSON validados contra os schemas num
  container; `settings dump` lista as 4 em `live`.
  **Feito (09.11, U62):** `lab/018/valida-fixtures`: 50 JSON, 0 erro, 3 controles recusados (`central/sistema-real-019/
  luz-noturna/l011/`).

### Testes

- [x] L012 [P] [US8] `block-night.sh`, parte com fixture, na lista da `check-019`, em `t-luz-2`: US8.1, US8.4 a US8.6, US8.8 a
  US8.11, os Edge Cases com fixture, a tabela do `sol-ref` (SC-012), FR-050, FR-052, FR-053. **Evidência:** `results.txt`
  (SC-011), screenshots de Display com as linhas apagadas e com o card de Sunset to sunrise, nas duas telas.
  **Feito (09.11, U62):** `night_go` reabre o menu sem `settings reset`; US8.1 lê o motivo no `card.note`; o laço do SC-012 lê a
  tabela pelo fd 3 (o `ssh` comia o resto) e o aviso de início = fim vale também em Starts at e Ends at.
- [x] L013 [P] [US8] `block-night.sh`, parte sem fixture, numa camada com o hyprsunset (`t-luz-1`): US8.2, US8.3, US8.7, US8.12,
  FR-055 (`date -s`), FR-061 (o `wlsunset` falso), o órfão da FR-062, FR-063, SC-013 e SC-014; e US8.8 de verdade na camada
  limpa. **Evidência:** `results.txt` com os tempos, `pgrep`, `hyprctl hyprsunset temperature`, `sha256sum`.
  **Feito (09.11, U62):** `lab/019/block-night-real.sh`, chamado pelo `block-night.sh` (`NIGHT_ONLY=fixture|real`); numa camada
  sem hyprsunset, a US8.8 de verdade. O órfão é feito à mão (um hyprsunset com o PID no arquivo), porque com o `pdeathsig` o
  `kill -9` no `qs` já não deixa órfão.
- [x] L014 Ajustar `block-catalog.sh` (FR-038 com o hyprsunset, as 4 linhas), `block-reads.sh` (sai o `night:"OFF"`) e
  `block-adapter.sh` (US8.11). **Evidência:** `check-019 --only reads,catalog,adapter` passa.
  **Feito (09.11, U62):** `block-catalog.sh` (hyprsunset em `CAT_WAVE3_DEPS`, as 4 linhas com o valor de fábrica ou o motivo,
  e fora da conta do SC-002 de "valor não lido"); `block-adapter.sh` (as 10 linhas em `hidden`); `block-reads.sh` não mudou: o
  `night:"OFF"` já tinha saído com a 018.
- [x] L015 Rodada: `check-019` inteira, `check-003` e `check-008`, em 1080 e 1,25, cada uma medida; e o caminho real de novo na
  0.57 (`t-luz-57`, só a parte sem fixture). **Evidência:** `results.txt`, `ui.log` sem WARN nem ERROR fora dos marcados, resumo
  do `lab/perf`.
  **Feito (09 e 10.11, U62; evidência em `central/sistema-real-019/luz-noturna/l015-*`):** `check-019` inteira, 1080 e hidpi,
  na `t-luz-2`: **PASS 512, FAIL 0** (o bloco `night` incluído, SC-012 com as 49 linhas, diferença máxima 0 min). `check-003`:
  25/0 em 1080 e 25/0 em hidpi. `check-008`: a versão desta branch deu 1 FAIL em hidpi ("a nova no topo" espera duas na Top band,
  e a `main` mostra uma por vez desde 3b29654) e, em 1080, o guarda do log matou o `qs` no laço `QSocketNotifier` do Qt
  Multimedia (conhecido); com a versão da `lab-fix-transmissoes` (d374438/bd68c18, que ainda não entrou na `lab-018`): 1080 122/0;
  hidpi 120/2 (um `WARN: same value specified twice in Variants` das transmissões) e, de novo, 122/0. O caminho real na 0.57
  (`t-luz-57`, hyprsunset 0.4.0): 18/0. Na 0.56 (`t-luz-1`, L013): 36/0 nos dois perfis.
- [x] L016 Antes (a `main` da L006) e depois de SYSTEM › Display, nas duas telas, em `central/sistema-real-019/luz-noturna/`, e o
  `TESTES-DO-DONO.md` com a lista do `plan.md`, marcada como dele e não feita (SC-006, SC-015). Quem abre no Chrome do dono é quem
  coordena. **Evidência:** a pasta e a lista, citadas no relatório.
  **Feito (09.11, U62):** `central/sistema-real-019/luz-noturna/l016/` (antes, depois, Scheduled e Sunset to sunrise, nas duas
  telas, e `notas.txt`) e `TESTES-DO-DONO.md`. Com fixture, "Sunset to sunrise" na linha e o PLACE do card saem cortados com "…"
  (o letreiro fica parado sob fixture); anotado pro dono.
- [x] L017 Marcar a linha Display › Night light como real na tabela das 31 opções de `../spec.md`, e escrever aqui os ids dos
  commits. **Evidência:** `git diff`.
  **Feito (10.11, U62):** a linha marcada em `../spec.md` (tabela das 31 e a de riscos). Commits: `019-luz-noturna` bc68393
  (L006), 7f8b75a (L007 a L011), 8bbe0cd (pdeathsig e o aviso de início = fim) e o desta tarefa; `lab-019-luz` baec3e7 (L006),
  1910c5a e b6e3773 (L012 a L015).

**Checkpoint**: luz noturna pronta na VM. As cores nas duas telas da NVIDIA ficam no teste do dono.

---

## Dependencies

```text
spec + plano aprovados → L001 → L002 (PORTÃO) ┐
                         L003 ─┐              │
                         L004 ─┼─ L005 ───────┼─→ [018 na main] → L006 → L007 … L011 → L012 ┐
                                              │                                        L013 ├→ L014 → L015 → L016 → L017
```

- L002, L003 e L004 são independentes; L005 usa a L004.
- A fase 2 inteira espera a 018 na `main` (plano, item 4). L012 e L013 podem rodar em VMs separadas.
- 17 tarefas: 5 na fase 1, 12 na fase 2.
