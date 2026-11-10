# Plano: Display › Night light (acréscimo à 019)

**Branch**: `019-luz-noturna` | **Data**: 2026-11-09 | **Spec**: [spec.md](spec.md) | **Plano mãe**: [../plan.md](../plan.md)

**Status**: rascunho, esperando o dono junto com a spec (princípio V).

## Resumo

As quatro linhas viram um provedor novo, `SysNight` (`sys.night.*`), que guarda o que a pessoa escolhe e decide, a cada minuto,
se a tela deve estar quente e com quantos kelvins. Quem faz a cor é o hyprsunset, subido e parado pelo adaptador do compositor
(capacidade `nightLight`), porque ele fala o protocolo de cor do Hyprland e o IPC dele passa pelo `hyprctl`. O lugar do sol vem
do fuso, sem rede. Nada é escrito nos arquivos da pessoa.

## Technical Context

**Language/Version**: QML / JS (Qt 6.12), Quickshell 0.3.2, Bash (lab)

**Primary Dependencies**: `hyprsunset` 0.4.0 (extra, opcional, novo em `system/deps`); `hyprctl hyprsunset`; `pgrep`;
`timedatectl`; `/usr/share/zoneinfo/zone.tab` e `zone1970.tab` (tzdata)

**Storage**: `settings.json` do estado, chaves `night.*`; arquivo de PID em `$XDG_RUNTIME_DIR/yorha-shell/hyprsunset.pid`

**Testing**: bloco novo `night` na `lab/check-019`, com fixtures; e o caminho real numa VM com o hyprsunset instalado

**Target Platform**: Hyprland 0.56 e 0.57; NVIDIA e as duas telas do dono só no teste dele

**Constraints**: nenhum arquivo da pessoa escrito; com fixture nada roda; log sem WARN/ERROR; nada roda na máquina do dono

## Constitution Check

| Princípio | Como o plano cumpre |
|---|---|
| I. Sistema do dono | Tudo em VM. A leitura do host foi só `timedatectl`, `pacman -Q`, `pgrep` e o log do Hyprland (pesquisa de 09.11) |
| II. Sistema visual | Nenhum `hyprsunset.conf`, nenhum unit do systemd ligado, nenhuma edição de config. O hyprsunset é um processo filho do shell, como o `brightnessctl` |
| III. Padrões e usuário | De fábrica Off: nada roda nem é instalado sem a pessoa escolher. A ferramenta da pessoa vence (FR-061) |
| IV. Evidência | Cada tarefa de teste nomeia a dela, dentro de `lab/perf` |
| V. Spec antes de código | Spec e plano esperam o dono |
| VI. Paralelo com contrato antes | A fase 1 é pura (conta do sol, sondagens) e pode rodar já; a integração espera a 018 e é um agente só |
| VII. Simplicidade | Um provedor, uma capacidade, nenhum agendador: o estado é uma conta do relógio a cada minuto |
| Marcas | Nenhum asset; os textos são nossos |

Sem violações.

## Desenho

### 1. Onde mora: provedor `night` + capacidade `nightLight` no adaptador

| Parte | Onde | Por quê |
|---|---|---|
| O que a pessoa escolhe, o horário, o sol, o estado de agora | `shell/services/SysNight.qml` (provedor `night`) e `shell/services/nightsun.js` (contas puras) | Igual pra todo compositor. Um provedor novo, e não o `SysDisplay`: o contrato diz que `display` não fala com `SettingsState` (FR-017), e a 018 (frente C) mexe no `SysDisplay` |
| Subir, falar e parar o hyprsunset; mandar de novo depois de reload e de tela nova | `HyprlandBackend.qml`, pela fachada `Compositor.qml` | O hyprsunset usa o `hyprland-ctm-control-v1`, que só o Hyprland tem, e o IPC dele é o `hyprctl hyprsunset`; a FR-044 proíbe `hyprctl` fora do adaptador. Em Niri, um backend futuro usaria outra ferramenta (wlsunset, pelo `wlr-gamma-control`), e o provedor não muda |
| Ver se a pessoa tem a própria ferramenta de cor rodando | `SysNight` (`pgrep`) | É igual em todo compositor; o backend só diz o PID do hyprsunset dele, pra não se confundir com o da pessoa |

**Fachada nova (`contracts/compositor-adapter.md`, acréscimo):**

| Membro | Regra |
|---|---|
| capacidade `nightLight` | Hyprland: sim. `none`: não (as linhas somem, FR-045) |
| `nightLightSet(kelvin: int): void` | `0` = normal: para o hyprsunset do produto. `>0`: sobe com `-t <K>` se não está no ar, ou manda `hyprctl hyprsunset temperature <K>` se está. Vale o último pedido |
| `nightLightState` | `{ running, pid, kelvin, error, tries }`; `error` é `""` ou o que o hyprsunset disse ao sair |
| `nightLightRefresh(): void` | Manda a temperatura de novo, se no ar (FR-056) |

**No `HyprlandBackend`:**
- Um `Process` só, com `running` ligado ao pedido. Comando: `hyprsunset -t <K>`. O ambiente do filho tem `XDG_CONFIG_HOME` e
  `HOME` apontando pra uma pasta vazia em `$XDG_RUNTIME_DIR/yorha-shell/hyprsunset-home`, pra ele não ler o
  `~/.config/hypr/hyprsunset.conf` da pessoa (a 0.4.0 nem tem `-c`: `Argument not recognized`). **A sondagem S2 provou**, na 0.56 e
  na 0.57 ([sondagem.md](sondagem.md)).
- O PID vai pro `hyprsunset.pid` ao subir e sai ao parar. Na subida do shell, um hyprsunset com o PID do arquivo (e `comm`
  igual a `hyprsunset`) é um órfão do produto: `kill`, e o arquivo sai, antes de qualquer conferência da FR-061.
- Saída com código diferente de 0 (o hyprsunset diz `A CTM manager is already running on the current compositor.` quando já há
  um cliente de cor): até 3 tentativas, com 2 s, 5 s e 10 s; depois `error` fica até o próximo pedido diferente.
- **IPC sem resposta = socket perdido (S3, 09.11):** um segundo hyprsunset, antes de sair com o erro acima, troca o socket do
  primeiro na maioria das vezes (9 em 12 na 0.57), e o primeiro fica vivo e com a cor, mas sem IPC. Quando `temperature <K>` não
  responde `ok` com o do produto vivo, o backend para o dele e sobe de novo com `-t <K>`; conta como tentativa. Isso cobre a pessoa
  que roda `hyprsunset` na mão com a luz acesa (o dela sai em menos de 1 s, e nem a conferência de cada minuto vê).
- Nunca `hyprctl hyprsunset identity` sem argumento: isso **liga** a matriz identidade (S1).
- `configreloaded` e `monitoradded`, com a luz acesa: `temperature <K>` de novo (FR-063). Na tela nova o próprio hyprsunset já
  aplica (S4: "already initialized, applying CTM instantly"); o de novo é barato e fica.
- O hyprsunset sai quando o shell sai, e o Hyprland põe a matriz normal quando o cliente some: desligar é parar o
  processo. **Emenda da L013 (09.11):** o Quickshell terminado não para os filhos (na VM, o hyprsunset ficava vivo até o shell
  seguinte matá-lo como órfão), então o backend sobe com `setpriv --pdeathsig TERM` (util-linux): o kernel manda SIGTERM ao
  hyprsunset quando o shell sai, até com `kill -9`. Por isso a luz pisca no reinício do shell (Edge Case). Manter vivo entre shells pediria um processo solto,
  adoção e limpeza no `yorha stop` e no uninstall; fica de fora (princípio VII, pergunta 2 do dono).

**No `NullBackend`:** `nightLight: false`, `nightLightSet` não faz nada, `nightLightState` com `running: false`.

### 2. O provedor `SysNight`

| Chave | Tipo | `levelsOf` (ids) | `labelsOf` | Salvo em |
|---|---|---|---|---|
| `mode` | choice | `off`, `on`, `schedule`, `sun` | Off, On, Scheduled, Sunset to sunrise | `night.mode` |
| `start` | choice | `"00:00"` … `"23:30"` (48) | os mesmos | `night.start` |
| `end` | choice | os mesmos | os mesmos | `night.end` |
| `warmth` | choice | `low`, `medium`, `high`, `max` | Low, Medium, High, Max | `night.warmth` |

- `levelOf` lê o salvo, ou o de fábrica (FR-048). `setLevel` salva em `SettingsState` e chama `evaluate()` (no molde do
  `SysInput`: escrita otimista, nunca lança).
- `available(key)`: falso sem hyprsunset (`command -v`, na subida e ao abrir Display) ou com ferramenta de fora (FR-060,
  FR-061). `reason` com os textos de `Strings.settings.sys`.
- `metaOf("mode")`: `STATE` (`Warm until 06:00`, `Neutral until 20:00`, `Off`), e em `sun` também `SUNSET`, `SUNRISE`, `PLACE`.
  `metaOf("warmth")`: `KELVIN 4000 K`. `note("mode")`: a falha da FR-064, ou os avisos dos Edge Cases.
- `resetSaved()`: tira as quatro chaves e chama `evaluate()` (FR-052).
- `evaluate()`: roda a cada mudança de linha, num `Timer` de 30 s alinhado ao relógio, e quando `Clock.date` pula mais de
  90 s (FR-055, FR-056). Pede `Compositor.nightLightSet(kelvin ou 0)` só quando o pedido muda, e `nightLightRefresh()` no salto.
  Com fixture, só guarda `wanted` na memória (FR-066).
- Conferência de fora (FR-061): `pgrep -a -x 'hyprsunset|wlsunset|gammastep|wl-gammarelay-rs'`, ignorando o PID do backend.
  Roda na subida, ao abrir Display, antes de pedir uma temperatura com o hyprsunset parado, e a cada minuto com a luz acesa
  **ou com uma ferramenta de fora achada** (pra as linhas voltarem em até 1 minuto depois que ela sai; L005). Achou:
  `nightLightSet(0)` e as linhas apagadas. O padrão vai na linha de comando (`pgrep -a -f '^([^ ]*/)?(hyprsunset|…)( |$)'`): o
  nome do processo tem no máximo 15 letras, e `wl-gammarelay-rs` tem 16.
- Os textos da fase 1 estão num mapa de reserva dentro do `SysNight` (`nightNoTool`, `nightForeign`, …); a L009 os leva pro
  `Strings.settings.sys` com os mesmos nomes, e o mapa sai.

### 3. As contas (`nightsun.js`, sem QML, sem processo)

- `parseZoneTab(text, into) → { "<zona>": { lat, lon, city } }`: as linhas de `zone.tab` e depois de `zone1970.tab` (o primeiro
  que tem a zona vence; o `zone1970.tab` não tem `Europe/Oslo`, `Europe/Stockholm` nem `Arctic/Longyearbyen`; L003), coordenadas ISO 6709
  (`-0343-03830` = −3,717, −38,5; `±DDMM` ou `±DDMMSS`). A cidade é o fim do nome, com `_` virando espaço.
- `sunTimes(lat, lon, date) → { rise, set }` em minutos locais, ou `{ polar: "day" | "night" }`: NOAA, `eqtime` e declinação
  pelas equações da planilha da NOAA (Solar Calculator, de Meeus), primeiro ao meio-dia local e de novo no instante de cada evento,
  `ha = acos(cos 90,833° / (cos φ cos δ) − tan φ tan δ)`, `nascer/pôr UTC = meio-dia solar ∓ 4·ha`, com o meio-dia solar
  (`720 − 4·lon − eqtime`) no dia UTC mais perto do meio-dia local, e o fuso do dia pelo `Date` (horário de verão certo). `|c| > 1`:
  polar, pelo sinal (dia se o Sol não se põe). **A série de Fourier do `solareqns.PDF` saiu (L004):** em 2026 ela errava até 2 a
  4 min nas latitudes médias perto dos equinócios e 8,6 min em Longyearbyen.
- `stateAt(choice, place, now) → { warm, kelvin, next, why }`: os modos da FR-054, a passagem da meia-noite, início igual ao
  fim, a falta de lugar e o polar (FR-058). `next` é a hora da próxima troca, só pro card; nada é agendado nela.
- O fuso: `$TZ` se for um nome de zona, senão `timedatectl show -p Timezone --value`, num `Process` do `SysNight`; o
  `zone.tab` e o `zone1970.tab` por dois `FileView` (FR-057). Sem `timedatectl` ou sem tzdata: sem lugar, o Edge Case.

**Referência das contas:** `lab/019/sol-ref` gera a tabela em Python, num container, por outro método (a altura do Sol pelas
fórmulas do Astronomical Almanac, o cruzamento de −0,833° achado por bisseção), com a coluna das equações do shell ao lado: 12 fusos
(`America/Fortaleza`, `America/Sao_Paulo`, `Europe/Berlin`, `Europe/Lisbon`, `America/New_York`, `Asia/Tokyo`,
`Australia/Sydney`, `Pacific/Auckland`, `America/Anchorage`, `Arctic/Longyearbyen`, `America/Punta_Arenas`, `Asia/Kolkata`)
× 4 datas (2026-03-21, 06-21, 11-09, 12-21), e Berlin em 2026-03-29. O bloco compara pelo `settings dump` com o fixture `clock`;
antes dele, o `lab/019/sol-check` roda o `nightsun.js` num container `node` contra a tabela (fase 1: 49 linhas, erro máximo
0,07 min). Valor de controle, calculado em 09.11: Fortaleza, 2026-11-09, nascer 05:10 e pôr 17:26 (a referência dá o mesmo).

**Precisão no fuso do dono:** em 09.11, o pôr do sol na cidade do fuso é 17:26; em São Luís, 17:48; em Teresina, 17:45; em
Natal, 17:15; em João Pessoa, 17:16. O erro vai de 0 a ~25 min dentro do fuso, e varia pouco no ano (o dia tem ~12 h).

### 4. O que muda no que é compartilhado

| Arquivo | Mudança | Quem mais mexe |
|---|---|---|
| `shell/services/SettingsModel.qml` | `needs` aceita `"<key>=<id>"`: apagada enquanto a linha com aquele `key` não está naquele id. Numa linha `sys.*`, o provedor indisponível vem antes, e depois o `needs`. `retired` ganha `settings.display.night` | 018 frente 0 (a ação `pause-tab`) |
| `specs/003-settings-popup/contracts/settings.schema.json` e `problemOf` | `key` também em choice; `needs` com `=` | — |
| `shell/fixtures/settings-default.json` | No bloco `display`, a linha `night` vira 4, com `requires: "nightLight"`, `key: "night"` na primeira e `needs: "night=schedule"` nas duas de horário; `needs` ganha `"night=schedule": "Choose Scheduled in Night light first."` | 018 frente 0 (o bloco `display` inteiro) |
| `shell/strings/Strings.qml` | `Strings.settings.sys`: os motivos, os avisos e as etiquetas do card | 018 frente 0 |
| `Compositor.qml`, `HyprlandBackend.qml`, `NullBackend.qml` | A capacidade e a fachada do item 1 | 018 frente 0 (`monitorSet`) |
| `shell/services/qmldir`, `SysProviders.qml` | `SysNight` e `case "night"` | 018 frente 0 (`Displays`) |
| `specs/001-yorha-base-hud/contracts/fixtures.schema.json` | Domínio `nightLight` | 018 frente 0 |
| `system/deps` | A linha do hyprsunset | ninguém |
| `lab/019/block-catalog.sh` | FR-038 aceita o hyprsunset; as linhas do catálogo | 018 frente C (as 3 linhas que saem) |
| `lab/019/block-reads.sh` | O `night:"OFF"` da comparação do Display sai | 018 frente C (o mesmo `jq`) |
| `lab/019/block-adapter.sh` | `display.night*` em `hidden` com `none` | 018 frente C (`display.arrange`) |

**Coordenação com a 018:** a frente 0 dela está mexendo agora em quase todos esses arquivos, e a frente C, nos mesmos blocos
da `check-019`. Por isso:
1. **Já (fase 1):** só arquivos novos, que ninguém toca: `nightsun.js`, `SysNight.qml` (fora do `qmldir` e do catálogo, então o
   shell não muda), `lab/019/sol-ref`, `lab/019/block-night.sh` (fora da lista do `check-019`), e as sondagens S1 a S4 numa VM.
2. **Depois que a 018 entrar na `main`** (fase 2): a `019-luz-noturna` junta a `main`, e um agente só faz a integração. Assim a
   luz noturna se encaixa no bloco `display` já com Arrange displays…, e os blocos da `check-019` já sem as 3 linhas.
3. Se o dono quiser a luz antes da 018, o caminho menor é o mesmo da fase 2 sobre a `main` de hoje, e a 018 junta depois; os
   conflitos ficam nos 8 arquivos da tabela. Não recomendado.

### 5. Fixture `nightLight`

```json
{ "tool": true, "foreign": "", "zone": "America/Fortaleza", "failStart": false }
```

`tool: false` = sem hyprsunset; `foreign: "wlsunset"` = ferramenta da pessoa; `zone: "UTC"` = sem lugar; `failStart: true` = o
backend responde erro. Com o fixture, `Compositor.nightLightSet` não roda nada: guarda o pedido em `nightLightState`. O relógio
vem do fixture `clock` (já existe); `fixtures load` troca a hora no meio do teste. Fixtures novos: `sys-night.json`,
`sys-night-no-tool.json`, `sys-night-foreign.json`, `sys-night-utc.json`, `sys-night-polar.json`.

`settings dump` ganha (`contracts/ipc.md`, acréscimo):

```json
"night": { "mode": "schedule", "kelvin": 4000, "warm": true, "next": "06:00", "sunrise": "05:10", "sunset": "17:26",
           "place": "Fortaleza", "foreign": "", "running": true, "error": "" }
```

### 6. Sondagens antes do código (fase 1, VM `t-luz-1`, Hyprland 0.56.2, e `t-luz-57`, 0.57)

| | Pergunta | Como | Se falhar |
|---|---|---|---|
| S1 | O hyprsunset sobe na VM, o `hyprctl hyprsunset temperature` responde e muda, e a matriz volta ao normal quando ele sai? | `pacman -S hyprsunset`, `hyprsunset -t 4000 &`, `hyprctl hyprsunset temperature`, `kill`, log do Hyprland | Sem CTM no virtio, o IPC deve responder mesmo assim; se nem sobe, o caminho real vira teste do dono e a VM fica com um hyprsunset de mentira (o molde do `brightnessctl` falso da 1B) |
| S2 | Com `HOME` e `XDG_CONFIG_HOME` vazios, ele ignora um `hyprsunset.conf` com `profile` e não aplica 6000 K sozinho? | Um conf com `profile { time = 00:00 temperature = 2000 }`, subir com `-t 4000`, ler a temperatura | Escrever um conf vazio na pasta do produto e passar `-c` só quando o hyprsunset for ≥ 0.4.1 |
| S3 | O segundo hyprsunset sai com `blocked` e apaga o socket do primeiro? | Dois em seguida; `hyprctl hyprsunset temperature` depois | Confirma a FR-061 (nunca subir o segundo). Se o primeiro ficar sem socket, o backend para e sobe de novo em vez de mandar pelo IPC |
| S4 | Depois de `hyprctl reload` e de uma tela `headless` nova, a temperatura continua? | `hyprctl reload`, `hyprctl output create headless`, ler a temperatura | Confirma que o mandar de novo da FR-063 basta |

Resultado em [sondagem.md](sondagem.md) (09.11, nas duas versões). **Portão:** S1 não mudou nada; **S3 mudou** o backend (o IPC
sem resposta vira parar e subir de novo, item 1), já corrigido acima. S2 e S4 confirmaram o desenho.

### 7. Testes

**`lab/019/block-night.sh`** (entra na lista da `check-019` na fase 2):
- Com fixture: US8.1, US8.4 a US8.6, US8.8 a US8.11, cada Edge Case com fixture (meia-noite, mesmo dia, início igual ao fim, UTC,
  polar no dia e na noite, horário de verão em `Europe/Berlin` em 2026-03-29), a tabela do `sol-ref` (SC-012), FR-050
  (`dimmed` e o motivo, ← → e Enter sem efeito), FR-053 (`settings.display.night` no arquivo, duas subidas), FR-052.
- Sem fixture, com o hyprsunset na camada da VM: US8.2, US8.3, US8.7 (PID igual), US8.12 e FR-055 (`timedatectl set-ntp false`
  e `date -s`), FR-061 (um `wlsunset` falso, um script com esse nome que dorme), FR-062 (órfão: `kill -9` no `qs`, PID no
  arquivo, o shell novo para o órfão), FR-063 (S4 de novo, com o shell), SC-013 (tempos), SC-014 (`sha256sum`, `ls`).
- Sem hyprsunset (a camada limpa): US8.8 de verdade.

**Ajustes:** `block-catalog.sh` (FR-038 aceita o hyprsunset; as 4 linhas comparadas), `block-reads.sh` (sai o `night:"OFF"`),
`block-adapter.sh` (US8.11). A `check-003` continua no showroom, com o toggle falso.

**Rodada:** `check-019` inteira, `check-003` e `check-008`, nos dois perfis (1080 e 1,25), medidas. Antes e depois de
SYSTEM › Display nas duas telas, pro Chrome do dono (SC-006).

## Teste do dono (na máquina dele, depois de instalar; não roda antes)

1. `yorha update` pergunta pelo hyprsunset; responder sim. Display mostra as 4 linhas, Night light em Off.
2. On: o notebook (eDP-1) e o Dell (DP-2) ficam quentes. Trocar Warmth pelos 4 passos: muda sem piscar.
3. Off: as duas voltam ao normal.
4. Scheduled, com Starts at na próxima meia hora: esquenta sozinha em até 1 minuto depois da hora.
5. Sunset to sunrise: o card diz o pôr do sol de hoje (perto de 17:26) e `Fortaleza, from the time zone`. Dizer se o lugar
   está longe de onde você mora.
6. Com a luz acesa: plugar o Dell de novo (fica quente), `hyprctl reload` (fica), suspender e acordar (fica), fechar e abrir a
   tampa.
7. Suspender antes do fim do horário e acordar depois: em até 1 minuto, a tela fica normal.
8. Reiniciar o shell com a luz acesa: pisca 1 a 2 s e volta.
9. Um jogo ou vídeo em tela cheia continua quente; um screenshot sai sem a cor (esperado).
10. Se um dia o `wl-gammarelay-rs` (do Serpantinum) estiver rodando, as linhas ficam apagadas dizendo isso; hoje ele está
    instalado e parado.

O log do Hyprland do dono já diz `crtc supports CTM` nas duas telas (nvidia-open 615), e o `render:ctm_animation` em auto
esmaece a troca na NVIDIA ≥ 575. **A máquina do dono é o teste real** das duas telas; a VM não mostra a cor. Se a NVIDIA não
esquentar uma das telas, o recurso é o `wlr-gamma-control` (um backend de cor com wlsunset ou wl-gammarelay-rs), que o
Hyprland também tem: muda só o backend, não o provedor nem as linhas, e volta pro dono como decisão.

## Frentes

| Fase | Agente | Worktree / branch | Lab | VM | Só ela mexe em |
|---|---|---|---|---|---|
| 1, já | Opus 5.5 medium | `019-luz-noturna` | `lab-019-luz` (sai da `lab-instalacao-dono`) | `t-luz-1`, `t-luz-57` | `nightsun.js`, `SysNight.qml`, `sondagem.md`, `lab/019/{sol-ref,block-night.sh}` |
| 2, depois da 018 na `main` | Opus 5.5 medium | a mesma, com a `main` juntada | `lab-019-luz`, com a `lab` da 018 juntada | `t-luz-2` | os arquivos da tabela do item 4 |

No máximo 4 VMs ao mesmo tempo no lab inteiro, cada uma com `NIER_LAB_CPUS=4 NIER_LAB_MEM=4G`; a 018 está usando as dela.

## Riscos

| Risco | O que faz |
|---|---|
| A VM não tem CTM (S1) | O caminho real fica no IPC e no processo; a cor, no teste do dono |
| O hyprsunset lê a config da pessoa mesmo com `HOME` trocado (S2) | Não lê (S2, 09.11). Se uma versão nova passar a ler de outro lugar: um `-c` com conf vazio, se ele voltar a existir (a 0.4.0 não tem); senão o card avisa quando há `profile` no conf da pessoa |
| Outro hyprsunset tira o socket do do produto (S3) | Parar e subir de novo quando o IPC não responde (item 1) |
| NVIDIA não esquenta uma das telas | Backend por `wlr-gamma-control`; decisão do dono |
| Uma versão nova do hyprsunset muda o IPC | O backend lê a resposta; erro vira o motivo da FR-064, não um WARN |
| Conflito com a 018 | Fase 2 só depois dela; fase 1 só em arquivos novos |
