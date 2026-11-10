# Sondagem: hyprsunset na VM e as contas do sol (fase 1, 09.11)

Tarefas L001 a L005 de [tasks.md](tasks.md); perguntas S1 a S4 do [plan.md](plan.md), item 6. Feita pelo agente U49, sem o
shell, pelo `lab/019/sonda-luz` (repositório privado, branch `lab-019-luz`). Evidência em
`YoRHa-OS-private/central/luz-noturna/fase-1/` (`sonda-056/`, `sonda-057/`, `sol-check.txt`, `l005-*.log`).

## As camadas (L001)

| VM | Base | Hyprland | hyprsunset | Banco do pacman | O que entrou |
|---|---|---|---|---|---|
| `t-luz-1` | `hypr-iso` | 0.56.2-4 | 0.4.0-3 | 28.10 | só o `hyprsunset` (`lab/provision-step night`, sem `-y`, com o Archive do dia) |
| `t-luz-57` | `hypr-057` | 0.57.0-3 | 0.4.0-3 | 02.11 | o mesmo |

As duas são descartáveis e foram removidas no fim; o passo `night` refaz a camada em 1 minuto.

## S1 a S4 (L002)

Tudo lido pelo IPC do hyprsunset (`hyprctl hyprsunset …`), pela saída dele e pelo log do Hyprland. O screenshot não mostra a
matriz de cor (CTM), então a cor não é olhada.

| | 0.56.2 | 0.57.0 | O que muda no plano |
|---|---|---|---|
| **S1** sobe, o IPC responde e muda, sai limpo | Sim. `temperature` diz 4000 em 115 ms (5 ms na 0.57); `temperature 3400` responde `ok` e muda sem reiniciar (PID igual). SIGTERM: sai com 0 e deixa o arquivo do socket (morto: o próximo `hyprctl hyprsunset` diz `Couldn't connect`). | Igual | Nada. **Cuidado:** `hyprctl hyprsunset identity` sem argumento **liga** a matriz identidade (a tela volta ao normal com o hyprsunset no ar); `identity get` lê. O backend não usa `identity`. |
| **S2** `HOME` e `XDG_CONFIG_HOME` vazios deixam de fora o `hyprsunset.conf` da pessoa | Sim: com um conf de `profile { time = 00:00 temperature = 2000 }`, o controle com o `HOME` da pessoa e sem `-t` aplica 2000; isolado com `-t 4000`, fica 4000, e 4000 de novo 61 s depois. Com o `HOME` da pessoa e `-t 4000`, sobe em 4000, mas carrega o profile ("Loaded 1 profiles"), que vale na hora dele. | Igual | O isolamento fica (é ele que segura o profile da pessoa). **O `-c` não existe na 0.4.0** (`Argument not recognized`, sai com 1): não é só "quebrado". O "`-c` a partir da 0.4.1" dos Riscos fica como possibilidade, não como plano. |
| **S3** um segundo hyprsunset com o primeiro no ar | O segundo sai com 1: `A CTM manager is already running on the current compositor.` (o "blocked" do plano é este texto). **Antes de sair, ele cria o socket dele por cima do primeiro:** o primeiro continua vivo e com a cor, mas fica sem IPC. | Na rodada da sonda o primeiro ficou com o IPC; repetido 12 vezes (`lab/019/sonda-luz-s3rep.guest`), ficou sem IPC em 9. É uma corrida: o socket some ou troca na maioria das vezes | **Muda o backend (portão):** ver abaixo. |
| **S4** `hyprctl reload` e tela nova | Depois do `reload`, o hyprsunset continua no ar e diz 4000. Numa tela `headless` nova, ele mesmo acha a saída e aplica ("Found new output…, already initialized, applying CTM instantly"). Mandar de novo responde `ok`. | Igual | O "mandar de novo" da FR-063 continua no `configreloaded` (barato, e a VM não mostra se o Hyprland mantém a matriz depois do reload). No `monitoradded` é redundante, mas inofensivo. |

**A VM não tem CTM:** o virtio diz `crtc doesn't support CTM` no boot, e o Hyprland escreve
`ERR from aquamarine ]: atomic drm: failed to commit ctm: no ctm prop support` a cada quadro com o hyprsunset no ar (98 linhas em
poucos segundos). É o log do Hyprland, não o `ui.log`. Na máquina do dono o log já diz `crtc supports CTM` nas duas telas. A cor de
verdade fica no teste do dono.

### A correção do portão (S3)

1. **Nunca subir um segundo** (FR-061): confirmado. O segundo não só falha: ele tira o IPC do primeiro.
2. **Falha do IPC = socket perdido:** quando `hyprctl hyprsunset temperature <K>` não responde `ok` (ex.: `Couldn't connect`) com o
   hyprsunset do produto vivo, o backend para o dele e sobe de novo com `-t <K>`, em vez de insistir no IPC. Conta como uma das 3
   tentativas da FR-064. Isso cobre também a pessoa que roda `hyprsunset` na mão com a luz do produto acesa: o dela sai em menos de
   1 s (nem a conferência de cada minuto vê), mas o do produto fica sem IPC.
3. A leitura da temperatura (`hyprctl hyprsunset temperature`) também serve de conferência: se não responde, mesmo caminho.

## As contas do sol (L003, L004)

- **Referência** (`lab/019/sol-ref`, `sol-ref.tsv`): num container, a hora em que a altura do Sol cruza −0,833°, achada por
  bisseção, com o Sol das fórmulas de baixa precisão do Astronomical Almanac (ascensão reta, declinação, tempo sideral). É outro
  método, não as equações do shell. Fuso pelo `zoneinfo` do Python, no instante do evento. 12 fusos × 4 datas + Berlin em 29.03
  (troca de horário): 49 linhas. Fortaleza, 09.11: **nascer 05:10, pôr 17:26** (o valor de controle).
- **O shell** (`shell/services/nightsun.js`, rodado num container `node` pelo `lab/019/sol-check`, com o `TZ` de cada fuso): as
  49 linhas dentro de 1 minuto, **erro máximo 0,07 min**; os 3 dias polares de Longyearbyen certos. Mais 23 casos do `stateAt`
  (modos, meia-noite, mesmo dia, início = fim, sem lugar, polar, o próximo nascer depois do pôr) e do `zoneName`: todos PASS.
- **Mudança 1: as equações.** A série de Fourier do `solareqns.PDF` (a do plano) errou até 2 a 4 min nas latitudes médias perto
  dos equinócios e 8,6 min em Longyearbyen em 21.03: em 2026 a declinação dela está cerca de um dia atrasada (0,4° em 21.03). O
  shell usa as equações da planilha da NOAA (NOAA Solar Calculator, de Meeus), calculadas de novo no instante de cada evento. Fica
  "pelas equações da NOAA", com outra fonte da NOAA.
- **Mudança 2: o arquivo dos lugares.** O `zone1970.tab` junta zonas de países diferentes: não tem `Europe/Oslo`,
  `Europe/Stockholm` nem `Arctic/Longyearbyen` (são apelidos de `Europe/Berlin` lá). Quem mora na Noruega ou na Suécia ficaria
  "sem lugar". O shell lê o `zone.tab` primeiro (uma linha por zona de cada país, também no `tzdata` do Arch) e depois o
  `zone1970.tab`. Os dois estão na VM (`tzdata 2026e-1`).

## O provedor (L005)

`shell/services/SysNight.qml` carregou numa cópia de teste do shell na `t-luz-1` (a linha no `qmldir` e um `IpcHandler night` só
na cópia; o shell do produto não muda). `ui.log` sem WARN nem ERROR, com e sem fixture. Visto pelo IPC da cópia:

- zona `America/Fortaleza` pelo `timedatectl`, lugar Fortaleza; em Sunset to sunrise, pôr 17:26 e nascer 05:10 e `Warm until 05:10`;
- On pede 4000, High pede 3400, `25:00` em Starts at é ignorado, `resetSaved` tira as chaves `night.*` do `settings.json`;
- um `wlsunset` falso e um `hyprsunset` da pessoa apagam as linhas com o motivo; o falso parado, as linhas voltam em menos de
  1 minuto (18 s, na virada do minuto). Por isso a conferência de fora roda a cada minuto também enquanto há uma ferramenta de
  fora, e não só com a luz acesa;
- com o fixture `nightLight` e o `clock`: 17:25 normal, 17:26 quente (pedido 4000, `running`); `failStart` dá
  `Night light could not start: blocked.`; nenhum hyprsunset sobe.

## Medição (`lab/perf`, relatórios em `YoRHa-OS-relatorios`)

| Sessão | Duração | CPU do host (média / p95 / pico) | Comandos |
|---|---|---|---|
| L003 sol-ref, container | 163 s | 7,5 / 12,0 / 15,2 % (+1,4 pp) | — |
| L001+L002 `t-luz-1` (0.56) | 145 s | 10,2 / 14,3 / 17,8 % | 7, 0 com erro |
| L005 `t-luz-1` | 186 s | 10,7 / 16,0 / 22,3 % (+2,9 pp) | 92, 7 com erro (laços de espera e `pkill` sem alvo) |
| L001+L002 `t-luz-57` (0.57) | 143 s | 9,9 / 13,8 / 24,0 % (+0,5 pp) | 10, 0 com erro |

## O que a VM não prova

- A cor nas telas (CTM): a VM não tem; o screenshot nunca mostra. Teste do dono, nas duas telas da NVIDIA.
- Se o Hyprland mantém a matriz depois de um `reload` (S4 só vê que o hyprsunset continua dizendo 4000).
- O esmaecimento do `render:ctm_animation` (valor 2, auto, nas duas versões).
