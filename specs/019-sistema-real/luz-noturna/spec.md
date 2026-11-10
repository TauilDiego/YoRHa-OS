# Acréscimo à 019: Display › Night light de verdade

**Branch**: `019-luz-noturna` (sai da `main` 969e1c4) | **Criado**: 2026-11-09 | **Spec mãe**: [../spec.md](../spec.md)

**Status**: rascunho, esperando o dono (princípio V). Revisão em artifact, com no máximo 3 perguntas.

**Por que um acréscimo, e não uma spec nova:** a 019 diz que cada item da etapa 3 "terá os seus [requisitos] quando chegar a
vez", e que cada um usa o contrato dela sem mudar: provedor novo em `SysProviders`, capacidade nova no adaptador
(`../plan.md`, "Etapas 2 e 3"). Os requisitos continuam a numeração da 019 (FR-047 em diante) e as histórias, a US8.

**Ordem da etapa 3:** a spec mãe põe Night light depois de Power › Profile e de Screen off/Suspend. Em 09.11 o dono pediu
pra planejar a luz noturna agora. Screen off e Suspend foram pra spec 017 (06.11); Power › Profile continua com valor
inventado e vem depois, na conversa dele.

**Input** (dono, 09.11): "eu quero que todas essas opções estejam no menu, se o usuário quiser definir um horário é pra
poder, se não deixa quieto." Os três jeitos ficam no menu: ligar e desligar na mão, num horário que a pessoa escolhe, ou do
pôr do sol ao nascer do sol. De fábrica, desligada.

## As linhas

O bloco `display` do catálogo do produto, depois da 018, fica com Brightness, as quatro linhas abaixo e Arrange displays….

| Linha | Tipo | Valores | De fábrica | Quando fica apagada |
|---|---|---|---|---|
| Night light | choice | Off, On, Scheduled, Sunset to sunrise | Off | Sem hyprsunset, ou com outra ferramenta de cor rodando |
| Starts at | choice | 00:00 a 23:30, de meia em meia hora | 20:00 | Como Night light; e fora de Scheduled |
| Ends at | choice | 00:00 a 23:30, de meia em meia hora | 06:00 | Como Night light; e fora de Scheduled |
| Warmth | choice | Low, Medium, High, Max | Medium | Como Night light |

O card de Night light mostra, antes de NOW, o estado de agora e a próxima troca (`Warm until 06:00`, `Neutral until 20:00`).
Em Sunset to sunrise mostra também o pôr e o nascer do sol de hoje e o lugar de onde vieram (`Fortaleza, from the time zone`).
Nenhuma linha a mais pra isso.

## Perguntas ao dono

Respostas do dono em 09.11:

1. **Warmth em 4 passos** (Low 5000 K, Medium 4000 K, High 3400 K, Max 2800 K; de fábrica Medium): **aprovado** (09.11).
2. **A tela volta ao normal por 1 a 2 s quando o shell reinicia de noite** (Edge Case "Shell reiniciado ou caído"): o dono não
   acompanhou de todo e pediu pra decidir depois (09.11). Fica o jeito simples: o hyprsunset é processo filho do shell, sai
   junto com ele, e o shell novo sobe outro. **Pergunta aberta: decidir depois do uso real.**
3. **O lugar vem só do fuso** (`zone1970.tab` + NOAA), sem escolher cidade por enquanto: **aprovado** (09.11).

## User Scenarios & Testing

### Como se prova

| O quê | Como se prova | Teste do dono, depois de instalar |
|---|---|---|
| Modos, horários, sol, linhas apagadas, o que fica salvo | **Só por fixture** (`nightLight` e `clock`) e `settings dump` | Olhar a tela de noite |
| hyprsunset de verdade: sobe, muda, para, reload, tela nova, salto do relógio | **De verdade na VM**, com o hyprsunset instalado, pelo `hyprctl hyprsunset temperature` | As duas telas esquentam (NVIDIA, eDP-1 e DP-2) |
| A cor na tela | **Não se prova na VM**: a matriz de cor (CTM) é aplicada depois da imagem, e o screenshot não a mostra | Ver com os olhos, nas duas telas |

### User Story 8 - Luz noturna (Priority: P2)

Quem usa o computador de noite deixa a tela mais quente, na hora, num horário dela ou do pôr ao nascer do sol. Quem não quer
nada não precisa mexer: de fábrica fica desligada, e nada é instalado sem perguntar.

**Why this priority**: É uma das 31 opções que a 0.1.0 espera (D1, FR-012).

**Independent Test**: Na VM, com o catálogo do produto, fixture `clock` e `nightLight`, trocar o modo e o horário e ler o
`settings dump`; sem fixture, com o hyprsunset instalado, conferir `hyprctl hyprsunset temperature`.

**Acceptance Scenarios**:

1. **Given** uma instalação nova, **When** Display abre, **Then** Night light diz Off, Starts at e Ends at estão apagadas
   com "Choose Scheduled in Night light first.", e nenhum hyprsunset roda. **Evidência:** `settings dump`, `pgrep -x hyprsunset`.
2. **Given** Night light em Off, **When** a pessoa escolhe On, **Then** a tela esquenta na hora com a Warmth escolhida e
   continua quente depois de reiniciar o shell e depois de um login novo. **Evidência:** `hyprctl hyprsunset temperature`
   (4000), `jq` no `settings.json`.
3. **Given** On, **When** a pessoa escolhe Off, **Then** o hyprsunset do produto para e a tela volta ao normal.
   **Evidência:** `pgrep`, e o `identity` do Hyprland (a matriz volta quando o cliente sai).
4. **Given** Scheduled de 20:00 a 06:00 e o relógio em 19:59, **When** passa das 20:00, **Then** a tela esquenta em até
   1 minuto; **When** passa das 06:00, **Then** volta ao normal em até 1 minuto. **Evidência:** `settings dump` com o fixture
   `clock`; na VM de verdade, `date -s` e `hyprctl hyprsunset temperature`.
5. **Given** Scheduled, **When** a pessoa muda Starts at pra uma hora que já passou e Ends at pra uma que não chegou,
   **Then** a tela esquenta na hora, sem esperar a próxima troca. **Evidência:** `settings dump`.
6. **Given** Sunset to sunrise com o fuso `America/Fortaleza` e o fixture `clock` em 2026-11-09, **When** o card abre,
   **Then** diz pôr do sol 17:26 e nascer 05:10 (até 1 minuto de diferença da tabela de referência da NOAA) e o lugar
   `Fortaleza, from the time zone`, e a tela fica quente das 17:26 às 05:10. **Evidência:** `settings dump`, `card.meta`.
7. **Given** Warmth em Medium com a luz acesa, **When** a pessoa escolhe High, **Then** a tela muda na hora, sem apagar e
   acender. **Evidência:** `hyprctl hyprsunset temperature` (3400), o PID do hyprsunset igual antes e depois.
8. **Given** o hyprsunset não instalado, **When** Display abre, **Then** as quatro linhas ficam apagadas com
   "hyprsunset is not installed." **Evidência:** screenshot, `dimmed` e `reasons`.
9. **Given** um hyprsunset, wlsunset, gammastep ou wl-gammarelay-rs da pessoa rodando, **When** Display abre, **Then** as
   quatro linhas ficam apagadas, o motivo diz qual, e o produto não sobe um hyprsunset dele. **Evidência:** `reasons`, `pgrep`.
10. **Given** a luz acesa, **When** roda `settings reset`, **Then** Night light volta pra Off, as outras pros valores de
    fábrica, e a tela volta ao normal. **Evidência:** `jq` no `settings.json`, `pgrep`.
11. **Given** `YORHA_COMPOSITOR=none`, **When** Display abre, **Then** as quatro linhas não aparecem e o `settings dump` as
    lista em `hidden`. **Evidência:** `settings dump`.
12. **Given** a luz acesa pelo horário, **When** o relógio pula por cima do fim do horário (como depois de uma suspensão),
    **Then** em até 1 minuto a tela fica como o horário manda. **Evidência:** `date -s` na VM, `pgrep`, `settings dump`.

### Edge Cases

- **Horário que passa da meia-noite** (20:00 a 06:00): vale de um dia pro outro. **Horário no mesmo dia** (13:00 a 15:00):
  vale dentro dele.
- **Starts at igual a Ends at:** a luz nunca acende nesse modo, e o card diz `Starts and ends at the same time.`
- **Fuso sem lugar** (`UTC`, `Etc/GMT+3`, um nome que não está no `zone.tab` nem no `zone1970.tab`, ou os arquivos ausentes): Sunset to sunrise
  usa o horário de Starts at e Ends at, e o card diz `No place for this time zone. Using 20:00 to 06:00.`
- **Dia sem pôr ou sem nascer do sol** (perto dos polos): no dia polar a luz fica apagada, na noite polar fica acesa, e o
  card diz qual dos dois.
- **Fuso trocado com a sessão aberta:** vale em até 1 hora, ou ao abrir Display.
- **Horário de verão:** as contas usam a hora local do dia, então a troca de horário não atrasa nem adianta a luz.
- **A pessoa sobe o próprio hyprsunset depois do produto** (um `exec-once` que demora): em até 1 minuto o produto para o dele
  e as linhas ficam apagadas com o motivo. A tela fica com a ferramenta da pessoa.
- **O hyprsunset do produto caiu** (bloqueado, erro): o produto tenta de novo até 3 vezes; depois, o card de Night light diz
  `Night light could not start: <motivo>.` até a pessoa mudar o modo, e o modo salvo não muda.
- **Shell reiniciado ou caído:** o hyprsunset do produto sai junto e a tela volta ao normal por um instante, até o shell novo
  acender de novo (1 a 2 s). Um hyprsunset do produto que ficou órfão (shell morto à força) é reconhecido pelo arquivo de PID e
  parado antes de subir outro, e nunca conta como da pessoa.
- **`hyprctl reload`:** o produto manda a temperatura de novo, sem reiniciar o hyprsunset.
- **Tela nova ligada com a luz acesa:** fica quente também. **Tela espelhada (018):** fica sem a cor quente; é um limite do
  hyprsunset (issue #85 dele) e vai pro card de Night light quando houver espelho.
- **`~/.config/hypr/hyprsunset.conf` da pessoa:** o hyprsunset do produto não lê esse arquivo. Se a pessoa roda o dela, vale o
  dela (cenário 9).
- **Screenshots e gravações** saem sem a cor quente: a matriz é aplicada depois da imagem. É assim em todo Hyprland.
- **Menu aberto na hora da troca:** o card atualiza o estado e a próxima troca.

## Requirements

### Functional Requirements

**O que a pessoa escolhe**

- **FR-047**: Display MUST ter as linhas Night light, Starts at, Ends at e Warmth da tabela "As linhas", ligadas a
  `sys.night.mode`, `sys.night.start`, `sys.night.end` e `sys.night.warmth`. A linha falsa (toggle) sai do catálogo do
  produto; a do `settings-showroom.json` fica, porque a `check-003` testa a mecânica nela.
- **FR-048**: De fábrica, Night light MUST ser Off, Starts at 20:00, Ends at 06:00 e Warmth Medium. Nada é salvo nem aplicado
  enquanto a pessoa não mudar uma linha (FR-025 da 019, regra geral do dono).
- **FR-049**: Warmth MUST ter 4 passos: Low 5000 K, Medium 4000 K, High 3400 K, Max 2800 K. O card mostra os kelvins.
- **FR-050**: Starts at e Ends at MUST ficar apagadas, focáveis e sem efeito, com "Choose Scheduled in Night light first.",
  quando o modo não é Scheduled. É o `needs` da 003, estendido pra "esta escolha tem este valor" (`"needs": "night=schedule"`).
- **FR-051**: O que a pessoa escolhe MUST ficar em `$XDG_STATE_HOME/yorha-shell/settings.json`, nas chaves `night.mode`,
  `night.start`, `night.end`, `night.warmth`, com ids estáveis (FR-003). Nenhum arquivo da pessoa é escrito, e nenhum
  `hyprsunset.conf` é criado (princípio II).
- **FR-052**: `settings reset` MUST limpar as quatro chaves: a luz volta pra Off e a tela, ao normal. (A FR-006 da 019 fala do
  que é do sistema; isto é do produto, como o teclado.)
- **FR-053**: O valor que a linha falsa salvava (`settings.display.night`) MUST entrar na lista `retired` e sumir na subida,
  sem nunca ser aplicado (FR-007).

**Quando a tela fica quente**

- **FR-054**: On: quente sempre, até a pessoa escolher outro modo, inclusive depois de reiniciar o shell e de um login novo.
  Off: nunca. Scheduled: das Starts at às Ends at, passando da meia-noite quando Ends at vem antes. Sunset to sunrise: do pôr
  do sol de hoje ao nascer de amanhã, e da meia-noite ao nascer de hoje.
- **FR-055**: O estado MUST ser uma conta do relógio de agora, feita de novo a cada minuto e a cada mudança de linha. Não há
  evento agendado pra perder: uma troca que passou com a máquina suspensa, ou um relógio acertado, vale em até 1 minuto.
- **FR-056**: Um salto do relógio de mais de 90 s entre duas contas (o sinal de que a máquina acordou) MUST mandar a
  temperatura de novo ao hyprsunset, mesmo sem mudança de estado.
- **FR-057**: O pôr e o nascer do sol MUST ser calculados no shell, sem rede e sem perguntar nada, pelas equações da NOAA
  (zênite 90,833°; as da planilha da NOAA, não a série de Fourier do `solareqns.PDF`, emenda de 09.11 pela L004), com as
  coordenadas da cidade do fuso no `/usr/share/zoneinfo/zone.tab` e, se não estiver lá, no `zone1970.tab` (emenda de 09.11 pela
  L003: o `zone1970.tab` não tem Oslo, Estocolmo nem Longyearbyen). O fuso vem de
  `$TZ` (se for um nome de zona) ou do `timedatectl show -p Timezone --value`, lido na subida, a cada hora e ao abrir Display.
- **FR-058**: Os casos sem lugar e sem pôr ou nascer do sol MUST seguir os Edge Cases, com o motivo no card.

**A ferramenta**

- **FR-059**: `system/deps` MUST ganhar `hyprsunset optional night light (Display › Night light)`. O instalador pergunta
  antes de instalar, como pras outras opcionais. (Emenda à FR-038 da 019, que vale pras etapas 0 e 1.)
- **FR-060**: Sem `hyprsunset` no `PATH`, as quatro linhas MUST ficar apagadas com "hyprsunset is not installed." (FR-004).
- **FR-061**: Com um `hyprsunset` que não é do produto, ou `wlsunset`, `gammastep`, `wl-gammarelay-rs` rodando, as quatro
  linhas MUST ficar apagadas com "<nome> is running and sets the screen colors. Night light here stays off while it runs.", e
  o produto MUST NOT subir nem manter um hyprsunset dele. A conferência é feita na subida, ao abrir Display, antes de subir o
  hyprsunset, e a cada minuto enquanto a luz do produto está acesa.
- **FR-062**: O produto MUST subir o próprio hyprsunset só quando a tela deve ficar quente, como processo filho do shell, sem
  ler a config da pessoa, e pará-lo quando deve voltar ao normal. Uma mudança de Warmth com ele no ar MUST ir pelo IPC dele,
  sem reiniciar.
- **FR-063**: Depois de um `configreloaded` e de uma tela nova, com a luz acesa, o produto MUST mandar a temperatura de novo.
- **FR-064**: Uma falha do hyprsunset MUST seguir o Edge Case "caiu": até 3 tentativas, depois o motivo no card. A linha
  continua mostrando o modo salvo.

**Onde mora (FR-044 a FR-046 da 019)**

- **FR-065**: Subir, falar e parar o hyprsunset MUST passar pelo adaptador, com a capacidade nova `nightLight` (Hyprland sim,
  `none` não). As linhas têm `requires: "nightLight"` e somem onde o compositor não tem (FR-045). O horário, o sol e o que a
  pessoa escolhe ficam no provedor `night`, igual pra todo compositor.
- **FR-066**: Com fixture ativo, nada MUST ser lido nem escrito no sistema: nem processo, nem `hyprctl` (FR-009). O
  `settings dump` MUST trazer `night` com o modo, a temperatura pedida, o estado, a próxima troca, o pôr e o nascer do sol e
  o lugar.
- **FR-067**: Textos em inglês, em `Strings.qml`; linhas finas com `Tokens.vline`; as listas de 48 horários cabem e rolam por
  linhas inteiras (FR-036, FR-037). Nenhum som novo (FR-035).

### Key Entities

- **Escolha da luz noturna**: modo, início, fim, calor; quatro chaves salvas, de fábrica Off, 20:00, 06:00, Medium.
- **Lugar**: cidade, latitude e longitude da linha do fuso no `zone.tab` (ou no `zone1970.tab`); pode faltar.
- **Estado de agora**: quente ou normal, a temperatura e a próxima troca, a partir da escolha, do lugar e do relógio.

## Success Criteria

- **SC-011**: Em todos os cenários da US8 com fixture, o `settings dump` diz o estado esperado em 100% das comparações da
  `check-019`, bloco `night`. **Evidência:** `results.txt`.
- **SC-012**: O pôr e o nascer do sol do shell batem com a tabela de referência (12 fusos, 4 datas, incluindo um polar) com
  no máximo 1 minuto de diferença. **Evidência:** `results.txt`.
- **SC-013**: Na VM com o hyprsunset de verdade, uma troca de modo vira a temperatura certa no `hyprctl hyprsunset temperature`
  em até 1 s, e uma troca de horário em até 1 minuto. **Evidência:** tempos no `results.txt`.
- **SC-014**: Depois de uma rodada inteira, o `hyprland.lua` da VM tem o mesmo `sha256sum`, e não existe
  `~/.config/hypr/hyprsunset.conf` que o produto tenha criado. **Evidência:** `sha256sum`, `ls`.
- **SC-015**: O dono, na máquina dele, vê as duas telas quentes em On e em Scheduled, e marca a lista "Teste do dono" do plano.
  **Evidência:** a lista marcada.

## Assumptions

- O lugar vem do fuso, não de onde a pessoa está. Num fuso grande, o pôr do sol pode errar de alguns minutos a mais de meia
  hora. No fuso do dono (`America/Fortaleza`, que cobre MA, PI, CE, RN e PB, com o dia de ~12 h o ano todo), o erro é de
  0 em Fortaleza e de até ~25 min nas pontas (São Luís +22, Teresina +19, João Pessoa −10, em 09.11). Um lugar escolhido
  na mão (cidade ou coordenadas) fica pra depois, se o dono pedir.
- A transição entre normal e quente é a do Hyprland: com `render:ctm_animation` em auto, há um esmaecimento curto onde o driver
  deixa (na NVIDIA a partir da 575). O produto não faz o próprio.
- Não existe "desligar só por hoje" em Scheduled ou Sunset to sunrise: quem quer apagar escolhe Off. Fica pra depois, se o dono
  pedir.
- A barra e o menu de pausa não ganham indicador da luz noturna.
- Os backends de Niri e Mango ficam pra depois (como na 019): lá as linhas somem.
