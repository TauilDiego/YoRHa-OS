# Sondagens: o que o plano precisou provar antes (S0 a S12)

Rodadas em 06 e 07.11, sem o shell, nas duas versões, com `lab/018/sondagens` (um `hyprland.lua` de teste que carrega o
protótipo `lab/018/spike/yorha-displays.lua`, `socat` no socket2, um amostrador do estado das telas). Um `.md` por
sondagem, com os dados crus, em `YoRHa-OS-private/central/displays-018/sondagens/`.

| Versão | Camada | Hyprland |
|---|---|---|
| 0.56.2 | `t-displays-56`, de `hypr-iso` | `hyprland 0.56.2-4`, commit `efb5099` |
| 0.57.0 | `t-displays-57`, de `hypr-057` | `hyprland 0.57.0-3`, commit `0aa6745` |

Toda sondagem tem um controle negativo (sem o include, sem reload, prefixo errado, e assim por diante). Nenhuma devolveu
um requisito pro dono: FR-033, FR-036, FR-038, FR-039 e FR-046 se provam como escritos.

## Resultado

| # | Pergunta da spec | 0.56.2 | 0.57.0 | Veredito |
|---|---|---|---|---|
| S0 | (a API `hl`) | — | — | Igual nas duas; a 0.57 soma `hl.get_devices` e `hardwareDetails`. `io`, `os`, `load` existem. Sem função de erros de config |
| S1 | Embrulhar `hl.monitor` e `hl.workspace_rule` durante a leitura, só pra anotar; separar a leitura dos eventos | PASS | PASS | **Dá.** A base é a lista das chamadas da leitura, por seletor; as de `hl.on` ficam fora. Semântica do Hyprland com Lua: **a última regra que casa vale**, o mesmo seletor **funde**, a reserva `""` não passa por cima de regra específica. `rule_for` carrega `vrr`/`bitdepth` (hardware na lista do dono) |
| S2 | `monitors -j` depois do reload é o do arquivo? | PASS | PASS | Sim, já no instante do evento (8 de 8). Reserva, não usada |
| S3 | Reaplicar no `config.reloaded` custa uma troca a mais? Dá pra evitar? | PASS | PASS | **Custa** (0.56.2: `1.25 > 1 > 1.25`; 0.57: duas aplicações, coalescidas). **Evita-se fundindo** o salvo na regra da pessoa enquanto ela é encaminhada: 0 transições nas duas versões (E, F, G) |
| S4 | O `hl.timer` sobrevive a quê; os 250 ms do `eval` deixam 3 telas | PASS | PASS | Volta sozinho em 3,0 s num prazo de 3 s; Keep cancela e grava (0,3 ms); reload **zera** tudo (fim da tentativa, FR-024); tela saindo encerra; 3 telas em 7 ms (0,07 ms no Lua); callbacks de 0,05 ms contra 50 ms. Restaurar não grava nada |
| S5 | `desc:` por prefixo; o que a `headless` informa; duas iguais | PASS | PASS | `desc:` casa por prefixo (na `Virtual-1`). Headless: **sem descrição, make, model, serial**; 1 modo listado, aceita qualquer; espelha; dispara os eventos. Duas são iguais (vazias): "telas iguais" por porta. `mirrorOf` é **id**. Tela apagada e espelho **somem de `hl.get_monitors`**; uma apagada ignora `output remove` (fantasma até religar) |
| S6 | O Lua lê e grava (`io`, `os.rename`)? Lê erros de config sem o shell? | PASS | PASS | Lê e grava no `eval`, no timer e na leitura; caixa `load(…, "t", {})` segura; ilegível não derruba. **Erros de config: não** (sem função; `props_refreshed` dá `true` com erro) → ajudante (S12). `repl`/`eval` zeram o `configerrors` |
| S7 | O menu sobrevive a mudar a escala, girar e apagar a tela em que está | PASS | PASS | Com o shell da branch: continua aberto e aceita Tab depois de escala 1,25 e de girar 90°; com o menu numa headless removida, o `qs` continua e o menu passa pra tela que sobrou; `ui.log` limpo. **A FR-020 fica como está** |
| S8 | `hl.workspace_rule` em tempo de execução, mover o workspace 1, `cursor.default_monitor`, as bases | PASS | PASS | A regra sozinha não move; **`hl.dsp.workspace.move({ workspace = 1, monitor = "<nome>" })` move**; `cursor.default_monitor` por `hl.config`, base por `getoption`; `workspacerules -j` lista as regras |
| S9 | Os campos de `monitors all -j`; o lado do 90° | PASS | PASS | `disabled`, `mirrorOf`, `description`, `availableModes`, `transform`, `serial`, `make`, `model`, `dpmsStatus`, `vrr`, `currentFormat` nas duas. **O lado do 90° não se vê na VM** (o `grim` dá a imagem lógica; sem painel): só nomes, direção na lista do dono |
| S10 | Como Forget volta ao arquivo | PASS | PASS | CLI: renomear o estado + reload/login. Aba: reemitir a regra anotada da pessoa, sem reload |
| S11 | (login e conjuntos sem shell) | PASS | PASS | Login: 66 / 5 ms depois do socket; a primeira leitura vê **0 telas** → restauração no `hyprland.start`. Conjuntos: 1,0 a 1,1 s por troca (limite 3 s) |
| S12 | (o ajudante) | PASS | PASS | `hl.exec_cmd` → `monitors all -j` → de volta ao Lua em 64 a 75 ms, com a tela apagada |

## O que isso muda no desenho

- O lado de lá **funde**, não reemite (S3), e a ordem das regras importa (S1c): nada de "emitir no topo".
- O lado de lá **precisa de um ajudante** (`yorha displays sync`) pra ver tela apagada, espelho e erro de config (S5, S6, S12).
- O estado é lido e escrito **pelo Lua**, numa caixa (S6); o shell não lê o arquivo.
- A restauração do login acontece no `hyprland.start`, uma aplicação a mais (S11).
- `mirrorOf` vem como id (S5): o adaptador traduz.
- Hardware (lista do dono): o lado do 90°, `vrr`/`bitdepth` carregados, `desc:` com modelo e serial de verdade, telas iguais de verdade.

## Medição

| Sessão | `lab/perf` | Resultado |
|---|---|---|
| Rodada 1, 0.56.2 (instrumentos errados: `eval` sem valor, `repl` zerando `configerrors`) | `2026-11-06T234559-vm-t-displays-56-018-sondagens-s0-s11-e-s7-no-hyprland-0-` | n/a |
| Rodada 2, 0.56.2, S0 a S12 | `2026-11-07T001747-vm-t-displays-56-018-sondagens-s0-s12-e-s7-rodada-2-hyprl` | fail (2 FAIL de roteiro + S7 sem shell; o conteúdo passou) |
| 0.57.0, S0 a S12 | `2026-11-07T001759-vm-t-displays-57-018-sondagens-s0-s12-e-s7-hyprland-0-57-` | fail (os mesmos) |
| Extra 0.56.2 (S8x, S5x) | `2026-11-07T002659-vm-t-displays-56-018-sondagens-extra-s8x-s5x-s7-no-t-disp` | fail (só o S7, sem `provision-step sound`) |
| Extra 0.57.0 (S8x, S5x) | `2026-11-07T002923-vm-t-displays-57-018-sondagens-extra-s8x-s5x-s7-no-t-disp` | fail (idem) |
| S7, 0.56.2, com o shell (depois de `provision-step sound`) | `2026-11-07T003252-vm-t-displays-56-018-sondagem-s7-menu-sobrevive-a-tela-mu` | pass |
| S7, 0.57.0, com o shell | `2026-11-07T003408-vm-t-displays-57-018-sondagem-s7-menu-sobrevive-a-tela-mu` | pass |

### Rerodada com o produto na junção (T038, U53, 09.11)

`lab/018/sondagens <vm> --only guest --produto`, com a `018-monitores` depois do merge das frentes A, B e C, numa VM
ligada em 1080: **43 PASS 0 FAIL no 0.56.2 e no 0.57.0** (`t-juncao-18-1`, `t-juncao-18-57`; evidência em
`central/displays-018/juncao/sondagens-produto-056` e `-057`). A primeira rodada deu 42/1 nas duas: o **S3 G** terminava em
1 e não em 1,25. Era o roteiro: o S3 passava do arquivo do E (regra por porta) pro do G (uma regra `desc:` nova) sobre o
mesmo estado, e a comparação da frente A (FR-033, FR-034) conta isso como edição, então o arquivo vence, como deve. No
modo `--produto`, E, F e G agora começam cada um do valor salvo, sem base, e o S3 mede o que diz medir: um reload **sem**
edição. Zero transições de estado em E, F e G nas duas versões (FR-039). S11: o login restaura em 122 a 195 ms depois do socket; troca de
conjunto com o shell parado em 1,12 a 1,21 s (limite 3 s).

Lições de roteiro: `hyprctl eval` imprime só `ok` (valores por `repl`); `repl`, `eval` e `dispatch` zeram o
`configerrors`; `grep --line-buffered` no `socat`; uma camada nova precisa de `lab/provision-step sound` pro shell subir.

### Emenda de 15.11: as regras da pessoa em tempo de execução (fix-monitores-prevalece, U78)

Pergunta: dá pra o arranjo mantido prevalecer sobre um `hl.on` da pessoa que chama `hl.monitor` em evento (a auto-colagem do
`monitors.lua` do dono), sem laço e sem piscar? Medido com a cópia exata do arquivo do dono (adaptada à VM: `Virtual-1` no
lugar da `eDP-1`, uma `headless` `DELL` no lugar do Dell, por porta) e o estado salvo dele (`lab/018/prevalece`,
`lab/018/prevalece-prova`; evidência no lab privado, `central/monitores-prevalece/`).

- **Uma regra que deixa a tela como está não gera `monitor.layout_changed`** (0.57.0: três regras iguais ao estado por
  `hyprctl eval`, o contador do lab parado em 4; 0.56.2: o bloco `colagem` da `check-018`, 30 s sem evento). Por isso a
  chamada da pessoa, completada com os campos do arranjo, converge: o handler roda, a tela já está no lugar, nada mais acontece.
- **Antes (base 2290a77):** login e reload terminam com o notebook à esquerda, como no host do dono; a restauração emite 2
  regras e a colagem desfaz no ciclo seguinte (rápido demais pra um `hyprctl monitors` a cada ~15 ms ver o estado
  intermediário). O `ui.log` não diz nada.
- **Depois:** login, reload (1 estado das telas em 7 s: sem piscar), Dell fora e de volta, 30 s sem laço (`layout_changed` e
  `emitted` parados) e um novo arranjo pela aba, nas duas versões.
- **Mudança de fora** (`hyprctl eval hl.monitor`, sem handler da pessoa) não passa pelo produto: com a colagem presente, a
  colagem roda no `layout_changed` e, completada, devolve o arranjo mantido; sem ela, a mudança fica, e o shell avisa (log e
  placa).
