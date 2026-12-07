# Feature Specification: SYSTEM de verdade

**Feature Branch**: `019-sistema-real` (sai da `015-correcoes`, commit 15bea74)

**Created**: 2026-11-03

**Status**: Aprovada pelo dono em 03.11, junto com o plano geral, a ordem das ondas e as respostas às 5
perguntas (ver "Decisões do dono").

**Input**: A auditoria da 015 (D-01) achou 31 das 63 opções do SYSTEM (SUPER+I) com valores
inventados: Wi-Fi `home-5G`, teclado Bluetooth `K2 Keyboard`, bateria `87% · charging` num PC sem
bateria. Mudar o valor só grava no `settings.json`. O dono, em 03.11: "mapear tudo que a gente tem
faltando e fazer um plano pra implementar TODAS os placeholders... classificar por ordem de
complexidade e fazer os mais simples. os que dependem de outra ferramenta tu fala comigo pra gente
ir ajustando." As opções viram reais, das simples pras difíceis. Fonte: o plano aprovado (`frolicking-juggling-lemon.md`); aqui, "onda" é o que o plano
chama de onda.

## As 31 opções

As outras 32 opções do catálogo já são reais e não mudam: Sound (5, da 013), Notifications (11),
Appearance (5), Pause menu (5), Keyboard › Layouts (1), Updates (5).

Onda 1 tem 15 opções, a onda 2 acrescenta 2 e a onda 3, 14. Resolution, Refresh rate e Scale aparecem
em duas ondas: leem na 1B e mudam na 2. **Nota da 018 (junção):** a onda 2 delas é a aba DISPLAYS da 018, e as três
contam como reais por ela (FR-012, SC-008); em SYSTEM › Display ficam Brightness, Night light e Arrange displays….

| Opção | Onda | O que a linha faz quando real | De onde vem o valor | Sem o hardware ou a ferramenta |
|---|---|---|---|---|
| Display › Resolution | 1B lê; 2 muda | 1B: mostra a resolução real, só leitura. 2: troca. **Real pela aba DISPLAYS (018):** sai de Display, que ganha Arrange displays… | `hyprctl monitors -j`, pelo adaptador | Compositor sem suporte: a linha some |
| Display › Refresh rate | 1B lê; 2 muda | 1B: mostra os Hz reais, só leitura. 2: troca. **Real pela aba DISPLAYS (018)**, igual a Resolution | `hyprctl monitors -j` | Igual a Resolution |
| Display › Scale | 1B lê; 2 muda | 1B: mostra a escala real, só leitura. 2: troca. **Real pela aba DISPLAYS (018)**, igual a Resolution | `hyprctl monitors -j` | Igual a Resolution |
| Display › Brightness | 1B | Lê e muda a luz da tela | sysfs, o mesmo aparelho que o `Osd.qml` usa; escreve por `brightnessctl` | Sem luz de tela: apagada, "No backlight on this screen." Com luz e sem `brightnessctl`: mostra o valor, não muda, e o card diz por quê |
| Display › Night light | 3 | Vira 4 linhas: Off, On, Scheduled ou Sunset to sunrise; o horário; o calor ([luz-noturna/spec.md](luz-noturna/spec.md), conversa de 09.11). **Real (luz-noturna, L006 a L017, 09.11)**; a cor nas duas telas fica no teste do dono | hyprsunset, subido pelo adaptador; o sol pelo fuso, sem rede | Sem hyprsunset ou com outra ferramenta de cor da pessoa: apagadas, com o motivo. Compositor sem suporte: somem |
| Sound › Output | 1A | Troca a saída padrão do sistema | `Pipewire.nodes` e a saída padrão do PipeWire, que guarda a escolha; o produto não guarda cópia | Nenhuma saída: apagada, "No sound output found." |
| Sound › Volume | 1A | Lê e muda o volume da saída padrão | PipeWire, sem cópia salva | Igual a Output |
| Sound › Mute | 1A | Liga e desliga o mudo da saída padrão | PipeWire, sem cópia salva | Igual a Output |
| Sound › Microphone | 1A | Lê e muda o nível do microfone padrão | PipeWire, sem cópia salva | Sem microfone: apagada, "No microphone found." |
| Network › Wi-Fi | 3 → **real pela spec 020** ([../020-rede-e-bluetooth/spec.md](../020-rede-e-bluetooth/spec.md)) | Liga e desliga o Wi-Fi | NetworkManager (`Quickshell.Networking`); rfkill pra ler o bloqueio | Sem Wi-Fi: apagada, "No Wi-Fi adapter on this machine." Sem o serviço: apagada, "NetworkManager is not running." Bloqueio de hardware: apagada com o motivo |
| Network › Network | 3 → **real pela spec 020** ([../020-rede-e-bluetooth/spec.md](../020-rede-e-bluetooth/spec.md)): vira a lista viva de redes embaixo das linhas | Lista as redes (sinal em 4 quadrados), conecta, pede a senha na tela, Disconnect e Forget | NetworkManager | A lista vazia diz o motivo (sem Wi-Fi, Wi-Fi off, modo avião, sem serviço) |
| Network › Wired | 3 → **real pela spec 020** ([../020-rede-e-bluetooth/spec.md](../020-rede-e-bluetooth/spec.md)) | Mostra o IP do cabo, "Cable unplugged" ou "Cable in, no address yet" | NetworkManager e, sem ele, o kernel (`/sys/class/net`, `ip`) | Sem placa com fio: apagada, "No network cable on this machine." |
| Network › VPN | 3 → spec 020 ([../020-rede-e-bluetooth/spec.md](../020-rede-e-bluetooth/spec.md)): **a linha saiu (D-4)**, VPN numa spec própria se o dono quiser | — | — | — |
| Network › Airplane mode | 3 → **real pela spec 020** ([../020-rede-e-bluetooth/spec.md](../020-rede-e-bluetooth/spec.md)) | Desliga Wi-Fi (rfkill) e Bluetooth; desligar devolve o que estava ligado, mesmo depois de reiniciar o shell | Flag do produto em `network.json` (pasta de estado), rfkill, bluez | Sem o NetworkManager: apagada com o motivo |
| Bluetooth › Bluetooth | 3 → **real pela spec 020** ([../020-rede-e-bluetooth/spec.md](../020-rede-e-bluetooth/spec.md)) | Liga e desliga o adaptador | bluez (`Quickshell.Bluetooth`) | Sem adaptador: apagada, "No Bluetooth adapter on this machine." Sem o serviço: "bluez is not running." rfkill: apagada com o motivo |
| Bluetooth › K2 Keyboard | 3 → **real pela spec 020** ([../020-rede-e-bluetooth/spec.md](../020-rede-e-bluetooth/spec.md)): o exemplo saiu, vira a lista viva de aparelhos | Pareados sempre (conectado primeiro, bateria quando o aparelho diz), Connect/Disconnect/Forget | bluez | A lista vazia diz o motivo |
| Bluetooth › Headphones | 3 → **real pela spec 020** ([../020-rede-e-bluetooth/spec.md](../020-rede-e-bluetooth/spec.md)): igual a K2 Keyboard | — | bluez | Igual a Bluetooth |
| Bluetooth › Pair a device | 3 → **real pela spec 020** ([../020-rede-e-bluetooth/spec.md](../020-rede-e-bluetooth/spec.md)) | Procura enquanto ligado e a tela aberta; pareia com confirmação do código ou PIN na tela (agente pelo `bluetoothctl`) | bluez, `bluetoothctl` | Igual a Bluetooth |
| Appearance › Interface scale | 1D | Muda o tamanho da UI na hora | `Settings.uiScale`; salvo na pasta de estado | Não depende de nada |
| Appearance › Top bar height | 1D | Muda a altura da barra na hora | `Settings.barHeight`; salvo na pasta de estado | Não depende de nada |
| Appearance › Cursor size | 2 → **saiu (dono, 17.11: "esquece o cursor")** | — | — | A linha saiu do catálogo; `settings.appearance.cursor-size` nos `retired` (FR-007) |
| Appearance › Language | 2 → **escondida na 0.1.0 (dono, 17.11: a 0.1.0 sai só em inglês)** | Volta com a fase U5b: troca o idioma da UI | Fase U5b: `Strings.qml` e catálogo por idioma | Até a U5b a linha não existe; `settings.appearance.language` nos `retired` (FR-007) |
| Keyboard › Caps Lock | 1C | Muda o que a tecla faz | `input:kb_options` do Hyprland, pelo adaptador, somado ao que a pessoa já tem; salvo na pasta de estado | Compositor sem suporte: a linha some |
| Keyboard › Repeat delay | 1C | Muda a espera antes de repetir | `input:repeat_delay`; salvo na pasta de estado | Igual a Caps Lock |
| Keyboard › Repeat rate | 1C | Muda a velocidade da repetição | `input:repeat_rate`; salvo na pasta de estado | Igual a Caps Lock |
| Keyboard › Shortcuts | 1C | Abre a lista dos atalhos do produto, só leitura | Os binds do `yorha-shell.lua`, com o `YORHA_MOD` em uso | Compositor sem suporte: a linha some. Hyprland que não diz o modificador: a lista usa SUPER e avisa |
| Power › Battery | 1B | Mostra a carga real, só leitura | `Battery.qml` (UPower) | Sem bateria: apagada, "No battery on this machine." Sem UPower: apagada, "UPower is not installed." |
| Power › Profile | 3 | Troca o perfil de energia; lista só os perfis que a máquina tem e segue a troca feita fora do shell | power-profiles-daemon, opcional em `system/deps` (o instalador pergunta antes); o ppd guarda o perfil, o shell não salva nada | Decidido pelo dono em 06.11 (opção A). Sem o serviço: apagada, "power-profiles-daemon is not installed." Desempenho limitado pelo ppd (colo, calor): a nota do card diz por quê. Escrita recusada: volta ao real e a nota diz |
| Power › Screen off after | 3 | Desliga a tela depois do tempo parado. **Definida na 017** (FR-032 a FR-035): linha do produto, padrão 5 min, com DEFAULT no card | IdleMonitor (embutido), a tela pelo adaptador (`screenPower`) | Compositor sem `screenPower`: a linha some. hypridle ou swayidle rodando: apagada, "hypridle is handling idle time." (017 FR-054) |
| Power › Suspend after | 3 | Suspende depois do tempo parado. **Definida na 017**: linha do produto, padrão 15 min com bateria interna e Never sem, decidido na primeira subida (017 FR-066); suspende já trancado com Lock before suspend | IdleMonitor e logind (017) | hypridle ou swayidle rodando: apagada, com o mesmo motivo |
| Power › Lid closed | 3 | **Definida na 017** (FR-041 a FR-049): `sys.power.lid`, só leitura com NOW; o card diz os dois casos (com outra tela, sem), o modo de sono e o aviso do `deep` (Enter copia o comando, nunca roda). Com outra tela ligada, a tampa apaga só a embutida pelo lado do compositor (018) | A regra do logind (`HandleLidSwitch*`), o lado do compositor (`lidSwitch`) e `/sys/power/mem_sleep` | Sem tampa: apagada, "No lid on this machine." Bind de tampa da pessoa: "Your config handles the lid." |

**Emenda da 017 (junção, T043):** entram 4 linhas novas em Power, do produto, com DEFAULT no card: Lock after (padrão 5 min),
Lock before suspend (ON), Lock clock (Big) e Lock information (Recommended). O catálogo passa de 61 (depois da 018) pra 65. As
três linhas da onda 3 acima (Screen off after, Suspend after, Lid closed) contam como reais pela 017 (FR-012, SC-008).

**Emenda de 17.11 (fix-aviso-catalogo, decisões do dono):** "esquece o cursor": Appearance › Cursor size sai do
catálogo. A 0.1.0 sai só em inglês: Appearance › Language fica escondida até a fase U5b (i18n). As duas chaves, que
nada lia, entram nos `retired` (FR-007). Das 31, 29 ficam pra 0.1.0; Appearance passa a ter 7 linhas.

## Revisões de specs anteriores

- **003, FR-018** ("Nada mexe no sistema"): passa a valer só pras opções sem provedor do sistema. As
  opções `sys.*` desta spec mudam o sistema em tempo de execução. A regra "com fixtures nada é lido
  nem escrito" continua, e vale também pro sistema.
- **003, FR-019** (o catálogo é dado de teste): `shell/fixtures/settings-default.json` passa a ser o
  catálogo do produto. Os dados de teste vão pra `fixtures/settings-showroom.json` (FR-008).
- **003, FR-017** (linha apagada por dependência): a mesma aparência passa a valer pra "o sistema não
  tem isso" (FR-004).
- **013, Keyboard › Layouts** (research R6): hoje os layouts salvos voltam depois de todo reload. Passam a
  voltar só enquanto o `kb_layout` do arquivo e o `kbLayouts` do `shell.json` não mudarem (FR-040). A nota
  "The layouts are saved, but … can't apply them yet" sai: num compositor sem suporte, a linha some (FR-045).
- **004, FR-030 e FR-031; 008, a ordem de quem vale; e as chaves salvas da 013, da U13 e da 015:** "a escolha
  guardada vale mais que o `shell.json`" passa a valer só até a pessoa editar aquela chave no arquivo (FR-041).

## Princípio II

Nada desta spec edita o `hyprland.lua` da pessoa. Leitura e mudança passam pelo compositor e pelo
PipeWire, e o que o produto guarda fica em `$XDG_STATE_HOME/yorha-shell/settings.json`. Os dois pontos
que encostavam no princípio foram decididos pelo dono em 03.11:

1. **"O `hyprland.lua` e os dotfiles são da pessoa".** Um valor que a pessoa mudou no menu vale só enquanto o
   valor do arquivo dela não mudar. Se ela editou o arquivo, vale o arquivo. Isso vale pra todas as opções com
   um arquivo por trás. Uma linha que ela não mexeu fica com o valor do arquivo. Ver D2.
2. **"O que fica de fora: hardware" (1A, 1B e a onda 3).** "Hardware" quer dizer drivers e firmware. A
   emenda MINOR da constituição (2.2.0) diz isso nesta branch. Ver D3.

## User Scenarios & Testing *(mandatory)*

### Como cada coisa se prova

Toda rodada abre com `lab/perf begin` e fecha com `lab/perf end --result …`, na tela de 1080 e na de
1,25. As evidências abaixo saem da `check-019`, nova, no lab privado.

| O quê | Como se prova | Teste do dono, depois de instalar |
|---|---|---|
| Som | **De verdade na VM**, com 2 null sinks e uma fonte: `settings dump` e `wpctl` | Saídas reais (alto-falante, fone, HDMI), microfone real |
| Teclado | **De verdade na VM**: `settings dump` e `hyprctl getoption -j` | A sensação da repetição, o Caps Lock físico |
| Interface scale, Top bar height | **De verdade na VM**: screenshots e `settings dump` | Olhar no notebook |
| Display (leitura) | **De verdade na VM**: `settings dump` contra `hyprctl monitors -j` | Hz real do painel |
| Bateria, luz de tela | **Só por fixture.** O estado sem o recurso é real na VM | Bateria, carregador e luz de tela de verdade |

### User Story 1 - A base comum (Onda 0, Priority: P1)

Quem abre o SYSTEM vê o que o sistema diz, e uma linha que o sistema não tem como atender fica
apagada e diz por quê. Essa base vem antes do paralelo (princípio VI), num agente só: som, leituras,
teclado e aparência se apoiam nela.

**Why this priority**: Sem ela, cada frente inventa o próprio jeito de ligar uma linha ao sistema.

**Independent Test**: Com o catálogo de teste, as checks antigas passam sem mudar o que testam; com
o catálogo do produto, uma opção de prova ligada a um provedor lê, muda e fica indisponível.

**Acceptance Scenarios**:

1. **Given** uma linha `sys.*` com o provedor disponível, **When** o valor muda no sistema, **Then**
   a linha mostra o novo valor. **Evidência:** `settings dump`, antes e depois.
2. **Given** um provedor com `available` falso, **When** o foco chega na linha, **Then** ela fica
   apagada, continua focável, ← → e Enter não fazem nada, e o card diz o motivo. **Evidência:**
   screenshot e `settings dump` (`dimmed` e o motivo).
3. **Given** um `settings.json` com `settings.sound.volume` e `settings.display.brightness` salvos pela
   versão anterior, **When** o shell sobe duas vezes, **Then** esses valores não são aplicados e somem
   do arquivo. **Evidência:** `jq` no `settings.json` antes e depois das duas subidas.
4. **Given** a linha Sound › Volume, **When** roda `settings reset`, **Then** o volume do sistema não
   muda. **Evidência:** `wpctl get-volume` antes e depois.
5. **Given** o fixture `settings` apontando pro showroom, **When** rodam a check-003, a 008 e a 013,
   **Then** elas passam testando a mesma mecânica (escolha, toggle, `needs`, ação ocupada).
   **Evidência:** `results.txt` das três e o relatório do `lab/perf`.

---

### User Story 2 - Som (Onda 1A, Priority: P1)

A pessoa escolhe a saída, muda o volume, o mudo e o microfone no menu. As teclas e o menu mostram
sempre o mesmo número, porque os dois leem o sistema.

**Why this priority**: É o que mais se usa, e o Pipewire já é dependência.

**Independent Test**: Na VM, com 2 null sinks, trocar a saída e o volume pelo teclado e conferir no
`wpctl`.

**Acceptance Scenarios**:

1. **Given** 2 null sinks, **When** a pessoa escolhe o outro em Output, **Then** ele vira a saída padrão.
   **Evidência:** `wpctl status` e `settings dump`.
2. **Given** Volume em foco, **When** → é apertado, **Then** o volume sobe 2 e a barra acompanha, sem
   OSD. **Evidência:** `wpctl get-volume`, screenshot da barra, teste `osd-quiet` da check-008.
3. **Given** o menu aberto em Volume, **When** `wpctl set-volume` muda de fora, **Then** a linha segue em
   até 1 s. **Evidência:** `settings dump` com o tempo medido.
4. **Given** a linha Mute, **When** é ligada, **Then** a saída padrão fica muda, a barra mostra MUTE e a
   linha Volume continua mostrando o nível. **Evidência:** `wpctl get-volume` (`[MUTED]`), screenshot.
5. **Given** uma fonte na VM, **When** Microphone muda, **Then** o nível da fonte padrão muda.
   **Evidência:** `wpctl get-volume @DEFAULT_AUDIO_SOURCE@`.
6. **Given** a saída escolhida é removida (`pw-cli destroy` no null sink), **When** a lista está aberta,
   **Then** a lista perde o item, o foco cai num item que existe e o log fica limpo. **Evidência:**
   screenshot, `settings dump`, log do QML.
7. **Given** nenhum sink, **When** a categoria abre, **Then** Output, Volume e Mute ficam apagadas com o
   motivo. **Evidência:** screenshot e `settings dump`.
8. **Given** a outra saída escolhida em Output, **When** a VM reinicia, **Then** ela continua a saída padrão, e
   o `settings.json` não tem a escolha. **Evidência:** `wpctl status` antes e depois, `jq` no `settings.json`.
   Se a saída não ficar, a decisão D4 volta pro dono.

---

### User Story 3 - Leituras: bateria, luz de tela, Display (Onda 1B, Priority: P1)

Nenhum número inventado sobre a máquina: bateria, luz e tela mostram o que é verdade, ou dizem que
a máquina não tem.

**Why this priority**: É a informação falsa mais visível da D-01.

**Independent Test**: Na VM sem fixture, Battery e Brightness apagadas com o motivo e Display igual ao
`hyprctl`. Com fixture, os valores do fixture.

**Acceptance Scenarios**:

1. **Given** a VM sem bateria, **When** Power abre, **Then** Battery está apagada, com "No battery on this
   machine.", e a barra continua sem BAT. **Evidência:** screenshot e `settings dump`.
2. **Given** o fixture `battery` com `{percent: 64, charging: false}` e depois `{percent: 87, charging:
   true}`, **When** Power abre, **Then** a linha diz `64%` e depois `87% · charging`. **Evidência:**
   screenshots do fixture. O hardware real é teste do dono.
3. **Given** a VM sem luz de tela, **When** Display abre, **Then** Brightness está apagada com "No backlight
   on this screen.". **Evidência:** screenshot e `settings dump`.
4. **Given** o fixture `brightness` com 40, **When** → é apertado, **Then** a linha vai a 45, em memória, sem
   rodar nada no sistema. **Evidência:** `settings dump` do fixture. A escrita real é teste do dono.
5. **Given** o perfil `hidpi` e o de 1080 da VM, **When** Display abre, **Then** Resolution, Refresh rate e
   Scale batem com o monitor em foco no `hyprctl monitors -j`, e ← → não mudam nada. **Evidência:**
   `settings dump` comparado com o `hyprctl`, screenshot, nas duas telas.
6. **Given** a escala muda por `hyprctl eval` com o menu aberto, **When** passa 1 s, **Then** a linha Scale
   mostra o valor novo. **Evidência:** `settings dump`.
7. **Given** duas telas (uma saída `headless` a mais na VM), **When** o foco passa pra outra, **Then** as três
   linhas mostram os valores dela, e o card, o nome dela. **Evidência:** `settings dump` comparado com o
   `hyprctl monitors -j`, screenshot.

**Nota da 018 (junção):** os cenários 5 a 7 saem com a 018: Display fica com Brightness, Night light e Arrange displays…; o que
eles provavam está na `check-018` (blocos `telas` e `display`).

---

### User Story 4 - Teclado (Onda 1C, Priority: P2)

A pessoa ajusta a repetição e o Caps Lock no menu, a mudança vale na hora, sobrevive a reload e a
login, e o arquivo dela não é tocado. Keyboard › Shortcuts mostra os atalhos de verdade.

**Why this priority**: Depende só do Hyprland e repete um padrão aprovado, mas pesa menos que os dados
falsos sobre a máquina.

**Independent Test**: Na VM, mudar Repeat delay, dar `hyprctl reload` e conferir `getoption`.

**Acceptance Scenarios**:

1. **Given** Repeat delay em 400, **When** a pessoa escolhe 300, **Then** `input:repeat_delay` vira 300 na
   hora. **Evidência:** `hyprctl getoption -j input:repeat_delay`.
2. **Given** o valor mudado, **When** roda `hyprctl reload` e, depois, o shell reinicia, **Then** o valor
   escolhido volta nos dois casos. **Evidência:** `getoption` depois de cada um, `settings.json`.
3. **Given** a config com `kb_options = "grp:alt_shift_toggle"`, **When** Caps Lock vira Escape, **Then**
   `input:kb_options` tem `grp:alt_shift_toggle,caps:escape`; **When** volta a Caps Lock, **Then** só
   sobra `grp:alt_shift_toggle`. **Evidência:** `getoption -j input:kb_options`.
4. **Given** a config com `repeat_delay = 250`, sem nada salvo, **When** Keyboard abre, **Then** a linha
   mostra `250 ms`, nada é aplicado e nada é salvo. **Evidência:** `settings dump`, `settings.json`.
5. **Given** Repeat rate, **When** o slider desce até o fim, **Then** para no mínimo e a tecla continua
   repetindo. **Evidência:** `getoption -j input:repeat_rate`.
6. **Given** `YORHA_MOD = "ALT"` na VM, **When** Shortcuts abre, **Then** a lista mostra ALT+Esc, ALT+I,
   ALT+T, ALT+N, ALT+CTRL+N e as teclas de volume e de luz, e nada falso: é a mesma lista do
   `yorha-shell.lua`. **Evidência:** screenshot e a comparação feita pela check-019.
7. **Given** a check-019 inteira rodada, **When** ela termina, **Then** o `hyprland.lua` da VM está igual.
   **Evidência:** `sha256sum` antes e depois.
8. **Given** a config com `repeat_delay = 250` e `repeat_rate = 30`, **When** a pessoa muda só Repeat delay pra
   300 e roda `hyprctl reload`, **Then** `repeat_delay` fica em 300 e `repeat_rate` fica em 30, o do arquivo.
   **Evidência:** `getoption -j` das duas, depois do reload.
9. **Given** Repeat rate em 50 pelo menu, com outro valor no arquivo, **When** roda um `hyprctl reload` sem editar
   nada, **Then** fica em 50; **When** o arquivo é editado pra 30 e recarregado, **Then** fica em 30, o valor
   salvo do menu some e um novo reload continua em 30. **Evidência:** `getoption -j input:repeat_rate` depois de
   cada passo, `jq` no `settings.json`.
10. **Given** Caps Lock em Escape pelo menu e o arquivo com `kb_options = "grp:alt_shift_toggle"`, **When** o
    arquivo troca só o `grp:` e recarrega, **Then** `caps:escape` continua somado ao valor novo; **When** o arquivo
    ganha `ctrl:nocaps` e recarrega, **Then** vale o do arquivo e a escolha do menu some. **Evidência:**
    `getoption -j input:kb_options` depois de cada passo, `jq` no `settings.json`.
11. **Given** um valor mudado pelo menu, **When** só o shell reinicia, sem reload, **Then** a escolha continua e
    não conta como edição do arquivo. **Evidência:** `getoption -j`, `jq` no `settings.json`.

---

### User Story 5 - Aparência (Onda 1D, Priority: P2)

A pessoa muda o tamanho da UI e a altura da barra pelo menu, e vê na hora, sem editar `shell.json`.

**Why this priority**: Não depende de nada, mas mexe no layout inteiro e é a frente com mais risco
visual.

**Independent Test**: Na VM, trocar as duas opções e olhar o menu e a barra em 1080 e em 1,25.

**Acceptance Scenarios**:

1. **Given** Interface scale, **When** cada valor (90, 100, 110, 125%) é escolhido, **Then** a UI muda na
   hora, o foco fica na linha e nenhuma coluna do menu passa da área dela. **Evidência:** screenshot de
   cada valor, nas duas telas, e `settings dump` (`geometry`).
2. **Given** Top bar height, **When** cada valor (40, 50, 68, 80 px) é escolhido, **Then** a barra muda, as
   janelas se ajustam e nada é cortado. **Evidência:** screenshots e `hyprctl layers`.
3. **Given** as combinações 125% com 40 px, 125% com 80 px e 90% com 40 px, **When** a barra e o menu são
   abertos, **Then** nada é cortado e nada estoura a tela. **Evidência:** screenshots, nas duas telas.
4. **Given** um valor escolhido, **When** o shell reinicia, **Then** ele continua. **Evidência:**
   `settings.json` e `settings dump`.
5. **Given** um `shell.json` com `barHeight: 72` e `uiScale: 1.2`, nada salvo, **When** Appearance abre,
   **Then** a linha mostra `72 px` e `120%`, a UI usa esses valores e o log não reclama. **Evidência:**
   screenshot, `settings dump`, log do QML.
6. **Given** os dois valores salvos, **When** roda `settings reset`, **Then** voltam ao do `shell.json`.
   **Evidência:** `settings dump`.

---

### User Story 6 - O arquivo editado vence, em todas as opções (Priority: P2)

Quem edita o próprio arquivo depois de mexer no menu fica com o que escreveu. O menu não desfaz a edição.

**Why this priority**: É a regra geral do dono sobre as configs da pessoa, e vale pra opções que já existem.

**Independent Test**: Na VM, mudar a opção no menu, dar um reload sem editar (o menu fica), editar o arquivo e
recarregar (o arquivo fica).

**Acceptance Scenarios**:

1. **Given** Layouts em `us,br` pelo menu, **When** roda um reload sem editar, **Then** fica `us,br`; **When** o
   `kb_layout` do arquivo muda pra `de` e recarrega, **Then** fica `de` e a escolha salva some. **Evidência:**
   `hyprctl devices -j`, `jq` no `settings.json`.
2. **Given** Interface scale em 110% e Top bar height em 50 px pelo menu, **When** o shell reinicia sem editar nada,
   **Then** os dois continuam; **When** o `shell.json` ganha `uiScale: 1.25` e `barHeight: 72`, **Then** valem os do
   arquivo e os salvos somem. **Evidência:** `settings dump`, `jq` no `settings.json`, screenshot.
3. **Given** Reduce motion, Vignette e Background motion mudados pelo menu, **When** cada chave é editada no
   `shell.json`, **Then** vale o arquivo e o salvo daquela chave some; as outras ficam. **Evidência:** `shellValues`
   do `settings dump`, `jq` no `settings.json`.
4. **Given** um valor salvo, **When** o `shell.json` fica com JSON inválido e depois volta ao que era, **Then** o
   valor salvo continua. **Evidência:** `jq` no `settings.json` depois de cada passo.
5. **Given** o arquivo com `repeat_rate = 25` e o menu em 50, **When** `hyprctl eval` põe 40 e só o shell reinicia,
   **Then** a escolha do menu continua; **When** roda um reload, **Then** fica em 50. **Evidência:** `getoption -j`,
   `jq` no `settings.json`.
6. **Given** o arquivo com `repeat_rate = 25`, depois de um reload, e `hyprctl eval` pondo 40, **When** a pessoa muda
   a linha pra 50 e roda um reload, **Then** fica em 50: a edição fora do arquivo não virou a base. **Evidência:**
   `getoption -j`, `jq` no `settings.json`.
7. **Given** um valor salvo, **When** o `defaults.json` muda aquele padrão, como num update, e o shell reinicia, **Then**
   o valor salvo continua. **Evidência:** `settings dump`, `jq` no `settings.json`.
8. **Given** um valor salvo no teclado, **When** o arquivo fica com erro de config e recarrega, **Then** o valor salvo
   não some. **Evidência:** `hyprctl configerrors`, `jq` no `settings.json`.

---

### User Story 7 - Pronto pra outros compositores (Priority: P2)

O SYSTEM não supõe o Hyprland. Num compositor sem suporte, a linha não aparece, em vez de prometer o que não faz.

**Why this priority**: O dono: "algumas dessas configs vão precisar suportar mango e niri".

**Independent Test**: Na VM, subir o shell com `YORHA_COMPOSITOR=none` e com `=niri`, e abrir o SYSTEM.

**Acceptance Scenarios**:

1. **Given** `YORHA_COMPOSITOR=none`, **When** o SYSTEM abre, **Then** as linhas de teclado e de Display que dependem do
   compositor não aparecem, o `settings dump` as lista em `hidden`, e Sound continua funcionando. **Evidência:**
   screenshot, `settings dump`, `wpctl get-volume`.
2. **Given** `YORHA_COMPOSITOR=niri` numa sessão do Hyprland, **When** o shell sobe, **Then** o backend é o `none`, e
   nada é lido nem aplicado no Hyprland. **Evidência:** o backend no dump, `getoption -j` antes e depois.
3. **Given** uma categoria que ficou sem nenhuma linha, **When** o SYSTEM abre, **Then** ela não aparece e nenhuma
   coluna fica vazia. **Evidência:** screenshot, `settings dump`.
4. **Given** o código do shell, **When** a check-019 procura `hyprctl` e `Quickshell.Hyprland` fora de
   `shell/services/compositor/`, **Then** não acha nada além de comentários. **Evidência:** o resultado da busca.

---

### Edge Cases

- **Volume acima de 100%:** as teclas sobem até 150% (`wpctl -l 1.5`). O slider mostra o topo e o card, o
  número real. O volume só muda quando a pessoa mexe na linha.
- **Segurar a tecla no slider:** a última posição vence, e as mudanças não se acumulam na fila.
- **A escrita falhou** (`brightnessctl` recusou, `hyprctl eval` respondeu erro): a linha volta ao valor real
  e o card diz o que houve.
- **Dois aparelhos de luz de tela:** a leitura e a escrita falam do mesmo.
- **Só uma saída:** a linha Output mostra o nome dela, e ← → não fazem nada.
- **Nomes longos de aparelho:** o texto corre em letreiro (`ScrollingLabel`), como nos outros menus.
- **Mais de 3 saídas:** Enter abre a janelinha de escolha, que rola por linhas inteiras.
- **Microfone mudo pela tecla:** Microphone mostra o nível, e o card diz que está mudo.
- **`kb_options` com outra regra pro Caps Lock** (`caps:swapescape`, `ctrl:swapcaps`): a linha mostra `Custom`.
  Escolher um valor troca essa regra; sem escolha, nada muda.
- **A pessoa mudou a própria config e deu reload, sem nada salvo no menu:** a linha segue o novo valor.
- **Teclado com regra própria na config (`hl.device`):** o valor geral não vale pra ele. Fica como está.
- **Saídas que aparecem em outro perfil da placa de som:** Output lista só as que o PipeWire expõe; trocar
  o perfil da placa fica fora.
- **Tela em foco muda com o menu aberto:** Display segue a tela em foco, e o card troca o nome (D5).
- **A pessoa edita a config depois de mudar a linha no menu:** vale o arquivo, e o valor salvo do menu é esquecido
  (D2).
- **A pessoa grava no arquivo o mesmo valor que já estava lá:** não dá pra perceber a edição, e o valor do menu
  continua. É um limite conhecido.
- **O arquivo mudou com a sessão desligada:** o login conta como reload, porque o compositor sobe com o valor do
  arquivo.
- **`hyprctl eval` antes de um reload, com o shell reiniciando:** não conta como edição (FR-039).
- **Limite, sem garantia: `hyprctl eval` antes da primeira subida do shell numa sessão** (um `exec-once` da pessoa, ou
  instalar no meio da sessão). O shell não tem como saber que o valor não veio do arquivo, então ele vira a base. No
  reload ou login seguinte, isso pode parecer uma edição, e o valor do menu é esquecido. O erro cai pro lado do arquivo
  da pessoa, e a linha continua mostrando o valor real.
- **Limite: reload com o arquivo editado e o shell desligado, na mesma sessão.** O shell sobe e reaplica o valor do menu,
  porque não viu o reload. O próximo reload percebe a edição e o arquivo volta a valer. Não vale pros monitores (018
  FR-036): lá a comparação roda no compositor, com o shell desligado também.
- **`shell.json` apagado:** é uma edição. As chaves que estavam nele perdem o valor salvo.
- **`shell.json` criado com o shell no ar, sem a pasta `~/.config/yorha-shell`:** vale sem reiniciar. **Limite:** o aviso vem da pasta de cima (`~/.config`); se ela também não existir quando o shell sobe, só um reinício lê o arquivo.
- **Erro na config:** o Hyprland pode parar de responder enquanto desenha o aviso de erro (na 0.56.2 e na 0.57.0, com o shell ou sem ele, cerca de 2 em 100 saves com erro no lab). A causa é do Hyprland, e o produto não espera nem tenta evitar (`sondagem.md`). Um `hyprctl dispatch` de fora logo depois do save não faz o menu esquecer o valor salvo (0 esquecidos em 19 rodadas a 0,05 s e 20 a 1 s, somando as duas versões).
- **Layouts com as duas bases (decisão do dono, 05.11):** quando a pessoa tem `kbLayouts` no `shell.json` e também muda o `kb_layout` do arquivo do compositor, o valor salvo do menu é esquecido e vale o `kbLayouts` do `shell.json`.

## Requirements *(mandatory)*

### Functional Requirements

**Onda 0: base comum (antes do paralelo)**

- **FR-001**: `SettingsModel` MUST aceitar uma terceira fonte viva, além de `Settings` e `NotifyPrefs`:
  `"setting": "sys.<provedor>.<chave>"`, atendida por um provedor com `levelsOf`, `levelOf`, `setLevel`,
  `available` e `reason`.
- **FR-002**: Uma linha `sys.*` MUST mostrar só o que o provedor diz, nunca o `value` do catálogo nem um
  valor salvo. Se a escrita falhar, a linha volta ao valor real e o card diz o que houve.
- **FR-003**: A lista de valores de uma linha `sys.*` MAY ser dinâmica, pelo caminho do `resolve()` já usado
  no `notify.monitor`. O que for salvo de uma lista dessas MUST ser um id estável, nunca um índice.
- **FR-004**: Uma linha com `available` falso MUST ficar apagada, focável e sem efeito, com o motivo no card,
  no mesmo visual do `needs`. Esse estado é só pro que falta na máquina da pessoa (sem bateria, sem luz de
  tela, ferramenta ausente), nunca pra uma opção que o produto ainda não fez. O `settings dump` MUST trazer essas linhas em `dimmed` e o motivo. Os textos
  ficam em inglês, em `Strings.qml`. **Emenda da 017 (junção, contradição 3 de lá):** o motivo tem dois tipos, o que falta na
  máquina e "outra ferramenta já faz" (`hypridle is handling idle time.`, `swayidle is handling idle time.`, 017 FR-054); mesmo
  visual, outro texto. No catálogo, `"otherTool": "idle"`.
- **FR-005**: O card de uma linha `sys.*` MUST mostrar só NOW. A linha DEFAULT não existe pra um valor que é
  do sistema.
- **FR-006**: `settings reset` MUST NOT mudar volume, mudo, microfone, saída nem luz de tela. Ele limpa o que
  o produto guarda (teclado e aparência). Desde a 018, também não mexe no arranjo de monitores (018 FR-037). **Emenda da
  017 (junção):** o reset volta ao padrão as seis linhas do produto da 017 (Screen off after, Lock after, Suspend after, Lock
  before suspend, Lock clock, Lock information; Suspend after volta ao valor gravado na primeira subida, 017 FR-066). Não mexe
  no sistema: Lid closed é leitura, e o modo de sono e o `logind.conf` nunca mudam.
- **FR-007**: Na subida, os valores `settings.<cat>.<opt>` de linhas que viraram reais MUST ser ignorados e
  removidos, de forma idempotente (princípio III). Um valor falso antigo nunca é aplicado ao sistema.
- **FR-008**: MUST existir `fixtures/settings-showroom.json`, cópia do catálogo de hoje. A check-003, a 008 e
  a 013 passam a usá-lo pelo domínio de fixture `settings`.
- **FR-009**: O schema de fixtures (`specs/001-yorha-base-hud/contracts/fixtures.schema.json`) MUST ganhar os
  domínios `audioDevices`, `brightness`, `monitors` e `input`. Cada provedor MUST seguir o padrão do
  `Battery.qml`: fixture primeiro, depois o módulo, e nenhum aviso no log quando o serviço falta. Com fixture
  ativo, nada é escrito no sistema. `network`, `bluetooth` e `powerProfile` só entram na onda 3.
- **FR-010**: `specs/003-settings-popup/contracts/settings.schema.json` e a validação do catálogo
  (`problemOf`) MUST aceitar as linhas `sys.*` e o `live` do `settings dump` MUST listá-las.
- **FR-011**: O contrato do provedor (FR-001, FR-003, FR-004), o do arquivo da pessoa (FR-039, FR-041) e o do
  adaptador (FR-044, FR-045) MUST estar prontos e estáveis antes das frentes 1A a 1D (princípio VI).
- **FR-012**: A 0.1.0 MUST sair com as 31 opções reais, feitas na ordem das ondas (D1). Isso inclui as ondas 2
  e 3: as 16 linhas que as ondas 0 e 1 não cobrem e a mudança de Resolution, Refresh rate e Scale. Nenhum valor
  inventado fica no catálogo do produto na release. **Emenda de 17.11:** são 29: Cursor size saiu e Language fica
  escondida até a U5b (decisões do dono); nenhuma das duas linhas está no catálogo da release.

**Onda 1A: som**

- **FR-013**: Sound › Output MUST listar as saídas do PipeWire (sem fluxos de aplicativos), pelo nome legível,
  marcar a saída padrão real e, ao escolher, trocá-la. O id é o `node.name`. O produto MUST NOT guardar essa
  escolha: quem guarda é o PipeWire (D4).
- **FR-014**: Sound › Volume MUST ler e mudar o volume da saída padrão, em passos de 2, os mesmos das teclas.
  Com mudo, a linha continua mostrando o nível.
- **FR-015**: Sound › Mute MUST ler e mudar o mudo da saída padrão. O texto da linha MUST deixar de dizer
  "every output".
- **FR-016**: Sound › Microphone MUST ler e mudar o nível da fonte padrão.
- **FR-017**: A saída, o volume, o mudo e o microfone MUST NOT ter cópia salva: ela brigaria com as teclas e com
  o `wpctl`.
- **FR-018**: Uma mudança de fora (teclas, `wpctl`, outro programa) MUST aparecer na linha em até 1 s. A
  supressão do OSD que já existe (`SettingsPage`, 008 FR-029) continua valendo.

**Onda 1B: leituras**

- **FR-019**: Power › Battery MUST mostrar o que o `Battery.qml` lê (`64%`, `87% · charging`). Sem bateria ou
  sem UPower, fica apagada com o motivo certo.
  **Emenda de 04.12 (fix-upower-dep, decisão do dono):** o `upower` entra em `system/deps` como opcional, como o
  `power-profiles-daemon`, o `networkmanager` e o `bluez`. O instalador e o `yorha update` passam a oferecê-lo na
  pergunta dos opcionais ("não" como padrão); sem ele, a linha continua apagada com "UPower is not installed." e o
  aviso de bateria crítica não aparece.
- **FR-020**: Display › Brightness MUST ler a % real, que o `Osd.qml` passa a expor, e seguir mudanças de
  fora em até 1 s. Sem luz de tela, fica apagada com o motivo.
- **FR-021**: Display › Brightness MUST escrever por `brightnessctl`, no mesmo aparelho da leitura. Sem
  `brightnessctl`, a linha mostra o valor e não muda, e o card diz por quê.
- **FR-022**: Pela linha, a luz MUST NOT descer abaixo de 5%, pra tela não apagar por um clique no slider.
- **FR-023**: Até a onda 2, Display › Resolution, Refresh rate e Scale MUST virar informação só de leitura, com os valores do
  `hyprctl monitors -j` (o `HyprlandBackend` passa a guardar `width`, `height` e `refreshRate`). Seguem o
  compositor, sem reiniciar o shell. Mostram a tela em foco, com o nome dela no card, e seguem o foco (D5).
  **Nota da 018 (junção):** sai com a 018: Display fica com Brightness, Night light e Arrange displays…; o que ela provava está na
  `check-018`. As três opções contam como reais pela aba DISPLAYS (018 FR-058).

**Onda 1C: teclado**

- **FR-024**: Keyboard › Repeat delay, Repeat rate e Caps Lock MUST ler o valor do compositor e, ao mudar,
  aplicar na hora, pelo mesmo caminho do `setKeyboardLayouts`, e salvar na pasta de estado do produto.
- **FR-025**: Enquanto a pessoa não mudar a linha, o produto MUST NOT aplicar nada nem salvar um valor do menu; só
  guarda a base da FR-039. Um valor da config que não está na lista aparece como está (`250 ms`).
- **FR-026**: A cada reload ou login, o produto MUST ler o valor do arquivo antes de reaplicar e comparar com a base
  da FR-039. Igual: reaplica o valor do menu. Diferente: a pessoa editou o arquivo, então o valor novo fica, e o valor
  salvo da linha é esquecido (D2). Um shell reiniciado na mesma sessão não compara nada (FR-039).
- **FR-027**: Caps Lock MUST mexer só na parte do Caps de `kb_options`, somando ao que a pessoa já tem. A comparação
  da FR-026 MUST usar a parte do Caps do valor do arquivo, nunca o valor somado. Uma edição em outra parte de
  `kb_options` fica valendo e não apaga a escolha do menu.
- **FR-028**: Repeat rate MUST mostrar repetições por segundo e não chegar a 0, porque 0 desliga a repetição.
  O mínimo é 5, o passo do slider.
- **FR-029**: `settings reset` MUST limpar os valores salvos do teclado sem dar reload. O da config da pessoa
  volta no próximo reload ou login, e a linha mostra sempre o valor real.
- **FR-030**: Keyboard › Shortcuts MUST abrir a lista dos atalhos do `yorha-shell.lua`, só leitura, com o
  `YORHA_MOD` em uso. Se o compositor não disser o modificador, a lista usa SUPER e avisa. A descrição da linha
  MUST dizer que são os atalhos do produto.
- **FR-031**: Num compositor que não aplica essas opções, as linhas MUST sumir (FR-045).

**Onda 1D: aparência**

- **FR-032**: Appearance › Interface scale e Top bar height MUST aplicar na hora e salvar em `shell.uiScale` e
  `shell.barHeight`, com o valor salvo vencendo o `shell.json` até a pessoa editar aquela chave (FR-041), no molde das opções da U13.
- **FR-033**: Um `uiScale` ou `barHeight` do `shell.json` válido na faixa de hoje (0,5–3,0; 28–96) e fora da
  lista do menu MUST continuar valendo e aparecer na linha. O molde da U13 descartaria esse valor; aqui não pode.
- **FR-034**: Em todos os valores, nas duas telas, a barra e os menus MUST caber e nada fica cortado.

**Regras que continuam (ondas 0 e 1)**

- **FR-035**: Nenhum som de digitação, nem como opção. As linhas usam só os sons que o SYSTEM já toca.
- **FR-036**: Toda coluna e toda lista novas (saídas, atalhos) MUST caber na área e rolar por linhas inteiras,
  também na roda do mouse, sem invadir o rodapé.
- **FR-037**: Toda linha fina nova MUST usar `Tokens.vline`.
- **FR-038**: Nenhuma ferramenta nova em `system/deps` nesta spec. Tudo que as ondas 0 e 1 usam já é dependência
  ou já é opcional, com a ressalva do UPower em Assumptions (desde 04.12, opcional: emenda no FR-019). Vale pras ondas 0 e 1: a luz noturna acrescenta o `hyprsunset`, opcional
  (`luz-noturna/spec.md`, FR-059).

**O arquivo da pessoa (todas as opções; o contrato é da onda 0, as linhas são das ondas 1C e 1D)**

- **FR-039**: A base de uma opção do compositor MUST ser o valor lido logo depois de um reload, ou na primeira subida do
  shell numa sessão nova do compositor, sempre antes de reaplicar. Ela é guardada na pasta de estado, com o id da
  sessão, mesmo pra uma linha nunca mexida. Mudar a linha não muda a base. Reiniciar o shell na mesma sessão não
  compara nem atualiza nada, e o shell reaplica o valor do menu. A escrita do próprio produto não conta como reload.
- **FR-040**: Keyboard › Layouts MUST seguir a FR-026 e a FR-039, como as outras linhas de teclado.
- **FR-041**: Todo valor salvo pelo menu com uma chave no `shell.json` MUST ter a base no valor dessa chave no arquivo da
  pessoa (ausente também é um valor), comparada na subida do shell e quando o arquivo muda. Diferente: vale o arquivo, e
  o salvo daquela chave é esquecido. Vale pra `uiScale`, `barHeight`, `reduceMotion`, `vignette`, `wallpaperMotion`,
  `barContrast`, `menuPresentation`, `sound.*`, `kbLayouts`, `updates.*` e `notifications.*`. **Emenda da 017 (junção, FR-065
  de lá):** e também `power.screenOff`, `power.lockAfter`, `power.suspendAfter`, `power.lockBeforeSuspend`, `lock.clock` e
  `lock.info`.
- **FR-042**: Com `shell.json` ilegível ou JSON inválido, ou com erro de config no compositor, o produto MUST NOT
  comparar nem esquecer nada. Um valor inválido numa chave de um arquivo legível é uma edição: o salvo é esquecido, e a
  chave cai no padrão, como hoje.
- **FR-043**: A comparação MUST olhar só o arquivo da pessoa, nunca o valor somado ao `defaults.json`. Um update MUST NOT
  esquecer um valor salvo nem mudar um arquivo da pessoa.

**O adaptador de compositor (todas as opções; o contrato é da onda 0)**

- **FR-044**: Tudo que depende do compositor (teclado, telas, cursor, atalhos, tampa e a leitura de arquivo da FR-039) MUST
  passar pelo adaptador em `shell/services/compositor/`. Nenhuma linha ou serviço chama `hyprctl` nem importa
  `Quickshell.Hyprland` fora dele. A comparação da FR-026 é igual pra todo compositor; só a leitura é do backend.
  **Nota da 018 (junção):** exceção da 018 FR-061: as garantias sem shell (a volta dos 15 s, a comparação com o arquivo e a restauração
  dos monitores, 018 FR-022, FR-036, FR-046) moram no compositor, então cada backend tem o seu lado de lá. No Hyprland é o
  `system/hypr/yorha-displays.lua`; a aba fala com ele pelo adaptador, com a capacidade `monitorSet`.
  **Nota da 017 (junção, contradição 2 de lá):** apagar e acender a embutida pela tampa também roda no lado de lá (a seção da
  tampa no `yorha-displays.lua`), sem o shell; o shell só lê o estado, pela capacidade `lidSwitch` (017 FR-070).
- **FR-045**: Uma linha que o compositor atual não consegue fazer MUST sumir nesse compositor, e o `settings dump` a lista em
  `hidden`, conforme as `capabilities` do backend. Uma categoria sem nenhuma linha some também. O estado apagado da FR-004
  fica pro que falta na máquina.
- **FR-046**: Um compositor desconhecido, ou sem backend (Niri e Mango, hoje), MUST usar o `NullBackend` e nunca ser tratado
  como Hyprland.
- **FR-068** *(T051, U89, 17.11; revisto em 03.12, U111)*: O shell é só a interface e MUST caber numa máquina com pouca
  memória. O supervisor do `yorha shell start` MUST olhar a memória privada do `qs` (`RssAnon` + `VmSwap`) a cada 2 s, junto
  do guarda do log. O limite vem da medida: perto de 250 MB de PSS parado e no máximo ~480 MB de RSS na rodada inteira
  (SC-012), então `YORHA_MEM_CAP` (padrão **1024** MB; 0 desliga a guarda de memória) é mais que o dobro do maior normal.
  - **Acima do limite, só avisa** (decisão do dono, 03.12: matar o shell pelo tamanho esconde o bug; melhor ver e
    corrigir). Uma notificação do próprio produto (`Shell memory high`: "The shell is using N MB of memory (expected
    under 1024 MB). Details in …/shell.log") e um relatório no fim do `shell.log` (`memory guard: warning at …`, com
    a memória, o horário, os contadores do `qs` em `/proc`, a memória da máquina e o `pause dump` e o `hud dump` pelo
    IPC, cada um com até 5 s e cortado em 2000 bytes). Uma vez por execução do `qs`, e de novo só a cada
    `YORHA_MEM_WARN_STEP` MB acima do último aviso (padrão 512): um vazamento mostra a subida em poucas linhas, um
    platô avisa uma vez. Nada é morto por passar do limite.
  - **Só mata quando a máquina inteira vai ficar sem memória:** `MemAvailable` abaixo de `YORHA_MEM_EMERGENCY_PCT` % do
    `MemTotal` (padrão 5; 0 nunca mata por memória), o `qs` acima do limite e o `qs` o maior consumidor de memória
    privada entre os processos da pessoa. Aí o OOM killer do kernel ia agir de qualquer jeito, talvez no jogo ou no
    navegador, ou na sessão inteira (em 06.11 um `qs` chegou a 3,4 GB em dois minutos e o OOM killer derrubou a sessão;
    a causa não se repetiu e segue desconhecida); reiniciar só o shell é o mal menor. O supervisor mata o `qs`, escreve
    o motivo no fim do `shell.log` (`memory guard: qs killed at …: memory: the machine was running out (MemAvailable …
    under 5%) and qs was the largest user of memory …`, sem cortar o log) e sobe outro, com a mesma espera crescente
    das enchentes. Pros testes, `YORHA_MEMINFO` aponta pra um `meminfo` falso.
  - O lab tem um guarda parecido no `nier-ui-run` (`NIER_LAB_MEM_CAP`), que continua matando no limite (só nas VMs) e
    antes guarda threads e pilhas em `~/nier/ui.memkill/`.

### Ondas 2 e 3: só escopo e dependência

As duas ondas entram na 0.1.0 (D1), depois da onda 1. Os requisitos delas não estão aqui: cada item terá os
seus quando chegar a vez, e cada ferramenta da onda 3 é conversada com o dono, uma por vez.

O cursor, as telas e a tampa passam pelo adaptador (FR-044). Os comandos de Niri e Mango no Serpantinum
(`~/.local/share/serpantinum/src`, AGPL; se algum código for reusado, com crédito em `CREDITS.md`) são só
referência, e ele não tem modelo de reaplicar nem de detectar edição de arquivo nesses compositores.

**Conflito pra 018:** a opção "This menu wins" da proposta vai contra a regra da D2. A 018 é que decide. **Resolvido
na 018 (D6 de lá):** vale o arquivo, como na D2; "This menu wins" não existe.

**Onda 2 (depende de outra frente):**

| Opções | Depende de |
|---|---|
| Mudar Resolution, Refresh rate e Scale | Spec 018 (aba de telas, com a confirmação que volta sozinha), que espera as decisões do dono. A proposta dela tira as três do Display |
| ~~Appearance › Cursor size~~ | Saiu (dono, 17.11) |
| ~~Appearance › Language~~ | Escondida até a fase U5b (`Strings.qml` e o catálogo por idioma, pt-BR primeiro); a 0.1.0 sai só em inglês (dono, 17.11) |

**Onda 3 (conversa com o dono, uma ferramenta por vez, nesta ordem):**

| Opções | Depende de | Tamanho |
|---|---|---|
| Power › Profile | power-profiles-daemon, opcional (decisão do dono de 06.11, opção A; feito, T054) | S |
| Power › Screen off after, Suspend after | IdleMonitor (embutido) e logind; suspender sem trancar liga com a tela de bloqueio (D-03, 017) | S–M |
| Display › Night light | hyprsunset, que ninguém tem instalado. **Adiantada pelo dono em 09.11**; requisitos em [luz-noturna/spec.md](luz-noturna/spec.md) (FR-047 a FR-067, US8); **feito** (luz-noturna, L017) | M |
| Power › Lid closed | Inibidor do logind e bind `switch:` do Hyprland; só notebook | M |
| Network › Wi-Fi, Network, Wired, VPN | NetworkManager (Networking). Pede senha na tela; a VPN só existe pelo `nmcli`. **Virou a spec 020** (15.11; VPN fora) | L |
| Bluetooth › tudo | bluez (Bluetooth); a lista de aparelhos muda em tempo real. **Virou a spec 020** (15.11) | L |
| Network › Airplane mode | Network e Bluetooth prontos. **Virou a spec 020** (real na junção, 16.11) | S |

Cada ferramenta aceita entra depois como opcional em `system/deps`, e o instalador pergunta antes de
instalar (`lib/yorha/deps.sh`). Rede e Bluetooth já estão na emenda do princípio II (D3).

### Key Entities

- **Provedor do sistema**: fonte viva de uma família de linhas (`audio`, `power`, `display`, `input`). Diz os
  valores, o valor atual, se está disponível e o motivo.
- **Linha indisponível**: linha `sys.*` com `available` falso; tem um motivo e nenhum efeito.
- **Aparelho**: item de lista dinâmica, com id estável e nome legível.
- **Catálogo do produto / catálogo de teste**: `settings-default.json` e `settings-showroom.json`.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Nas 15 opções das ondas 0 e 1, o valor mostrado é igual ao do sistema em 100% das comparações da
  check-019, ou a linha está apagada com o motivo. **Evidência:** `results.txt` da check-019.
- **SC-002**: Ao fim da onda 1, na VM sem fixture, o `settings dump` não traz `87% · charging` nem um valor de
  Display, som ou teclado que o sistema não confirma. **Evidência:** a busca feita pela check-019 no dump.
- **SC-003**: Uma mudança feita fora do menu aparece na linha em até 1 s. **Evidência:** tempo medido na check-019.
- **SC-004**: Depois de uma rodada inteira, o `settings.json` não tem volume, mudo, microfone nem luz de tela, e o
  `hyprland.lua` da VM tem o mesmo `sha256sum`. **Evidência:** `jq` e `sha256sum` na check-019.
- **SC-005**: A check-003, 004, 007, 008, 013, 014, 015 e 019 passam, em 1080 e em 1,25, com o log do QML sem WARN
  nem ERROR, cada rodada medida. **Evidência:** `results.txt`, o log e o resumo do relatório do `lab/perf`.
- **SC-006**: O dono vê o antes e o depois de cada categoria mudada do SYSTEM, no Chrome dele, e aprova.
  **Evidência:** os screenshots do lab e a aprovação.
- **SC-007**: A lista de testes de hardware (tabela de "Como cada coisa se prova") fica marcada como teste do dono,
  e nenhuma entrega da onda 1 se diz pronta nesses itens sem ele. **Evidência:** a lista na entrega da onda 1.
- **SC-008**: Antes da 0.1.0, com as ondas 2 e 3 prontas, as 31 opções são reais, e o `settings dump` do catálogo do
  produto na VM sem fixture não traz `home-5G`, `K2 Keyboard` nem outro valor inventado. Desde 17.11 são 29, e o
  dump também não traz `appearance.cursor-size` nem `appearance.language` (o `check-019`, bloco `catalog`). **Evidência:** a busca no
  dump, feita na ref da release, e o resumo do relatório do `lab/perf`.
- **SC-009**: Em todas as opções da User Story 6, um reload ou reinício sem edição mantém o valor do menu, e uma edição do
  arquivo faz valer o arquivo. **Evidência:** `results.txt` da check-019.
- **SC-010**: Fora de `shell/services/compositor/`, a busca por `hyprctl` e `Quickshell.Hyprland` não acha código, e com
  `YORHA_COMPOSITOR=none` o SYSTEM abre sem linha que dependa do compositor. **Evidência:** a busca, o `settings dump` e
  o log do QML.

- **SC-012** *(T051, U89)*: A memória do `qs` cabe no orçamento medido com o `lab/memwatch`, na VM de 4 GB, sem fixture:
  parado (primeira fase `idle`, PSS mediano) ≤ 300 MB; depois da sessão de atividade (menus, notificações, papel de
  parede, sons, bloqueio, Network, Bluetooth e DISPLAYS; última fase `rest`) ≤ 450 MB; crescimento entre as duas
  ≤ 150 MB; pico de RSS ≤ 600 MB; e um segundo bloco igual de cada atividade não soma mais que 10 MB (platô, não
  vazamento). **Evidência:** `summary.txt` e `mem.svg` do `lab/memwatch` em `central/memoria-qs/`.

## Assumptions

- A VM só tem rede por cabo, áudio (null sink) e Hyprland. Não tem Wi-Fi, Bluetooth, bateria, tampa nem luz de tela.
- Battery, quando não há bateria, fica apagada com o motivo, a regra geral da onda 0. O plano dizia "some ou apaga".
- A linha Battery continua visível, e a barra segue escondendo o BAT como hoje.
- O UPower é usado hoje pelo `Battery.qml`, mas **não está em `system/deps`**. Num notebook sem ele, a linha só diz
  que falta. Esta spec não acrescenta; a decisão fica pro plano ou pra conversa da onda 3.
  **04.12:** o dono decidiu, e o `upower` é opcional em `system/deps` (emenda no FR-019).
- Enquanto as ondas 2 e 3 não terminam, o catálogo da branch ainda tem as linhas falsas delas. Isso não sai em release
  (FR-012, SC-008).
- Volume, luz e saída mudados pelo menu são do sistema e ficam como estão se a pessoa desinstalar. O teclado volta
  ao da config no login seguinte, porque nada foi escrito na config dela.
- As chamadas `hyprctl eval`, `getoption` e os campos do `monitors -j` valem na 0.56 e na 0.57; o plano confere isso.
- O `YORHA_MOD` é uma variável do Lua e o shell não a enxerga hoje. O plano escolhe como perguntar ao compositor.
- Os backends de Niri e de Mango **não entram na 0.1.0**. É uma suposição, dita ao dono, que não objetou, e pode ser revertida.
  Até lá, a 0.1.0 só prepara o caminho (FR-044 a FR-046).
- O plano técnico pode mudar nomes de chaves; os comportamentos e as evidências desta spec, não.

## Decisões do dono (03.11)

**D1. As linhas que faltam: a 0.1.0 espera as 31.** "a gente faz a 0.1.0 com tudo isso... sem problema. o importante é
implementar na ordem dessas atividades ai." A release inclui as ondas 2 (a 018, o cursor no instalador, Language) e 3.
Não há estado intermediário de "ainda não feito" na release (FR-012, SC-008). **17.11:** o cursor saiu ("esquece o
cursor") e Language espera a U5b, porque a 0.1.0 sai só em inglês; as duas linhas não estão no catálogo.

**D2. O arquivo editado vence, em todas as opções.** "se a pessoa editou pra ficar 30 deixa 30. ela editou um arquivo né."
E depois: "vale pra todas". Um valor mudado no menu vale só enquanto o valor do arquivo não mudar. Se mudou, vale o
arquivo e o valor do menu é esquecido. Uma linha que a pessoa não mexeu fica com o valor do arquivo (FR-025 a FR-027,
FR-039 a FR-043). Limite conhecido: uma edição que grava o mesmo valor que o arquivo já tinha não é percebida. A VM
precisa provar a detecção (User Story 4, cenários 9 e 10; User Story 6). Se não provar, isso volta pro dono; a regra não
muda sozinha.

**Regra geral do dono.** "acho que é importante a gente só mexer se for a primeira vez em uma coisa nova. tipo a primeira
vez q ela instala o yorha shell algo assim. depois mantém o máximo de configs do user possivel". O produto só muda alguma
coisa na primeira vez em que ela é nova (a primeira instalação, por exemplo). Depois, mantém o máximo possível da config
da pessoa, e um update nunca passa por cima dela. Esta spec não cria nenhum comportamento de primeira instalação: as
linhas da onda 1 que a pessoa não mexeu continuam com o valor do arquivo.

**D3. "Hardware" quer dizer drivers e firmware.** O produto pode ler e mudar, em tempo de execução, o que o sistema já
oferece (som, luz de tela, teclado, rede, Bluetooth), sem instalar driver nem editar arquivo do sistema. A constituição
2.2.0 diz isso nesta branch. A pergunta da 018, sobre quem vence nas regras de monitor, continua aberta lá.

**D4. Sound › Output não é guardado pelo produto.** O PipeWire guarda a saída padrão (FR-013, FR-017). A VM confere
reiniciando; se a saída não ficar, a decisão volta pro dono (User Story 2, cenário 8).

**D5. Display mostra a tela em foco**, com o nome dela no card, e segue o foco (FR-023). **Nota da 018 (junção):** sai com a 018:
Display fica com Brightness, Night light e Arrange displays…; o que ela provava está na `check-018`.

**D6. Outros compositores.** "algumas dessas configs vão precisar suportar mango e niri". Tudo que depende do compositor
passa pelo adaptador. Uma linha que o compositor não faz some, e um compositor desconhecido nunca é tratado como Hyprland
(FR-044 a FR-046).

**D7. Os quatro requisitos que vieram da spec foram aprovados:** FR-006 (`settings reset` não mexe no sistema), FR-007 (os
valores falsos antigos são removidos na subida), FR-022 (luz de tela com mínimo de 5%) e FR-028 (Repeat rate com mínimo de 5).
