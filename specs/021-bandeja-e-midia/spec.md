# Feature Specification: Barra nova: estado em ícones, janelinhas, bandeja com gaveta e clima

**Feature Branch**: `021-bandeja-e-midia` (sai da `main`, commit b6e101b)

**Created**: 01.12.2026 · **Reescrita**: 03.12.2026

**Status**: Aprovada pelo dono em 03.12.2026 (ajustes depois do uso no dia a dia). Código só depois da 0.1.0.

**Input**: plano dado ao dono em 01.12: depois da 0.1.0, a primeira feature é "bandeja + mídia na barra". No
mesmo dia, o dono pediu o layout novo: "esquerda fica os workspaces, no meio fica hora e clima, e na direita
ficam os icones e bandeja". Em 02.12, ele tirou da barra o uso do sistema ("isso era útil mais pra quando
estávamos testando") e pediu, no lugar, ícones de estado com "pequenas janelas com a mesma animação do menu
só que sem o fundo escuro". No mesmo dia, respondeu às perguntas da versão anterior: ícones em tinta, música
como widget que se adiciona e remove, o que não cabe atrás de uma setinha que expande (como no Omarchy) e
teclas de mídia na config da pessoa. O protótipo "Spec 021 barra nova" (02.12) mostra a proposta viva. O
roteiro da migração (03.11) já apontava a falta de bandeja, música e clima. As ideias CS-13 (bandeja), CS-16
(tocando agora) e CS-24 (painel de mídia), da pesquisa de concorrentes de 03.11, seguem como ponto de
partida. Em 03.12 (e), olhando a página de aprovação, o dono tirou desta spec a música, o sistema de widgets
e o widget STATUS (vão para uma futura spec dos widgets, ainda sem número; ver "Vai para a spec dos widgets
(futura)", no fim) e tirou o LOG da barra. O nome da branch ficou `021-bandeja-e-midia`.

## O que mudou nesta versão

| Data | O que |
|---|---|
| 01.12 | Primeira versão: relógio e clima no centro, bandeja e mídia à direita, clima pelo Open-Meteo. Revisão do coordenador: leituras compactas quando a direita aperta. Armadilhas da pesquisa de campo viram requisitos e testes. |
| 02.12 | Decisões do dono: sem medidores de uso na barra; ícones de estado com janelinhas (animação do menu, sem escurecer); ícones em tinta; música é widget; gaveta com setinha no lugar do `+N`; teclas de mídia na config da pessoa. |
| 03.12 | Esta reescrita. **Saem:** as leituras CPU/RAM/VOL/BAT, as leituras compactas, o `+N` e sua lista, a lista Hidden icons, a pergunta 4 antiga (o que cede primeiro) e as perguntas 2, 3 e 5 antigas (respondidas). **Entram:** ícones de estado (US6), a janelinha como peça comum (seção "A janelinha", FR-016 a FR-024), a gaveta da bandeja e a janelinha TRAY (US3), widgets Bar/Drawer/Off, as janelinhas SOUND, NETWORK, BLUETOOTH e POWER (US7) e DATE, LOG e UPDATE (US9). **Ficam:** relógio e clima fixos no meio; bandeja com o menu do app; play/pause com texto que rola; clima pelo Open-Meteo; painel da mídia (agora a janelinha MEDIA); cartão de previsão (agora dentro da DATE); a categoria Top bar; as armadilhas de 01.12. Os FR foram renumerados (tabela em Clarifications). |
| 03.12 (b) | As janelinhas de estado (SOUND, NETWORK, BLUETOOTH e POWER, a US7) vão para a spec 023, com os FR-063 a FR-067, a armadilha do pareamento, a parte das listas de redes e aparelhos da SC-008 e os casos de borda só delas. Os IDs ficam como lacunas ("movido para a 023"), sem renumerar. A pergunta 3 saiu (respondida: 023). **Ficam aqui:** a janelinha como peça comum (FR-016 a FR-024), os ícones de estado (US6), que até a 023 existir abrem a categoria no SYSTEM, e as janelinhas TRAY, MEDIA, DATE, LOG e UPDATE. |
| 03.12 (c) | Resposta do dono à pergunta 2 (CPU e RAM). **Saem:** a opção Meters, as barrinhas de uso na barra e o cartão STATUS dentro do menu; a pergunta 2. **Entram:** o widget STATUS (um ícone de tinta, sem números na barra, padrão Off) e a janelinha STATUS, com CPU, RAM, GPU (quando der pra ler, uma linha por placa) e disco, lidos só enquanto ela está aberta (US11, FR-075 a FR-083, SC-016 a SC-019). O FR-008 deixa de ter [NEEDS CLARIFICATION] e aponta pra eles. |
| 03.12 (d) | Resposta do dono à pergunta 1 (localização do clima): "b, como o Serpantinum". **Saem:** a pergunta 1 e o [NEEDS CLARIFICATION] da FR-059; o `ipinfo.io` como serviço único. **Entram:** SYSTEM › Top bar › Location: Automatic (padrão) / City. Automatic acha a cidade pelo IP uma vez por partida, numa cadeia de serviços só HTTPS e sem chave (proposta: `ipapi.co`, depois `ipwho.is`), e guarda o último local achado pra quando todos falharem (FR-059 reescrito, FR-084 novo); a linha diz que o IP vai a um serviço de localização, e o README e o `CREDITS.md` listam os serviços (FR-058); o `ipgeo-fake` no lab; os cenários de Automatic na US5; a SC-006 ampliada e a SC-020 nova. **Ficam:** City com a busca do Open-Meteo (escolher uma cidade passa pra City, e daí nenhum pedido de IP sai); quem escolheu City nunca volta sozinho pra Automatic. A spec fica sem perguntas bloqueantes. |
| 03.12 (e) | Decisões do dono olhando a página de aprovação. **Saem, removidos pelo dono:** o contador `LOG N` (e o `DND N`) da barra e a janelinha LOG (FR-061, cenário 3 da US9); o LOG continua na aba LOG do menu. **Saem, para a futura spec dos widgets:** a música (US4, US8, FR-042 a FR-048, SC-005, o `mpris-fake`, o domínio `media`, as armadilhas e os casos de borda da mídia), o sistema de widgets Bar / Drawer / Off (FR-041, cenários 2 e 3 da US10) e o widget STATUS com a janelinha de monitoramento (US11, FR-075 a FR-083, SC-016 a SC-019, o domínio `usage`). O texto completo de tudo isso está em `para-spec-widgets.md`, nesta pasta, e o resumo em "Vai para a spec dos widgets (futura)". Os IDs ficam como lacunas, sem renumerar. **Confirmado:** clicar na setinha da gaveta (esquerdo ou direito) abre a TRAY (FR-038). **Refeitos:** o desenho e a ordem da direita (UPDATE, bandeja, ícones de estado), a tabela "O espaço" (direita cheia de 652 px para 356 px em 1920), a categoria Top bar, o título da spec, Itens em aberto e Perguntas (nenhuma pergunta nem item a confirmar do dono). |

## Contexto

**A barra de hoje** (`shell/hud/Hud.qml`), da esquerda pra direita: as abas das áreas, o título da janela no
centro, e à direita CPU, RAM, VOL e BAT, o selo UPDATE, o contador LOG, a data e a hora. Tudo é medido em px
de jogo vezes `s` (a regra do tamanho de jogo: a aba de 47 px do jogo cabe nos 33 px da barra de 68, então
`s` ≈ 0,70 em 100%). Linhas finas usam `Tokens.vline` (sempre um número inteiro de pixels físicos). Quando
tudo não cabe na largura, a barra encolhe inteira (`widthFit`), como último recurso.

**A barra nova:**

```
| [01][02][03][04][05]  Título da janela…   |  2026.12.03 13:37:00  ☁ 23°C  |  ■ UPDATE 0.0.13  ◂[■][■]  US  ≋  ᛒ  ◁)  ▭ 87 |
  esquerda: abas e título                     centro: fixo no meio da TELA     direita: UPDATE (só com versão nova), bandeja (seta + fixados), ícones de estado no canto
```

- **Esquerda:** as abas das áreas e, logo depois, o título da janela, alinhado à esquerda. O título é o
  primeiro a encolher e se desliga em SYSTEM › Top bar › Window title.
- **Centro:** a data e a hora (o relógio de hoje, `yyyy.MM.dd HH:mm:ss`) e o clima. O bloco fica no meio da
  tela, não entre os vizinhos, e nunca se move nem é coberto.
- **Direita, nesta ordem:** UPDATE (só com versão nova), a bandeja (a setinha da gaveta e os ícones
  fixados) e, no canto, os ícones de estado: layout do teclado (só com mais de um), rede, Bluetooth, som e
  bateria (com o número).
- **Sem LOG na barra** (decisão do dono, 03.12 (e): "o log ali some viu. muito feio. pode remover."): nem o
  contador `LOG N` nem o `DND N`. O LOG continua na aba LOG do menu (text log, specs 008 e 013).
- **Sem medidores de uso.** CPU e RAM saem da barra. Volume e bateria deixam de ser barrinhas e viram
  ícones de estado. O uso do sistema não volta à barra nesta spec: um widget STATUS com janelinha de
  monitoramento fica para a futura spec dos widgets.
- **Sem música nesta spec.** O widget de música (play/pause, texto que rola, a janelinha MEDIA) também vai
  para a futura spec dos widgets.

### O espaço

Medido no lab em 06.12 (sondagem G, `sondagem.md`; `hud dump` e as peças desenhadas com o `Label` do produto na escala da barra,
perfis 1080 e hidpi, 5 áreas, `s` = 0,7021, Interface scale 100%), em px lógicos: aba 67 + 7 de vão; as 5 abas ocupam 379 px
desde a margem; data + hora 244 px; vão entre blocos 18 px (26 de jogo); margem 10 px; o clima 93 px (glifo 17 + 6 + a caixa de
`−88°C`, 70); cada ícone (bandeja ou estado) 17 px + 6 de vão (23); a setinha 8 px; o número da bateria numa caixa de `100`, 29 px;
o layout do teclado `US` 21 px; o UPDATE `0.0.13` 124 px.

O bloco do centro tem 355 px (244 + 18 + 93). Cada metade é o que sobra entre ele e a borda, menos o vão e a margem. A
direita "cheia" abaixo tem UPDATE, setinha com 2 fixados e os 5 itens de estado (com o layout do teclado):
124 + 54 + 145 + 2 vãos de 18 = **359 px**. Sem versão nova (o caso comum), o UPDATE não existe e a direita
cai pra 217 px (54 + 145 + 1 vão).

| Tela (lógica) | Cada metade | Título (esquerda, 5 abas) | Direita cheia, gaveta fechada | Ícones de gaveta que cabem abertos | sem o UPDATE |
|---|---|---|---|---|---|
| 1366×768, escala 1 | 477 px | 80 px | 359 px, sobra 118 | 5 | 11 |
| 1920×1080, escala 1 | 754 px | 357 px | 359 px, sobra 395 | 17 | 23 |
| 2048 lógicos (2560×1600 em 1,25, perfil hidpi) | 818 px | 421 px | sobra 459 | 19 | 26 |
| 2560×1440, escala 1 | 1074 px | 677 px | sobra 715 | 31 | 37 |

(Ícones que cabem = a sobra dividida por 23 px, arredondada pra baixo.)

**O que isso diz:** antes da rodada (e), a direita cheia de 1920 era 652 px: a música no máximo (205) e o
LOG (55), com os vãos deles, ocupavam 296 px, e com a gaveta aberta só 4 ícones cabiam sem encolher o texto
da música. Sem música, sem LOG e sem o widget STATUS (que, ligado, somaria 23 px), sobram 395 px em 1920:
a gaveta abre com 17 ícones à vista, mais que os 12 dos testes, e nada precisa encolher em 1920, 2048 ou
2560. As leituras compactas, o `+N` e o encolher da música deixam de ser necessários. O aperto só aparece
em tela estreita (1366, ou Interface scale 125% em 1920), e aí a gaveta mostra só os ícones que cabem
(FR-005). Uma tela de 1920×1080 em escala 1 é caso real do dono, ao lado de um notebook de 2048 lógicos.

### O que o Quickshell 0.3.2 oferece

Lido nos `.qmltypes`, sem rodar nada.

- `Quickshell.Services.SystemTray`: `SystemTray.items`, e por item `id`, `title`, `status` (Passive, Active,
  NeedsAttention), `category`, `icon`, `tooltipTitle`, `tooltipDescription`, `hasMenu`, `menu`, `onlyMenu`;
  as ações `activate()`, `secondaryActivate()`, `scroll(delta, horizontal)` e `display(janela, x, y)` (o
  menu nativo do Qt). O menu do app chega como dados por `QsMenuOpener` (`text`, `icon`, `isSeparator`,
  `enabled`, `buttonType`, `checkState`, `hasChildren`, `triggered()`), o que permite desenhar o menu no
  estilo do jogo. Se nenhum outro programa for o "vigia" da bandeja (StatusNotifierWatcher), o Quickshell
  assume esse papel.
- Estado (som, rede, Bluetooth, energia, layout do teclado): já chega pelos serviços que a 019 criou pras
  categorias Sound, Network, Bluetooth e Power do SYSTEM. Os ícones leem desses mesmos serviços (e, na
  spec 023, as janelinhas de estado); nada novo é lido do sistema.
- Clima: o Quickshell não tem serviço. Vem do Open-Meteo por HTTPS (ver "O clima").
- O que o Quickshell oferece pra mídia (`Quickshell.Services.Mpris`) e o que dá pra ler do uso do sistema
  foram com a música e o STATUS para o arquivo de apoio `para-spec-widgets.md`.

### A janelinha

Tudo que pendura da barra é a mesma peça: o cartão dos menus do jogo, colado embaixo do que foi clicado.

- **Aparência:** faixa de tinta no topo (49 px de jogo) com o quadradinho claro e o título em caixa alta; à
  direita da faixa, o valor que resume (`64%`, o nome da rede); corpo no tom do cartão; sombra dura
  (deslocada, sem desfoque); as linhas são as do SYSTEM (quadrado, rótulo, valor à direita; a selecionada
  vira faixa de tinta com a pipa); rodapé com uma régua fina e o atalho pra categoria (`SYSTEM › Sound ▸`).
  O menu de um app da bandeja usa o mesmo cartão sem a faixa de título (a janela de escolha da 013).
- **Sem escurecer:** o que está atrás fica como está. O contraste vem da faixa de tinta e da sombra dura.
- **Abrir** (nenhuma aberta), com os tempos do menu (`Tokens.motion`): a placa do ícone e a haste até a
  régua (160 ms); a **grade** (100 ms, as arestas dos triângulos com as cópias vermelha e ciano, recortadas
  no retângulo da janelinha); os **triângulos** (300 ms, cada célula vira papel num instante sorteado, 30%
  passando por um quadro escuro de 33 ms); a **montagem** (título digitando, valor da faixa, régua, linhas
  em cascata, rodapé, pipa por último). Os controles respondem assim que os triângulos terminam (≈ 0,4 s).
- **Fechar** (Esc, clique fora, clique no mesmo ícone): os triângulos levam a janelinha em 230 ms e a haste
  sobe em 120 ms.
- **Trocar** (outra já aberta: clique noutro ícone, ou Tab / Shift+Tab): é a troca de aba do menu, sem
  triângulos. O conteúdo sai em 133 ms, fica vazio 67 ms, a moldura desliza e muda de tamanho até o outro
  ícone em 150 ms (OutCubic), e o conteúdo novo entra em cascata.
- **O que os outros fazem** (pesquisa de 02.12, lendo o código): Omarchy 4, Caelestia e Serpantinum abrem um
  painel pequeno por ícone, sem escurecer, uma por vez; Omarchy e Serpantinum transformam um no outro ao
  trocar. Noctalia 5 e Dux usam um painel único com abas; end-4, uma barra lateral. Os outros abrem com fade
  e escala em ≈ 0,18 s; a nossa leva ≈ 0,4 s até o papel, de propósito, e o Reduce motion abre na hora.

### O clima

- **Fonte:** Open-Meteo, grátis e sem chave. Previsão em `api.open-meteo.com` (`/v1/forecast`, com
  `current=temperature_2m,weather_code,is_day`); busca de cidade em `geocoding-api.open-meteo.com`
  (`/v1/search`). Atualiza a cada 15 min (96 pedidos por dia, bem abaixo do limite do uso gratuito, que é
  pra uso não comercial: o projeto é gratuito e de fã).
- **Atribuição:** os dados do Open-Meteo são CC BY 4.0. Pela regra de crédito do projeto, entra no
  `CREDITS.md` (fonte, licença, link) e numa linha de ajuda em SYSTEM › Top bar.
- **Ícones próprios**, desenhados em tinta, 8 formas: céu limpo de dia, céu limpo de noite, poucas nuvens,
  nublado, neblina, chuva/garoa, neve, tempestade. Nada de fonte de ícones de terceiros, nada de asset do
  jogo. Os códigos WMO: 0 → limpo (dia ou noite pelo `is_day`); 1–2 → poucas nuvens; 3 → nublado; 45, 48 →
  neblina; 51–57, 61–67, 80–82 → chuva/garoa; 71–77, 85, 86 → neve; 95, 96, 99 → tempestade. Código
  desconhecido: nublado.
- **Localização (decidida em 03.12 (d): "b, como o Serpantinum").** SYSTEM › Top bar › Location tem duas
  saídas. **Automatic (padrão):** o shell acha a cidade pelo IP, uma vez por partida, perguntando a serviços
  de geolocalização por IP em sequência, só HTTPS e sem chave (proposta: `ipapi.co`, depois `ipwho.is`; o
  `ipinfo.io` fica como alternativa a avaliar no plano; o `ip-api.com` fica de fora porque o plano grátis só
  responde por HTTP), com tempo limite curto em cada um. O serviço devolve cidade, região, país, latitude,
  longitude e fuso, e a previsão usa essas coordenadas direto, sem passar pela busca de cidades. O último
  local achado fica guardado na pasta de estado do produto e é usado quando todos os serviços falham.
  **City:** a cidade digitada uma vez em SYSTEM › Top bar › City, com a busca de cidades do Open-Meteo e uma
  lista de resultados (nome, região, país); guarda-se o nome, as coordenadas e o fuso. Com City, nenhum
  pedido de IP sai do PC. O custo do Automatic, dito na própria linha: o serviço recebe o IP da pessoa, e o
  palpite pode errar a cidade (VPN, operadora); por isso o nome achado aparece na linha Location, na dica e
  na DATE, pra pessoa ver e trocar pra City. **Referência:** o Serpantinum (2.7.1, 03.12) faz o mesmo: clima
  pelo Open-Meteo sem chave (largou o OpenWeather com chave), local automático por IP em cadeia (`ipapi.co`,
  `ip-api.com`, `ipwho.is`, 5 s cada), local manual como alternativa, e o local salvo e reaproveitado.

### O jogo e as referências

NieR:Automata não tem bandeja, player, clima nem janelinhas na barra. A proposta encaixa tudo na linguagem
da barra e dos menus: tinta sobre o papel, pouca cor, quadrados do jogo, texto que rola (013), o cartão e a
animação de triângulos do menu. Nada vem do jogo (nem ícone, nem som, nem fonte).

Referências de comportamento (só ideia, sem código nem asset): Omarchy 4 (painéis por ícone, gaveta da
bandeja revelada no hover, ícone de estado que some sem o hardware, Tab pra vizinha), Waybar (módulos `tray`
e `mpris`: clique esquerdo ativa, direito abre o menu, do meio é a ação secundária), Caelestia, Noctalia
(clima pelo Open-Meteo), DankMaterialShell (mídia com painel) e o Serpantinum (janelas de rede e áudio,
clima na barra). Os travamentos de bandeja no DMS (#726) e no Caelestia (#918) vieram de menus D-Bus que
demoram ou não respondem: aqui isso vira requisito (FR-032).

### Armadilhas conhecidas

Fontes: a pesquisa de campo de 01.12 (relatório privado, tabela "As armadilhas que cada spec deve cobrir") e
a pesquisa das janelinhas de 02.12 (Omarchy no commit 874548a e os outros shells). Cada linha virou requisito
ou teste, citado ao lado. As que só valem pras janelinhas de estado foram com elas para a 023, e as seis da
mídia foram com a música para a futura spec dos widgets (texto em `para-spec-widgets.md`).

| Área | Armadilha | Onde a spec cobre | Issue |
|---|---|---|---|
| Bandeja | Ícones pulam de lugar quando uma propriedade muda, porque o Repeater usa o índice | FR-029 | [Dux v2.0.0 (#3386)](https://github.com/duxlabs-dev/dux-shell/releases/tag/v2.0.0) |
| Bandeja | Tooltip que muda toda hora redesenha a barra | FR-031 | [noctalia #5292](https://github.com/noctalia-dev/noctalia/issues/5292) |
| Bandeja | Menu abre longe do ícone num monitor com x ≠ 0 | FR-017, FR-028, SC-004 | [dux #4408](https://github.com/duxlabs-dev/dux-shell/issues/4408) |
| Bandeja | App que registrou antes do shell subir fica de fora, também depois de reiniciar o shell | FR-025, SC-003 | [dux #4151](https://github.com/duxlabs-dev/dux-shell/issues/4151), [end-4 #2000](https://github.com/end-4/dots-hyprland/issues/2000), [end-4 #1510](https://github.com/end-4/dots-hyprland/issues/1510) |
| Bandeja | Item Passive que nunca some; ícones X11 ausentes | FR-025, casos de borda | [caelestia #1964](https://github.com/caelestia-dots/shell/issues/1964), [caelestia #767](https://github.com/caelestia-dots/shell/issues/767) |
| Janelinha | A roda dentro do painel mexe no volume em vez de rolar a lista | FR-012, FR-016 | [omarchy #17105](https://github.com/omacom/omarchy/issues/17105) |
| Janelinha | Abre no monitor errado; clique noutro monitor não fecha | FR-017, FR-019, SC-013 | [serpantinum #168](https://github.com/ilyamiro/serpantinum/issues/168), [serpantinum #639](https://github.com/ilyamiro/serpantinum/issues/639), [dux #1863](https://github.com/duxlabs-dev/dux-shell/issues/1863) |
| Janelinha | Camada invisível fica presa e trava o mouse | FR-023, SC-013 | [omarchy #11061](https://github.com/omacom/omarchy/issues/11061), [omarchy #13382](https://github.com/omacom/omarchy/issues/13382) |
| Janelinha | Painel fica aberto por cima da tela de bloqueio | FR-019 | [omarchy #11234](https://github.com/omacom/omarchy/issues/11234) |
| Janelinha | Abrir no hover sem atraso irrita; usuários pedem clique | FR-018 (clique é o padrão) | [caelestia #372](https://github.com/caelestia-dots/shell/issues/372), [caelestia #1019](https://github.com/caelestia-dots/shell/issues/1019) |
| Estado | Painel de energia em desktop sem bateria entra em laço | FR-011 | [omarchy #8536](https://github.com/omacom/omarchy/issues/8536) |
| Clima | Open-Meteo devolve 403 pro User-Agent do curl | FR-056 | [weather/Panel.qml (Omarchy)](https://github.com/omacom/omarchy/blob/quattro/shell/plugins/panels/weather/Panel.qml) |
| Clima | −0° na barra | FR-049 | [end-4 #3091](https://github.com/end-4/dots-hyprland/issues/3091) |
| Clima | A cidade digitada é apagada por outras interações ou ignorada | FR-051, SC-006 | [dux #4107](https://github.com/duxlabs-dev/dux-shell/issues/4107), [noctalia #4003](https://github.com/noctalia-dev/noctalia/issues/4003), [caelestia #1048](https://github.com/caelestia-dots/shell/issues/1048) |
| Clima | Configuração que não salva; painel "Undefined" | FR-051, FR-072 | [Ambxst #167](https://github.com/Axenide/Ambxst/issues/167), [caelestia #1559](https://github.com/caelestia-dots/shell/issues/1559) |
| Geral | Memória que cresce ao abrir e fechar painéis | FR-073, SC-011 | [serpantinum #505](https://github.com/ilyamiro/serpantinum/issues/505) |

## Princípios

- **II (sistema visual).** A bandeja só lê o que os apps publicam no D-Bus e manda os comandos que eles
  oferecem. Os ícones de estado leem som, rede, Bluetooth e energia (e o do som muda o volume e o mudo) em
  tempo de execução, pelos serviços da 019, como o princípio II permite desde a 2.2.0; nada é instalado e nenhum
  arquivo do sistema ou config pessoal é editado. As teclas de mídia continuam na config da pessoa.
- **II e os pedidos de rede do clima.** A constituição não tem regra própria sobre o shell fazer pedidos de
  rede. O clima é da experiência (o dono pediu, a barra mostra), e não é um serviço instalado no sistema: são
  pedidos HTTPS feitos pelo próprio shell, desligáveis (Weather: Off). Há precedente: o aviso de versão nova
  (014/015) já consulta a rede, com Check automatically pra desligar. "Segredos" não se aplica (o Open-Meteo
  e os serviços de IP não têm chave). O pedido de IP do Location: Automatic é o único que revela algo da
  pessoa (o IP); ele é dito na linha, listado no README e no `CREDITS.md`, e some com City ou Weather: Off.
  **Não há conflito**, mas a constituição também não diz nada sobre privacidade de pedidos de rede; esta
  spec fixa a regra pra ela (FR-056, FR-057 e FR-084).
- **III (padrões e arquivos da pessoa).** O produto só decide pela pessoa na primeira vez (o estado inicial
  de cada app da bandeja, a Location e as opções da Top bar). Depois disso, vale o que ela escolheu, e nenhum update
  mexe nisso (FR-074).
- **Adaptador.** Nada desta spec chama `hyprctl` nem fala com o compositor direto. O layout do teclado e o
  bloqueio de tela chegam pelos serviços e pela fachada `Compositor` que já existem.
- **Fixtures.** Os serviços aceitam fixture (domínios `tray`, `weather` e `status`), pra os screenshots
  saírem determinísticos.
- **IV (evidência).** Tudo se prova no lab, com um app de bandeja de teste, um servidor de clima falso, um
  servidor de IP falso e os simuladores de estado que a check-019 já usa (ver "Como o lab simula").

## User Scenarios & Testing *(mandatory)*

### Como o lab simula

Nenhum app real nem a internet são precisos pra provar a spec. Os programas de teste são só do lab (repo
privado), rodam dentro da VM e não viram dependência do produto.

- **`sni-test`** (python3 no D-Bus da sessão): publica um ou mais itens de bandeja. Parâmetros: nome do
  ícone do tema, ícone em pixmap, ícone quebrado; status (passive, active, attention); menu (nenhum, curto,
  longo com 40 linhas, com submenu, com caixas de marcar, que demora N s, que nunca responde); `onlyMenu`;
  quantos itens; sair depois de N s; registrar uma vez só ou registrar de novo quando o vigia da bandeja
  volta (os dois jeitos que os apps reais têm, dux #4151). Cada clique recebido (Activate,
  SecondaryActivate, Scroll, a linha do menu escolhida) vai pra um log, que é a evidência de que o clique
  chegou no app.
- **`weather-fake`** (python3, `http.server` local na VM): responde como o Open-Meteo, com JSON pronto
  (previsão por código WMO, dia e noite, °C e °F; busca de cidade com 0, 1 e 8 resultados). Modos: normal,
  lento (20 s), erro 500, fora do ar. Anota cada pedido (caminho, parâmetros, User-Agent) num log: é a prova
  de quais dados saíram e de quantos pedidos houve. O shell aponta pra ele por variáveis só de teste
  (`YORHA_WEATHER_URL` e `YORHA_GEOCODING_URL`); sem elas, valem os hosts reais.
- **`ipgeo-fake`** (python3, `http.server` local na VM): responde como os serviços de IP da cadeia (o formato
  JSON de cada um: `ipapi.co`, `ipwho.is` e, se o plano o puser, `ipinfo.io`), cada um num caminho próprio,
  com um modo por serviço: normal (uma cidade conhecida, com coordenadas), lento (20 s), erro 500, limite
  (429), JSON quebrado, resposta sem coordenadas e fora do ar. Anota cada pedido (serviço, caminho,
  cabeçalhos, User-Agent) num log: é a prova de quantos pedidos de IP saíram, em que ordem, e de que com City
  nenhum saiu. O shell aponta pra ele por uma variável só de teste (`YORHA_IPGEO_URLS`, a cadeia em ordem;
  nome final no plano); sem ela, valem os hosts reais.
- **Estado:** os mesmos meios da check-019 pra Sound, Network, Bluetooth e Power (saída de áudio nula,
  rede e aparelhos simulados, bateria simulada), mais o perfil sem bateria e sem adaptador Bluetooth (FR-011).
- **App de bandeja real** (só na imagem do lab): `nm-applet --indicator`, no teste de reiniciar o shell
  (FR-025).
- **Dois monitores:** o perfil de duas telas da 018, com a segunda em x ≠ 0 (FR-017, FR-028).
- O `mpris-fake`, o smoke com navegadores e os meios de prova do STATUS (árvore `sysfs` falsa,
  `nvidia-smi` falso, `stress-ng`) foram com a música e o STATUS para `para-spec-widgets.md`.

Toda rodada abre com `lab/perf begin` e fecha com `lab/perf end --result …`, nos perfis 1080 e hidpi. As
evidências saem de uma `check-021` nova, no padrão das outras (PASS/FAIL, pasta com `summary.txt`).

### User Story 1 - A barra nova (Priority: P1)

A barra fica com as abas e o título à esquerda, a data, a hora e o clima no meio da tela, e à direita
UPDATE (só com versão nova), a bandeja e os ícones de estado. Não há mais CPU, RAM nem LOG na barra. O bloco do meio
não se mexe, aconteça o que acontecer dos lados.

**Why this priority**: É o pedido do dono e a base das outras histórias: tudo entra nos lugares que ela
define.

**Independent Test**: Com fixture (`hud-default` mais título longo, 12 itens de bandeja e estado), o
`hud dump` mostra os três blocos nas posições certas, o do centro no meio da tela, nenhuma caixa se sobrepõe
e não há leitura de CPU ou RAM nem contador LOG.

**Acceptance Scenarios**:

1. **Given** a barra em 1920, 2048 lógicos e 2560, **When** desenha, **Then** o centro do bloco do meio fica
   no centro da tela (± 1 px físico). **Evidência:** `hud dump` (`layout.center`) nos três tamanhos.
2. **Given** a barra, **When** muda o título (curto, longo), o número de áreas, de ícones (0 a 12), a gaveta
   (fechada, aberta), o UPDATE (com, sem) e o segundo do relógio, **Then** a caixa do bloco do
   meio fica igual, ao pixel. **Evidência:** `hud dump` em cada caso.
3. **Given** um título longo, **When** falta espaço à esquerda, **Then** o título encolhe com reticências e
   nunca encosta no bloco do meio. **Evidência:** `hud dump` (caixas) e screenshot.
4. **Given** Window title em Off, **When** troco, **Then** o título some e as abas ficam sozinhas à
   esquerda. **Evidência:** `hud dump`.
5. **Given** a barra com o padrão de fábrica, **When** desenha, **Then** não existe leitura de CPU, RAM, VOL
   nem BAT, nem o contador `LOG N`; volume e bateria aparecem como ícones de estado. **Evidência:** `hud
   dump` (sem `readings` nem `log`) e screenshot.
6. **Given** a direita cheia (UPDATE, 2 fixados, 5 itens de estado) e a gaveta aberta com 12 ícones,
   **When** a barra desenha em 1920, 2048 lógicos e 2560, **Then** os 12 aparecem; **When** a tela é
   estreita (1366), **Then** a gaveta mostra só os que cabem (5 ± 1, tabela de "O espaço") e o resto fica na
   TRAY; o `widthFit` não entra em nenhum caso. **Evidência:** `hud dump` (ícones da gaveta à vista,
   `widthFit` = 1).

---

### User Story 2 - Ver e usar um ícone da bandeja (Priority: P1)

Com o Discord ou a Steam em segundo plano, o ícone deles aparece na bandeja, em tinta. Clique esquerdo abre o
app. Clique direito abre o menu do app numa janelinha, logo abaixo do ícone.

**Why this priority**: Sem bandeja, quem fecha a janela do Discord ou da Steam perde o app de vista. Era a
maior falta da migração do Serpantinum.

**Independent Test**: O `sni-test` com um menu curto e o item fixado: o ícone aparece, o clique chega no log
dele e a linha escolhida no menu também.

**Acceptance Scenarios**:

1. **Given** o shell no ar, **When** o `sni-test` sobe um item ativo, **Then** em até 1 s ele aparece na
   gaveta (o estado padrão de um app novo) e, fixado, na barra. **Evidência:** `hud dump` (a lista `tray`,
   com estado e caixa) e screenshot nos dois perfis.
2. **Given** o ícone à vista, **When** clico com o esquerdo, **Then** o `sni-test` anota `Activate`.
   **Evidência:** o log do `sni-test`.
3. **Given** o ícone, **When** clico com o direito, **Then** o menu do app abre na janelinha (sem faixa de
   título), embaixo do ícone, com as linhas, os separadores e as caixas de marcar que o app mandou, sem sair
   da tela. **Evidência:** screenshot e `hud dump` (janelinha aberta, linhas).
4. **Given** o menu aberto, **When** escolho uma linha (clique ou ↑↓ e Enter), **Then** o app recebe a
   escolha e o menu fecha. Esc ou clique fora fecha sem escolher. **Evidência:** log do `sni-test`.
5. **Given** o ícone, **When** clico com o botão do meio, **Then** o app recebe `SecondaryActivate`; **When**
   giro a roda em cima, **Then** recebe `Scroll`. **Evidência:** log do `sni-test`.
6. **Given** o ícone, **When** paro o mouse em cima, **Then** depois de meio segundo aparece uma dica com o
   nome do app e o texto que ele mandou. **Evidência:** screenshot.
7. **Given** o item que só tem menu (`onlyMenu`), **When** clico com o esquerdo, **Then** abre o menu.
   **Evidência:** screenshot.

---

### User Story 3 - A gaveta da bandeja e a setinha (Priority: P1)

Cada app da bandeja é fixado (sempre à vista), gaveta (o padrão) ou oculto. A barra mostra os fixados e uma
setinha. Passar o mouse na setinha abre a gaveta ali mesmo, e ela recolhe quando o mouse sai. Clicar na
setinha abre a janelinha TRAY, onde a pessoa escolhe o estado de cada app.

**Why this priority**: Um app novo nasce na gaveta; sem ela, ele ficaria inalcançável. Substitui o `+N`.

**Independent Test**: Com o `sni-test` subindo 5 itens, 2 fixados: a barra mostra a setinha e 2 ícones; o
hover revela os outros 3 no lugar; a TRAY muda um app de estado e a barra acompanha na hora.

**Acceptance Scenarios**:

1. **Given** 2 apps fixados e 3 na gaveta, **When** a barra desenha, **Then** mostra a setinha `◂` e os 2
   fixados. **Evidência:** `hud dump` (`tray.pinned`, `tray.drawer`, `tray.drawerOpen` = falso).
2. **Given** a setinha, **When** paro o mouse nela, **Then** a gaveta abre pra esquerda em ≈ 200 ms, os
   ícones entrando um a um, a setinha vira `▸`, e o que está à esquerda (o UPDATE) é empurrado;
   o bloco do meio não se mexe. **Evidência:** `hud dump` antes, durante e depois, e screenshot.
3. **Given** a gaveta aberta, **When** o mouse sai da setinha e da gaveta, **Then** ela recolhe em ≈ 135 ms.
   Com o menu de um ícone da gaveta aberto, ela não recolhe. **Evidência:** `hud dump` com tempos.
4. **Given** a setinha, **When** clico nela (esquerdo ou direito, confirmado pelo dono em 03.12 (e)),
   **Then** abre a janelinha TRAY, com cada app (os da bandeja
   agora e os ocultos) e o valor `◂ Pinned ▸` / `Drawer` / `Hidden`; mudar o valor muda a barra na hora.
   **Evidência:** screenshot e `hud dump` antes e depois.
5. **Given** um app oculto, **When** reinicio o shell, **Then** ele continua oculto; um app fixado continua
   fixado. **Evidência:** `hud dump` depois do restart.
6. **Given** a TRAY aberta, **When** escolho um app e aperto Enter, **Then** ele é ativado; **When** clico
   com o direito na linha, **Then** abre o menu dele. **Evidência:** log do `sni-test`.
7. **Given** a TRAY com 12 apps, **When** desço até o fim, **Then** a lista cabe na área e rola por linha
   inteira, também pela roda. **Evidência:** screenshot e `hud dump` no fim da lista.

---

### User Story 4 - Movida para a spec dos widgets

O widget de música (play/pause e "Artista — Faixa" no texto que rola) saiu desta spec em 03.12 (e): "o
negócio da música vira widget cara. já conversamos. isso é opcional e outro teste até em uma outra
atividade, onde vamos tratar especificamente dos widgets". Vai para a futura spec dos widgets. Resumo em
"Vai para a spec dos widgets (futura)"; texto completo em `para-spec-widgets.md`.

---

### User Story 5 - Ver o clima no centro (Priority: P1)

Ao lado da hora, um ícone em tinta e a temperatura: "☁ 23°C". Por padrão (Location: Automatic), o shell acha
a cidade pelo IP quando sobe, sem a pessoa fazer nada, e mostra o nome achado pra ela conferir. Quem prefere
(ou quando o palpite erra) escolhe a cidade uma vez em SYSTEM › Top bar › City, digitando o nome e escolhendo
na lista; daí em diante nenhum pedido de IP sai. Nos dois casos, o clima se atualiza sozinho a cada 15
minutos.

**Why this priority**: É parte do pedido do dono ("no meio fica hora e clima"), e o Serpantinum tinha. O
Automatic como padrão é a resposta do dono à pergunta 1 (03.12 (d)).

**Independent Test**: Com o `ipgeo-fake` e o `weather-fake`, o shell novo mostra o clima do local achado
sem configurar nada; escolher uma cidade em City mostra o ícone e a temperatura certos e corta os pedidos de
IP; os logs dos dois servidores mostram só o esperado.

**Acceptance Scenarios**:

1. **Given** uma config nova (Location: Automatic, o padrão) e o `ipgeo-fake` normal, **When** o shell sobe,
   **Then** sai um pedido ao primeiro serviço da cadeia, depois um pedido de previsão com as coordenadas que
   ele devolveu, e o ícone e a temperatura aparecem em até 3 s; o nome achado aparece na dica, na linha
   Location e no rodapé da DATE. **Evidência:** `hud dump` (`weather.location.mode` = `auto`,
   `weather.location.source` = o serviço), screenshot da linha e os logs dos dois servidores (1 pedido de IP,
   1 de previsão).
2. **Given** Automatic, com o primeiro serviço do `ipgeo-fake` em erro 500 (e, noutra rodada, lento, e
   noutra, com limite 429), **When** o shell sobe, **Then** ele passa pro segundo serviço (no lento, depois
   do tempo limite da FR-084) e mostra o clima do local dele. **Evidência:** log do `ipgeo-fake` (ordem e
   horários) e `hud dump`.
3. **Given** Automatic, um local já achado numa partida anterior e todos os serviços do `ipgeo-fake` fora
   do ar, **When** o shell sobe, **Then** usa o local guardado (`source` = `cache`), mostra o clima dele e o
   log ganha um aviso só. Sem local guardado, o lugar do clima mostra um traço, e a dica diz "Location not
   found." **Evidência:** `hud dump`, `ui.log` e screenshot.
4. **Given** Location: City e nenhuma cidade escolhida, **When** o shell sobe, **Then** o lugar do clima
   mostra só um traço, e nem o `weather-fake` nem o `ipgeo-fake` recebem pedido. **Evidência:** `hud dump`
   (`weather.state` = `no-location`) e os dois logs vazios.
5. **Given** o traço, **When** clico nele, **Then** o menu abre em SYSTEM › Top bar com o cursor na linha
   City (ou na Location, se o traço vier do Automatic sem local). **Evidência:** `settings dump` e screenshot.
6. **Given** a linha City, **When** digito "Porto Alegre" e confirmo, **Then** aparece a lista de resultados
   (nome, região, país), que cabe na área e rola por linha inteira; escolho um, e a Location passa pra City.
   Daí em diante, por 30 min e duas partidas do shell, o `ipgeo-fake` não recebe nenhum pedido.
   **Evidência:** screenshot, `settings dump`, o log do `weather-fake` (um pedido de busca, só com o nome) e
   o log do `ipgeo-fake` sem nenhuma linha nova.
7. **Given** a cidade escolhida, **When** a previsão chega, **Then** o ícone e a temperatura aparecem em até
   2 s, e o pedido leva só latitude, longitude, as variáveis e a unidade. **Evidência:** `hud dump` e o log do
   servidor.
8. **Given** o `weather-fake` respondendo cada um dos 8 grupos de código WMO, de dia e de noite, **When** o
   shell atualiza, **Then** o ícone é o da tabela de "O clima". **Evidência:** um screenshot por forma e o
   `hud dump` (`weather.icon`).
9. **Given** Units em °F, **When** troco, **Then** a temperatura passa a °F (um pedido novo, com a unidade).
   **Evidência:** `hud dump` e log do servidor.
10. **Given** o clima no ar, **When** passam 15 min (intervalo de teste), **Then** sai exatamente um pedido
    novo de previsão e nenhum de IP. **Evidência:** os logs dos dois servidores (contagem e horários).
11. **Given** Weather em Off, **When** troco (e reinicio o shell), **Then** o clima some, o bloco do meio fica
    só com a data e a hora (centralizado de novo), e nenhum pedido sai, nem de previsão nem de IP.
    **Evidência:** `hud dump` e os logs dos dois servidores.

---

### User Story 6 - Ícones de estado (Priority: P1)

No canto direito, em tinta: o layout do teclado (só com mais de um), rede, Bluetooth, som e bateria com o
número. Cada ícone muda com o estado (nível do Wi-Fi, mudo, carregando, bateria baixa). A roda em cima do som
muda o volume; o clique direito silencia. O clique abre a janelinha daquele ícone (spec 023); enquanto a 023
não existir, abre a categoria dele no SYSTEM.

**Why this priority**: Volume e bateria saem da barra como leituras; sem os ícones, a pessoa perderia essa
informação.

**Independent Test**: Com fixture `status` (Wi-Fi nível 2, Bluetooth com 1 aparelho, volume 64, bateria 87
descarregando), os ícones aparecem na ordem certa com os estados certos; a roda no som muda o volume que o
serviço de som lê.

**Acceptance Scenarios**:

1. **Given** a fixture `status`, **When** a barra desenha, **Then** os ícones aparecem na ordem layout, rede,
   Bluetooth, som, bateria, em tinta, com `87` ao lado da bateria. **Evidência:** `hud dump` (`status`, por
   ícone: tipo, estado, caixa) e screenshot.
2. **Given** cada estado da tabela da FR-010 (Wi-Fi 0–3, desligado, avião, cabo; Bluetooth desligado,
   ligado, conectado; volume 0, baixo, médio, alto, mudo; bateria nos 4 níveis, carregando e ≤ 15%), **When**
   o serviço muda, **Then** o glifo muda em até 1 s. **Evidência:** um screenshot por estado e `hud dump`.
3. **Given** o ícone de som, **When** giro a roda pra cima um entalhe, **Then** o volume sobe 5; **When**
   clico com o direito, **Then** o mudo liga e o ícone vira o mudo. **Evidência:** o volume lido no lab
   (como na check-019) e `hud dump`.
4. **Given** uma máquina sem bateria e sem adaptador Bluetooth, **When** a barra desenha, **Then** esses dois
   ícones não existem e não ocupam espaço. **Evidência:** `hud dump` no perfil sem bateria.
5. **Given** um único layout de teclado, **When** a barra desenha, **Then** o `US` não aparece; com dois, ele
   aparece e muda quando o layout muda. **Evidência:** `hud dump`.
6. **Given** um ícone, **When** paro o mouse 500 ms, **Then** a dica diz o estado em texto (`Wi-Fi · <rede>`,
   `Volume 64%`, `Battery 87% · 3 h 12 min`). **Evidência:** screenshot.

---

### User Story 7 - Movida para a 023

As janelinhas de som, rede, Bluetooth e energia (SOUND, NETWORK, BLUETOOTH e POWER) viraram a spec
`023-janelinhas-de-estado`. Aqui fica a peça que elas usam (seção "A janelinha", FR-016 a FR-024) e os ícones
que as abrem (US6).

---

### User Story 8 - Movida para a spec dos widgets

A janelinha da música (MEDIA: capa, progresso, anterior / play-pause / próxima, escolha do player) foi com a
música para a futura spec dos widgets (03.12 (e)). Texto completo em `para-spec-widgets.md`.

---

### User Story 9 - Janelinhas da data e do UPDATE (Priority: P3, pode ser cortada em partes)

Clique no relógio ou no clima abre a DATE, centrada: a data com o dia da semana, a grade do mês (segunda
primeiro, hoje num quadrado de tinta) e a previsão de hoje e dos próximos 3 dias. Clique no selo UPDATE abre
a UPDATE: a versão nova, o resumo das notas e `Update now ▸`. (A janelinha LOG, que abria do `LOG 3`, saiu
com o contador em 03.12 (e).)

**Why this priority**: Hoje o UPDATE já abre o menu inteiro, e o essencial do clima já está na barra. As
duas são conforto, e cada uma pode ser cortada sozinha.

**Independent Test**: Com fixture, cada uma abre do seu gatilho, cabe na tela e mostra os dados da fixture.

**Acceptance Scenarios**:

1. **Given** o clima no ar, **When** clico no relógio ou no clima, **Then** a DATE abre centrada na tela,
   com o mês e a previsão de 4 dias. **Evidência:** screenshot nos dois perfis e `hud dump`.
2. **Given** a DATE, **When** o dado do clima está velho (FR-053), **Then** ela diz há quanto tempo é; sem
   local (City sem cidade, ou Automatic que nunca achou), a parte da previsão vira a linha
   `Set your city ▸`. **Evidência:** screenshot.
3. *Removido pelo dono em 03.12 (e): a janelinha LOG não existe mais (o LOG saiu da barra).*
4. **Given** uma versão nova, **When** clico no selo, **Then** a UPDATE mostra a versão atual e a nova, e
   `Update now ▸` faz o mesmo que a ação de hoje no menu. **Evidência:** screenshot e o estado do update
   na fixture.

---

### User Story 10 - Ajustes da barra (Priority: P3)

Em SYSTEM, uma categoria nova, Top bar, junta tudo da barra: a altura e o contraste (que saem de
Appearance), o título da janela, a bandeja e os apps dela, o estilo dos ícones da bandeja, como a
janelinha abre e anima, e o clima. (Onde fica cada peça da direita, Bar / Drawer / Off, é do sistema de
widgets, que foi para a futura spec dos widgets.) Cada alternativa de desenho é uma
opção trocada na hora, com a recomendada como padrão.

**Why this priority**: Os padrões já servem; as opções são pra quem quer outra coisa. As linhas
Location e City são cobertas pela US5.

**Independent Test**: Cada opção muda a barra na hora (screenshot antes e depois) e volta ao padrão com
`settings reset`.

**Acceptance Scenarios**:

1. **Given** Tray icons em Ink, **When** troco pra Original color, **Then** os ícones da bandeja ficam nas
   cores do app, sem reiniciar. **Evidência:** dois screenshots e a fração de pixels coloridos
   (`color_share`).
2. *Movido para a spec dos widgets (03.12 (e)): música em Drawer.*
3. *Movido para a spec dos widgets (03.12 (e)): esconder um ícone de estado (Bar / Off).*
4. **Given** Tray em Off, **When** um app sobe item, **Then** nada aparece na barra, nem a setinha.
   **Evidência:** `hud dump`.
5. **Given** Popup animation em Triangles: Half, **When** troco pra Menu size, **Then** a próxima janelinha
   abre com os triângulos do tamanho do menu. **Evidência:** `lab/burst`.
6. **Given** a categoria Top bar, **When** chego no fim dela, **Then** a linha de ajuda diz "Weather data by
   Open-Meteo.com (CC BY 4.0)." **Evidência:** screenshot.

---

### User Story 11 - Movida para a spec dos widgets

O widget STATUS e a janelinha de monitoramento (CPU, RAM, GPU, disco) saíram desta spec em 03.12 (e), com o
sistema de widgets: "não acho tão interessante decidir sobre os widgets agora. depois vemos sobre." Vão
para a futura spec dos widgets. Resumo em "Vai para a spec dos widgets (futura)"; texto completo em
`para-spec-widgets.md`.

---

### Edge Cases

**Layout**
- **Tela estreita** (1366, ou Interface scale 125% em 1920): o centro continua no meio; a esquerda fica só com
  as abas (o título some antes de encostar; em 1366 sobram ≈ 92 px pra ele); à direita, com a gaveta
  fechada, tudo cabe (356 px numa metade de 489); o `widthFit` só entra se nem assim couber.
- **Muitas áreas** (10 abas ≈ 750 px): em 1920 as abas sozinhas enchem a metade esquerda; o título some. Se
  as abas não couberem nem assim, entra o `widthFit`.
- **O relógio muda de largura** a cada segundo (fonte proporcional): a caixa do relógio tem largura fixa (a do
  texto mais largo possível), pra o bloco do meio não tremer.
- **Gaveta aberta e cheia em tela estreita:** a gaveta mostra só os ícones que cabem (5 em 1366 com o
  UPDATE à vista, 11 sem ele); os outros ficam na TRAY. A gaveta nunca aciona o `widthFit`.
- **Duas telas:** cada barra faz a conta com a largura dela. O clima é um pedido só, pras duas. Só uma
  janelinha existe por vez, em todas as telas juntas.

**Ícones de estado**
- **Sem bateria, sem adaptador Bluetooth:** o ícone não existe (FR-011).
- **Volume acima de 100%** (o serviço permite): o ícone mostra 3 barras, a dica diz o número real.
- **Roda rápida no som:** cada entalhe é um passo de 5, limitado de 0 a 100 (ou ao máximo que o SYSTEM
  permite); o touchpad acumula até um entalhe.
- **Serviço de estado que não responde:** o ícone fica no último estado e ganha o tom apagado; a barra não
  trava. (O que a janelinha mostra está na 023.)
- **Rede com portal cativo ou sem internet:** o ícone mostra a rede e a dica diz "No internet"; o login no
  portal fica com o navegador.
- **Etiquetas de estado** (`■ AWAKE` com Never sleep, `■ NIGHT` com Night light ligada): ficam logo antes dos
  ícones de estado, só quando ligadas.

**A janelinha**
- **Janelinha aberta e a tela bloqueia:** fecha antes de o bloqueio aparecer (omarchy #11234).
- **Shell morto com uma janelinha aberta:** nada fica por cima, e o mouse volta a funcionar em todas as telas
  (omarchy #11061, #13382).
- **Conteúdo que cresce depois de aberta** (menu do app que chega aos poucos): a altura cresce até o teto da área e
  depois a lista rola por linha inteira; a janelinha nunca passa da borda de baixo.
- **Abrir por atalho** (os atalhos ficam pro plano): abre no monitor focado e recebe o teclado.
- **Hover em vez de clique** (Open on: Hover): abre depois de 250 ms parado e fecha 500 ms depois de o mouse
  sair do ícone e da janelinha.

**Bandeja**
- **Nenhum item:** a bandeja não ocupa espaço nenhum (nem a setinha, nem margem).
- **Só apps fixados, gaveta vazia:** a setinha continua, pra abrir a TRAY.
- **App que some** com o menu ou a dica abertos: o menu ou a dica fecham, o ícone sai, nenhum erro de QML.
- **App que volta** (reinicia): o ícone volta no mesmo lugar e no mesmo estado (fixado, gaveta, oculto).
- **App que registrou antes do shell subir**, ou shell reiniciado (`yorha shell restart`) com apps já
  abertos: o ícone só volta se o app registrar de novo quando o vigia da bandeja reaparece. Não tem conserto
  do lado do shell (dux #4151, end-4 #2000). O limite e o resultado do teste ficam na FR-025.
- **Tooltip que muda a cada segundo:** a barra não redesenha; o texto só é lido quando o mouse para no ícone
  (FR-031).
- **Ícone que não carrega:** o quadrado do jogo com a inicial do app, como o `AppIcon` faz com `fallback`.
- **NeedsAttention na gaveta fechada:** a setinha ganha a marca de alerta (FR-030).
- **Passive:** escondido, como manda o padrão SNI (caelestia #1964).
- **Menu longo** (40 linhas): cabe entre a barra e a borda de baixo e rola por linha inteira (teclado e
  roda), nunca corta uma linha pela metade.
- **Submenu:** abre ao lado, do lado que couber, como uma segunda janela de escolha; ← volta.
- **Menu que demora:** o anel `Loading_Circle` no lugar das linhas até chegarem.
- **Menu que nunca responde:** depois de 3 s, "No answer from the app.", e fecha com Esc. O relógio continua.
- **Item sem menu** (`hasMenu` falso): clique direito não faz nada.
- **Outro vigia da bandeja já no ar** (Waybar ou outro shell junto, no caminho "lado a lado"): os ícones
  aparecem nos dois; nada quebra.
- **Apps antigos XEmbed** (Wine): não aparecem; quem quiser usa um tradutor como o `snixembed`, por conta
  própria (caelestia #767).

**Mídia:** os casos de borda da música foram com ela para a futura spec dos widgets (`para-spec-widgets.md`).

**Clima**
- **Sem cidade (City):** um traço, nenhum pedido; clique leva à linha City.
- **O palpite pelo IP erra** (VPN, operadora, IP de outra cidade): o clima mostra o local achado, e o nome
  dele aparece na dica, na linha Location e na DATE, pra pessoa ver; trocar pra City resolve, e o Automatic
  nunca volta sozinho.
- **Serviço de IP lento, com erro, limite (429), JSON quebrado ou sem coordenadas:** conta como falha
  daquele serviço, e o shell passa pro próximo da cadeia. Coordenadas fora de −90..90 / −180..180 também.
- **Todos os serviços de IP falham:** usa o último local achado (guardado entre partidas). Se nunca houve
  um, traço, a dica "Location not found." e o clique leva à linha Location. Um aviso só no log.
- **Sem rede ao subir, com Automatic:** nada de IP nem de previsão responde; fica o último clima guardado
  (do último local), com a marca de "velho" depois de 1 h, ou um traço se nunca houve. Se o plano achar
  necessário, o shell tenta achar o local de novo quando a rede volta (FR-084); senão, na próxima partida.
- **Notebook em viagem, com Automatic:** a cidade nova aparece na próxima partida do shell (ou pelo `Locate
  again`); o local guardado só é trocado quando um serviço responde bem.
- **Duas telas, com Automatic:** um pedido de IP só por partida, pras duas barras.
- **Busca sem resultado:** a lista diz "No city found." e a linha continua como estava.
- **Sem rede ou serviço fora do ar:** fica o último valor (guardado também pra próxima partida). Tentativas
  com espera crescente (1, 2, 4, 8 min, até os 15 de sempre). O log ganha um aviso só na primeira falha e uma
  linha quando volta.
- **Dado velho:** depois de 1 h sem atualizar, a temperatura vai pra `ink2` e um quadradinho vazado fica no
  lugar do ícone; a dica diz "Updated 2 h ago". Sem valor guardado e sem rede: um traço, e a dica diz "No
  weather data yet."
- **Resposta estranha** (JSON quebrado, campo faltando, temperatura fora de −90 a 60 °C): conta como falha.
- **Servidor lento:** o pedido desiste em 10 s; a barra nunca espera.
- **Fuso:** a hora da barra continua a do sistema.
- **−0,4 °C:** "0°C", nunca "−0°C" (end-4 #3091).
- **Outras opções mudam, o shell reinicia, `settings reset` de outras linhas:** a cidade continua a mesma, e
  quem escolheu City continua em City (dux #4107, noctalia #4003, caelestia #1048).
- **Qualquer campo faltando:** um traço ou o estado de erro desenhado, nunca "undefined", "NaN" ou vazio
  (caelestia #1559).
- **"−12°C", "104°F":** a caixa do clima tem largura fixa pro mais largo.

**STATUS:** os casos de borda do widget STATUS foram com ele para a futura spec dos widgets
(`para-spec-widgets.md`).

## Requirements *(mandatory)*

### Functional Requirements

**Layout**

- **FR-001** A barra tem três blocos. Esquerda: as abas das áreas e o título da janela, alinhado à esquerda.
  Centro: a data, a hora e o clima. Direita, nesta ordem: UPDATE (só com versão nova), a bandeja (a
  setinha e os ícones fixados; a gaveta abre entre a setinha e o UPDATE) e, no canto, os ícones de estado.
  Nada de LOG nem de música na barra (03.12 (e)).
- **FR-002** O bloco do centro fica centralizado na tela (± 1 px físico) e nunca se move nem é coberto. A
  largura dele só muda quando muda o que ele tem (Weather On/Off, °C/°F), não com o valor: o relógio e o clima
  têm caixas de largura fixa.
- **FR-003** O relógio mantém o formato de hoje (`yyyy.MM.dd` e `HH:mm:ss`) e o estilo (hora mais pesada em
  Bar contrast High).
- **FR-004** Na esquerda, o título encolhe com reticências e some antes de chegar a menos de um vão (18 px)
  do bloco do centro. A opção Window title (On/Off, padrão On) esconde o título.
- **FR-005** Na direita, quando falta espaço com a gaveta aberta (tela estreita, ver "O espaço"), a gaveta
  mostra só os ícones que cabem, e os outros ficam na TRAY. Nada mais cede sozinho: nenhum ícone muda de
  estado (fixado, gaveta) por
  causa da largura. O `widthFit` é o último recurso, só com a gaveta fechada, e encolhe os lados sem tirar o
  centro do meio.
- **FR-006** Tamanhos em px de jogo × `s`; linhas finas por `Tokens.vline`; quadrados, ícones e glifos
  alinhados à grade de pixels físicos em 1,25 (sem rebarba de meio pixel). Cores pelas funções da barra
  (`ink(role)`, tom do papel de parede, Bar contrast High com a placa por trás).
- **FR-007** O `hud dump` ganha `layout` (as caixas dos três blocos e o `widthFit`), `status` (por ícone:
  tipo, estado, caixa), `tray` (por item: `id`, `title`, `status`, estado fixado/gaveta/oculto, como o ícone
  foi desenhado, caixa; e `drawerOpen`), `popup` (qual janelinha está aberta, `kind`, caixa, fase da
  animação) e `weather` (estado: `off`, `locating`, `no-location`, `ok`, `stale`, `no-data`;
  ícone, temperatura, unidade, cidade, hora da última atualização, caixa; e `location`: `mode` (`auto` ou
  `city`), `source` (o serviço que respondeu, `cache` ou `city`), o nome achado e `ipRequests`, quantos
  pedidos de IP desde a partida). As caixas de texto entram em `texts`, pros
  testes de contraste.
- **FR-008** A barra não mostra uso do sistema. As leituras CPU, RAM, VOL e BAT saem; volume e bateria viram
  ícones de estado (FR-009). Não existe opção Meters, barrinha de uso na barra nem cartão STATUS no menu.
  O widget STATUS com a janelinha de monitoramento (resposta do dono à antiga pergunta 2, 03.12 (c)) foi
  para a futura spec dos widgets (03.12 (e)); até lá, a barra não tem nada de uso do sistema.

**Ícones de estado**

- **FR-009** No canto direito, nesta ordem: layout do teclado (texto curto, `US`, só com mais de um layout),
  rede, Bluetooth, som e bateria (com o número, `87`, ou `87+` carregando, em algarismos tabulares). Glifos
  próprios em tinta, numa grade de 16 × 16, retos e com diagonais de 45° (ponto de partida: os desenhos do
  protótipo de 02.12). Nada de fonte de ícones de terceiros nem asset do jogo. Cada ícone ocupa 23 px + vão.
- **FR-010** Estados: rede (Wi-Fi em 4 níveis, as faixas não alcançadas a 28%; desligado com um traço
  diagonal; sem conexão; cabo; modo avião); Bluetooth (desligado a 28%, ligado, conectado com dois
  quadradinhos); som (0, até 33, até 66, acima; mudo com um X na cor `alert`); bateria (4 blocos por nível,
  carregando, e tudo em `alert` com 15% ou menos). O glifo muda em até 1 s depois do serviço.
- **FR-011** Um ícone cujo hardware não existe (bateria num desktop, Bluetooth sem adaptador) não existe na
  barra nem ocupa espaço, e a janelinha dele não abre (omarchy #8536).
- **FR-012** Interações: clique abre a janelinha do ícone (spec 023); até a 023 existir, abre a categoria
  dele no SYSTEM. A roda **em cima do ícone de som** muda o volume de 5 em 5 (1 entalhe = 1 passo); o clique direito
  no som liga e desliga o mudo. Parar o mouse 500 ms mostra uma dica de texto com o estado; a dica some ao
  abrir uma janelinha. Dentro de uma janelinha, a roda só rola listas, nunca muda um medidor (omarchy #17105).
- **FR-013** Visual do ícone: normal; hover (placa de repouso atrás, como a aba em hover); aberto (placa de
  tinta com o glifo claro e a haste até a régua, como a aba selecionada; a haste desce em 160 ms e sobe em
  120 ms).
- **FR-014** Os ícones leem dos serviços que a 019 criou pras categorias Sound, Network, Bluetooth e Power (o
  layout do teclado pela fachada `Compositor`), sem ler nada novo do sistema e sem laço próprio de
  consulta.
- **FR-015** Etiquetas de estado no estilo do selo, logo antes dos ícones e só quando ligadas: `■ AWAKE`
  (Never sleep) e `■ NIGHT` (Night light ligada agora). Não há `LOG N` nem `DND N` na barra (removidos pelo
  dono em 03.12 (e)); o Do not disturb continua em SYSTEM › Notifications e nas opções da aba LOG do menu, e
  a linha de ajuda dele deixa de dizer que a barra mostra DND e a contagem.

**A janelinha**

- **FR-016** Uma peça só, compartilhada por DATE, UPDATE, TRAY, os menus dos apps da bandeja (este sem faixa
  de título) e, na 023, SOUND, NETWORK, BLUETOOTH e POWER. Aparência da seção "A janelinha".
  Largura padrão 560 px de jogo (≈ 392 px na tela); altura pelo conteúdo, até o teto entre a barra e a borda
  de baixo; lista que passa do teto rola por linha inteira, pelo teclado e pela roda (1 entalhe = 1 linha).
- **FR-017** Posição: 6 px abaixo da barra, centrada no ícone que abriu e empurrada pra dentro da tela (margem
  de 10 px), calculada nas coordenadas do monitor do clique, nunca nas globais (dux #4408). A DATE fica
  centrada na tela. Pelo clique, abre no monitor do ícone; por atalho, no monitor focado.
- **FR-018** Não escurece nada atrás. A animação de abrir e fechar é a do menu (seção "A janelinha"). Opções
  trocadas na hora, em SYSTEM › Top bar: Popup triangles (Half, 120 × 60 px de jogo, padrão / Menu size, 240 ×
  120), Popup pace (Proportional, padrão / Like the menu / Direct) e Open on (Click, padrão / Hover).
- **FR-019** Uma janelinha por vez, em todas as telas. Fecha com Esc, clique fora (em qualquer tela; o clique
  não passa pro app de baixo, igual ao menu), clique no mesmo ícone e antes do bloqueio de tela. Nunca fecha
  por tempo nem por perder o foco.
- **FR-020** Com uma aberta, clicar noutro gatilho ou apertar Tab / Shift+Tab (na ordem da barra, pulando o
  que não existe) faz a troca de aba do menu: conteúdo sai (133 ms), vazio (67 ms), a moldura desliza e muda
  de tamanho (150 ms, OutCubic), o conteúdo novo entra em cascata. A haste do ícone antigo sobe e a do novo
  desce.
- **FR-021** Teclado: ↑↓ movem a pipa (dá a volta), ←→ mudam o valor (medidor de 5 em 5), Enter ativa, Tab
  troca, Esc fecha. O mouse só move a seleção depois de se mexer. Aberta por atalho, a janelinha recebe o
  teclado; o foco nunca prende o ponteiro das outras telas.
- **FR-022** Com Reduce motion, abrir, trocar e fechar acontecem na hora; o texto da faixa não se digita.
- **FR-023** Depois de fechar, nenhuma superfície invisível fica por cima: o próximo clique chega no app de
  baixo, em qualquer tela. Matar o shell com uma janelinha aberta não deixa nada preso (omarchy #11061,
  #13382).
- **FR-024** As linhas de uma janelinha são as mesmas peças das linhas do SYSTEM; ligadas a um serviço (as
  janelinhas de estado da 023), usam o mesmo, e mexer numa muda a outra. O rodapé tem o atalho pra categoria
  (`SYSTEM › Sound ▸`, `SYSTEM › Top bar ▸`), que abre o menu nela.

**Bandeja**

- **FR-025** A bandeja mostra os itens (`SystemTray.items`), cada um num quadrado de `trayIconSize` px de jogo
  × `s` (proposta: 24; o plano fecha na galeria), alinhado à faixa das abas. Itens Passive ficam escondidos
  (caelestia #1964). **Limite conhecido** (dux #4151, end-4 #2000, end-4 #1510): um app que registrou o
  ícone num vigia que já não existe só reaparece se registrar de novo quando o vigia volta. A `check-021`
  reinicia o shell com o `sni-test` nos dois modos e com o `nm-applet` no ar, e o resultado vira fato aqui
  antes do código. *Resultado (sondagem T2, 06.12, `sondagem.md`): reiniciando o shell (TERM 3×, KILL 1×), o app
  que registra uma vez não volta; o que registra de novo quando o vigia aparece volta; o `nm-applet --indicator`
  volta. O limite conhecido vale como está escrito.*
- **FR-026** Clique esquerdo chama `activate()` (ou abre o menu, se o item for `onlyMenu`); direito abre o
  menu; meio chama `secondaryActivate()`; a roda chama `scroll()`. Vale na barra e na gaveta aberta.
- **FR-027** O menu do app é desenhado pelo shell na janelinha (sem faixa de título, a janela de escolha da
  013): linhas, separadores, caixas de marcar e de rádio, linhas apagadas e submenus, a partir do
  `QsMenuOpener`. O menu nativo do Qt (`display()`) não é usado.
- **FR-028** O menu abre colado embaixo do ícone (FR-017), cabe entre a barra e a borda de baixo e rola por
  linha inteira. ↑↓ andam, Enter escolhe, → ou ← abre o submenu (do lado que couber), Esc e clique fora
  fecham.
- **FR-029** A ordem dos ícones é estável: pelo `id` do app, não pela ordem em que registraram. O Repeater da
  bandeja, da gaveta e da TRAY usa o `id` como chave, nunca o índice (Dux v2.0.0, #3386).
- **FR-030** NeedsAttention ganha uma marca na cor `alert` (proposta: um quadradinho embaixo do ícone), sem
  piscar. Um item com NeedsAttention na gaveta fechada marca a setinha; um oculto não marca nada.
- **FR-031** Parar o mouse 500 ms num ícone mostra a dica: `tooltipTitle` (ou `title`) e `tooltipDescription`
  em texto puro. O texto só é lido quando a dica abre; a barra não tem binding no tooltip (noctalia #5292).
- **FR-032** Nenhuma chamada ao app trava a barra. Menu que demora mostra o anel; sem resposta em 3 s, "No
  answer from the app.". O relógio continua andando.
- **FR-033** Ícone que não carrega cai no quadrado do jogo com a inicial do app; nenhum erro de QML.
- **FR-034** Os ícones da bandeja seguem a opção Tray icons: Ink (o shader duotone do `AppIcon`, padrão,
  decisão do dono de 02.12) ou Original color.

**A gaveta**

- **FR-035** Cada app da bandeja tem um estado: Pinned (sempre à vista), Drawer (padrão de um app novo) ou
  Hidden. O estado fica guardado pelo `id` na pasta de estado do produto e vale depois de reiniciar e de
  atualizar.
- **FR-036** A barra mostra a setinha (o triângulo dos valores, 11 × 16 px de jogo) e, à direita dela, os
  fixados. A setinha existe sempre que houver ao menos um item na bandeja.
- **FR-037** Parar o mouse na setinha (proposta: 150 ms) abre a gaveta ali mesmo, pra esquerda, em ≈ 200 ms,
  os ícones entrando um a um (33 ms de diferença) e empurrando o que está à esquerda; a setinha vira `▸`. A
  gaveta recolhe em ≈ 135 ms depois que o mouse sai da setinha e da gaveta (proposta: 300 ms de folga). Fica
  aberta enquanto o menu de um ícone dela estiver aberto. Com Reduce motion, abre e fecha na hora.
- **FR-038** Clique na setinha abre a janelinha TRAY (decisão do dono: "clicar na seta abre a lista de
  gerenciar"): todos os apps da bandeja agora e os ocultos, cada um com `◂ Pinned ▸` / `Drawer` / `Hidden`;
  mudar o valor muda a barra na hora. Enter numa linha ativa o app; clique direito (ou →) abre o menu dele.
  A lista cabe na área e rola por linha inteira. SYSTEM › Top bar › Tray apps mostra as mesmas linhas.
  Clique esquerdo e clique direito na setinha abrem a TRAY (igual ao Omarchy; confirmado pelo dono em 03.12
  (e): "sim clique na seta abre a lista"). Segurar a gaveta aberta pelo clique não entra.
- **FR-039** A gaveta não é automática: um app nunca muda de estado sozinho, nem por largura. A gaveta só tem
  ícones de app; se um dia existir gaveta pra widgets, isso é da spec dos widgets (futura).
- **FR-040** A gaveta aberta é a única coisa da direita que pode empurrar os vizinhos; ela nunca encosta no
  bloco do centro (FR-005).

**Widgets**

- **FR-041** *Movido para a spec dos widgets (03.12 (e)).* O sistema de widgets (cada peça da direita com
  Bar / Drawer / Off em SYSTEM › Top bar) sai desta spec. Aqui, a direita é fixa: UPDATE (só com versão nova),
  a bandeja e os ícones de estado, que aparecem sempre que o hardware existe (FR-011) e não têm opção de
  esconder nem de ir pra gaveta.

**Mídia**

- **FR-042** a **FR-048**: *movidos para a spec dos widgets (03.12 (e))*, com a música. Os IDs ficam vagos
  aqui. A decisão do dono de 02.12 sobre as teclas de mídia (continuam na config da pessoa) segue valendo e
  está em "O que fica de fora".

**Clima**

- **FR-049** Com Weather On e um local (a cidade escolhida em City, ou a achada pelo IP em Automatic), o bloco do centro mostra, depois da hora, o ícone da
  condição (8 formas próprias em tinta) e a temperatura atual arredondada, com a unidade ("23°C"). −0 é
  mostrado como 0 (end-4 #3091). A dica diz a cidade, a condição por extenso e a hora da última atualização.
- **FR-050** A previsão vem do Open-Meteo (`api.open-meteo.com/v1/forecast`), a cada 15 min, e logo depois de
  escolher a cidade, de o Automatic achar um local, de trocar a unidade ou de ligar o Weather. Um pedido só por vez, pra todas as barras. Os
  dados da DATE (`daily=…`) vêm no mesmo pedido.
- **FR-051** SYSTEM › Top bar › City: a pessoa digita o nome; Enter busca no geocoding do Open-Meteo e mostra
  até 10 resultados (nome, região, país) numa lista que cabe na área e rola por linha inteira; a escolhida é
  guardada (nome, latitude, longitude, fuso) na pasta de estado do produto, e escolher uma cidade passa a
  Location pra City (FR-059). Nada é buscado enquanto a pessoa digita. O local achado pelo IP é guardado à
  parte e nunca escreve na cidade de City. A cidade é intocável: só a própria linha City troca ou apaga; outras opções, `settings reset` de
  outra linha, um update e reiniciar o shell não mexem nela, e a busca nunca troca a escolha por um palpite
  (dux #4107, noctalia #4003, caelestia #1048). Uma escrita que falha aparece na linha, não some calada
  (Ambxst #167).
- **FR-052** Com City e sem cidade, nenhum pedido sai (nem de previsão nem de IP); o lugar do clima mostra um
  traço, e o clique nele abre o menu em SYSTEM › Top bar com o cursor na linha City. Com Automatic e sem
  local (todos os serviços falharam e nada guardado), o traço tem a dica "Location not found." e o clique
  leva à linha Location.
- **FR-053** Sem rede ou com o serviço fora do ar, fica o último valor (guardado também pra próxima partida).
  Tentativas com espera crescente (1, 2, 4, 8 min, depois a cada 15). Depois de 1 h sem atualizar, o valor
  ganha a marca de "velho". O log tem no máximo um aviso por sequência de falhas e uma linha quando volta.
  Pedido sem resposta em 10 s desiste. Resposta estranha conta como falha.
- **FR-054** Units: °C (padrão) ou °F; a unidade vai no pedido (`temperature_unit`), sem conversão no shell.
- **FR-055** Weather: On (padrão) ou Off. Off tira o clima da barra e não faz pedido nenhum.
- **FR-056** Privacidade: os únicos hosts que o clima contata são `api.open-meteo.com` e
  `geocoding-api.open-meteo.com`, mais os serviços da cadeia de IP (FR-084), só com Location: Automatic. Os
  únicos dados enviados ao Open-Meteo são as coordenadas, as variáveis e a unidade (ou o nome digitado, na
  busca); aos serviços de IP, só o pedido em si, sem parâmetro (o IP vai pela própria conexão). Nenhum identificador, telemetria ou cookie guardado. User-Agent próprio e genérico, só com o nome e
  a versão do produto (ex.: `YoRHa-Shell/0.2`): o Open-Meteo devolve 403 pro User-Agent padrão do curl.
- **FR-057** Os endereços só mudam por `YORHA_WEATHER_URL`, `YORHA_GEOCODING_URL` e a variável da cadeia de
  IP (`YORHA_IPGEO_URLS`, nome final no plano), variáveis só de teste.
  Nenhuma opção do SYSTEM troca o host.
- **FR-058** A atribuição do Open-Meteo (CC BY 4.0) entra no `CREDITS.md` e numa linha de ajuda no fim da
  categoria Top bar ("Weather data by Open-Meteo.com (CC BY 4.0)."). Os serviços de IP da cadeia (FR-084)
  entram no `CREDITS.md` e no README (nome, link, termos de uso e o que recebem: o IP), na seção do clima.
- **FR-059** SYSTEM › Top bar › Location: **Automatic (padrão)** ou **City**. *Resolvido em 03.12 (d)
  (antiga pergunta 1: "b, como o Serpantinum").* Com Automatic, a linha mostra o local achado ("Porto Alegre,
  BR") e uma linha de ajuda curta: "Finds your city from your IP, sent to a location service." Enter na
  linha (com Automatic) faz `Locate again`: uma volta nova na cadeia. Com City, vale a cidade da linha City
  (FR-051) e nenhum pedido de IP sai do PC. Automatic é só o padrão da primeira vez (FR-074): quem escolheu
  City nunca volta sozinho pra Automatic, nem por update, nem por `settings reset` de outra linha, nem por
  falha de rede; só a própria linha Location muda isso. Trocar pra Automatic não apaga a cidade de City.

**Janelinhas da data e do UPDATE (US9)**

- **FR-060** Clique no relógio ou no clima (com local) abre a DATE, centrada: faixa com a data e o dia da
  semana; a grade do mês atual (segunda primeiro, hoje num quadrado de tinta); régua; a previsão de hoje e
  dos próximos 3 dias (glifo, máxima, mínima), a condição por extenso e a sensação térmica de hoje; no
  rodapé, a cidade (com "by IP" quando veio do Automatic) e "updated HH:mm". Sem local, a previsão vira a
  linha `Set your city ▸`. Navegar entre
  meses e eventos ficam pra feature do calendário (item 5 da fila). Se a parte da previsão for cortada, a
  DATE mostra só o mês; se a DATE inteira for cortada, o clique no relógio não faz nada.
- **FR-061** *Removido pelo dono em 03.12 (e)* ("o log ali some viu. muito feio. pode remover."): sem
  contador `LOG N` na barra e sem janelinha LOG. O LOG continua na aba LOG do menu, como hoje.
- **FR-062** Clique no selo UPDATE abre a UPDATE: "You have X.", a versão nova, até 3 linhas das notas,
  `Update now ▸` (a mesma ação do menu de hoje, 014/015) e `Notes ▸`.

**Janelinhas de estado (movidas para a 023)**

- **FR-063** a **FR-067**: movidos para a 023 (FR-001 a FR-005 de lá). Os IDs ficam vagos aqui.

**Ajustes, fixtures e limites**

- **FR-068** SYSTEM ganha a categoria Top bar, logo depois de Appearance, com: Top bar height e Bar contrast
  (as linhas de hoje, que saem de Appearance com as mesmas chaves, sem migração de valor), Window title
  (On/Off, padrão On), Tray (On/Off, padrão On), Tray icons (Ink / Original color, padrão Ink), Tray apps
  (FR-038), Open on, Popup triangles e Popup pace (FR-018), Weather (On/Off, padrão On),
  Location (FR-059), City (FR-051), Units (°C / °F, padrão °C) e a linha de ajuda do crédito (FR-058). Saíram em
  03.12 (e), com a música e os widgets: as linhas de lugar dos widgets (Now playing, Network, Bluetooth,
  Sound, Power, Keyboard layout, Status) e Cover. Não há linha de LOG na Top bar.
- **FR-069** Os serviços de bandeja, clima e estado aceitam fixture (domínios `tray`, `weather` e `status`),
  nos dois perfis. Com fixture, nada é lido do D-Bus, nenhum comando sai pros apps ou
  pro sistema e nenhum pedido de rede sai (nem de IP: a fixture `weather` traz o local).
- **FR-070** Nada desta spec chama `hyprctl` nem o compositor direto, instala pacote ou edita config da
  pessoa. Nenhuma dependência nova obrigatória (a bandeja vem no Quickshell 0.3.2; o estado vem dos
  serviços da 019; o pedido HTTPS usa o que o Qt ou o sistema base já têm).
- **FR-071** Sem som de digitação (também na linha City); o anel `Loading_Circle` é a única animação de
  carregar (busca de cidade, menu que demora); texto cortado rola. (A senha do Wi-Fi e as listas de redes e
  aparelhos estão na 023.)
- **FR-072** Nenhum erro ou aviso de QML no `ui.log` em todos os cenários acima, incluindo app que some no
  meio, menu que não responde, serviço de estado parado e clima sem rede (fora o aviso único da FR-053 e o
  da cadeia de IP da FR-084, marcados `expected-warn`). Os estados vazio e de erro são desenhados; nenhum texto na tela é "undefined",
  "NaN", "null" ou vazio no lugar de um valor (caelestia #1559).
- **FR-073** Cada janelinha, a dica e a lista de cidades nascem num `LazyLoader`: só existem enquanto
  abertos e são destruídos ao fechar. As imagens (ícones) usam um cache limitado (serpantinum #505).
- **FR-074** O produto decide pela pessoa só na primeira vez: o estado inicial de cada app (Drawer) vale até
  ela mudar. Um update nunca reescreve o que ela escolheu (estado dos apps, Location, cidade, opções da Top
  bar). Location: Automatic vale só pra quem nunca
  escolheu.

**Widget STATUS e a janelinha de monitoramento (US11)**

- **FR-075** a **FR-083**: *movidos para a spec dos widgets (03.12 (e))*, com o widget STATUS. Os IDs ficam
  vagos aqui.

**Localização automática do clima (pergunta 1, 03.12 (d))**

- **FR-084** Location: Automatic acha o local pelo IP **uma vez por partida do shell**, quando a pessoa
  escolhe Automatic e no `Locate again` (FR-059); se achar o local de novo quando a rede volta é preciso, o
  plano decide (no máximo uma volta por retorno da rede). A volta pergunta aos serviços **em sequência**, só
  HTTPS e sem chave: proposta `ipapi.co`, depois `ipwho.is`; o `ipinfo.io` é alternativa a avaliar no plano;
  o `ip-api.com` fica de fora (o grátis é só HTTP). Cada serviço tem tempo limite curto (5 s, como o
  Serpantinum; o plano pode ajustar); erro, limite (429), JSON quebrado, falta de coordenadas ou coordenadas
  fora da faixa contam como falha e passam pro próximo; a volta para no primeiro que responde bem. O
  resultado (cidade, região, país, latitude, longitude, fuso e o serviço) fica guardado na pasta de estado
  do produto e é usado quando todos falham; ele só é trocado por uma resposta boa. A previsão usa as
  coordenadas achadas direto, sem a busca de cidades. Um pedido de IP só por volta, pras duas barras; nunca
  dois ao mesmo tempo. Mesma regra de log da FR-053: um aviso por sequência de falhas. User-Agent do produto,
  sem cookie guardado. Com City, Weather: Off ou fixture, nenhum pedido de IP sai.

### Key Entities

- **Bloco do centro:** relógio e clima, com caixa de largura fixa, centralizado na tela.
- **Ícone de estado:** tipo (layout, rede, Bluetooth, som, bateria), estado atual, se o hardware existe, a
  janelinha que abre e a categoria do SYSTEM correspondente.
- **Janelinha:** tipo, gatilho (ícone ou bloco), monitor, caixa, fase da animação, linhas.
- **Item da bandeja:** um app que publicou um StatusNotifierItem. Tem `id` (a chave do estado e da ordem),
  nome, ícone, status, dica, talvez um menu, e o estado Pinned / Drawer / Hidden.
- **Menu do app:** uma árvore de linhas (texto, ícone, separador, marcar, apagada, submenu) que o app manda
  por D-Bus e pode mudar enquanto aberto.
- **Cidade:** nome, região, país, latitude, longitude e fuso, escolhida na busca (City).
- **Local achado pelo IP:** os mesmos campos, mais o serviço que respondeu e a hora; o último fica guardado,
  à parte da cidade de City.
- **Leitura do clima:** temperatura, unidade, código WMO, dia ou noite, hora da leitura e a previsão de 4
  dias. A última fica guardada.
- Widget, Player, Leitura de uso e GPU foram com a música e o STATUS para a futura spec dos widgets.
- **Escolhas guardadas:** o estado de cada app da bandeja por `id`, a Location, a cidade, o último local
  achado pelo IP, a última leitura do clima e as opções da Top bar, na pasta de estado do produto.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001** Em 1920×1080, 2048 lógicos (perfil hidpi) e 2560×1440, o centro do bloco do meio fica a ± 1 px
  físico do centro da tela, e a caixa dele é idêntica em todos os casos da US1 (título, áreas, 0 a 12 ícones,
  gaveta aberta e fechada, UPDATE com e sem, segundos).
- **SC-002** Nos três tamanhos, com 5 áreas, bateria, Bluetooth, dois layouts de teclado, UPDATE e 2 apps
  fixados de 12: com a gaveta fechada, nenhuma caixa do `hud dump` se sobrepõe, tudo aparece sem corte e
  `widthFit` = 1. Com a gaveta aberta, os 12 ícones aparecem nos três tamanhos; em 1366, o número à vista
  bate com a tabela de "O espaço" (± 1); o `widthFit` continua 1 em todos. Nenhuma leitura de CPU ou RAM nem
  contador LOG no dump.
- **SC-003** Um item de bandeja aparece e some em até 1 s depois de o app registrar ou sair (`hud dump` a
  cada 100 ms). Com 6 itens, um trocando ícone e status a cada segundo e outro trocando o tooltip a cada
  segundo: nenhum ícone muda de caixa e a barra não redesenha pelo tooltip (rajada do `lab/burst`).
  Reiniciando o shell com o `sni-test` nos dois modos e o `nm-applet`, o resultado de cada um fica
  registrado (FR-025).
- **SC-004** O menu do app abre em até 150 ms (até o papel; a montagem continua depois) quando o app responde
  na hora, e o anel aparece em até 150 ms quando não responde. Com um menu que nunca responde, o relógio
  continua mudando a cada segundo. Com duas telas, a segunda em x ≠ 0, o menu abre a 6 ± 2 px da barra e
  horizontalmente centrado no ícone ou encostado na margem daquela tela.
- **SC-005** *Movido para a spec dos widgets (03.12 (e)), com a música.*
- **SC-006** Clima: com o `weather-fake`, o valor aparece em até 2 s depois de escolher a cidade; em 1 h,
  saem exatamente 4 pedidos de previsão; com City sem cidade ou com Weather Off, 0 pedidos (de previsão e de
  IP) em 30 min. Com Automatic e o `ipgeo-fake` normal, o valor aparece em até 3 s depois de o shell subir,
  com exatamente 1 pedido de IP por partida (5 partidas, 5 pedidos; nenhum nos 4 refrescos de 1 h). Com City
  escolhida, 0 pedidos ao `ipgeo-fake` em 30 min, duas partidas e 5 trocas de outras opções; o log do
  servidor nunca mostra outro dado além de coordenadas, variáveis e unidade (ou o nome, na busca), e o
  User-Agent é o do produto em todos. Depois de mudar 5 outras opções da Top bar, `settings reset` numa delas
  e reiniciar o shell duas vezes, a cidade é a mesma e a Location continua City. Com −0,3, a barra mostra
  "0°C".
- **SC-007** Clima sem rede por 2 h: o último valor fica, a marca de "velho" aparece depois de 1 h, o
  `ui.log` tem 1 aviso só, e quando o servidor volta o valor novo aparece em até 1 min depois da tentativa
  seguinte.
- **SC-008** Todo menu e lista desta spec (menu de 40 linhas, TRAY com 12 apps, resultados da busca de
  cidade; redes e aparelhos foram pra 023) mostra a primeira e a última linha inteiras depois de ir ao fim
  pelo teclado e pela roda (`cut` e `cutBottom` falsos).
- **SC-009** `check-021` PASS nos perfis 1080 e hidpi; check-003, check-019 e as checks da barra sem FAIL novo
  (as que conferem as leituras e a posição do relógio são atualizadas pro layout novo, e a mudança fica no
  plano); `ui.log` sem WARN/ERROR novo.
- **SC-010** Homologação do dono, depois da release que trouxer a spec: os apps de bandeja dele na gaveta e
  fixados, com o menu funcionando; o clima da cidade dele no centro; volume,
  rede e bateria pelos ícones.
- **SC-011** Memória: num teste longo da `check-021` (1 h; 500 ciclos de abrir e fechar cada janelinha, o
  menu da bandeja e a gaveta), o RSS do shell no fim fica a no
  máximo 10% (ou 20 MB, o que for maior) do RSS depois do primeiro ciclo, e com tudo fechado o `hud dump` diz
  que nenhuma janelinha existe (serpantinum #505). Medido no `lab/perf`.
- **SC-012** Janelinha: o papel aparece em até 450 ms depois do clique (160 + 100 + 300 ms com folga, sem
  Reduce motion) e na hora com Reduce motion; a troca entre duas leva até 400 ms; os pixels fora do cartão
  ficam iguais aos de antes de abrir (nada escurece). Medido com `lab/burst`.
- **SC-013** Robustez da janelinha: 500 ciclos de abrir, trocar e fechar, alternando as duas telas; depois de
  cada fechamento, um clique de teste chega no app de baixo, nas duas telas. Matando o shell com uma aberta,
  o clique seguinte chega no app. Bloqueando a tela com uma aberta, ela fecha antes do bloqueio.
- **SC-014** Gaveta: o hover na setinha começa a abrir em até 200 ms e termina em até 250 ms depois disso; a
  gaveta recolhe em até 500 ms depois de o mouse sair (folga + animação); com um menu de app aberto, ela
  não recolhe. Medido com `hud dump` a cada 50 ms.
- **SC-015** Ícones de estado: cada mudança de estado da FR-010 aparece em até 1 s; a roda no som muda o
  volume em passos de 5 em 10 entalhes sem perder nenhum; no perfil sem bateria e sem Bluetooth, os dois
  ícones não existem no dump.
- **SC-016** a **SC-019**: *movidos para a spec dos widgets (03.12 (e))*, com o widget STATUS.
- **SC-020** Cadeia de IP: com o primeiro serviço do `ipgeo-fake` em erro, o clima do segundo aparece em até
  3 s; com o primeiro lento, em até 8 s (tempo limite + resposta); com todos fora do ar e um local guardado,
  o clima do local guardado aparece em até 12 s, com 1 aviso só no `ui.log`; sem local guardado, o traço e
  `no-location`. Nunca há dois pedidos de IP ao mesmo tempo (log do `ipgeo-fake`).

## Assumptions

- Apps comuns de bandeja (Steam, Discord, EasyEffects) publicam SNI.
- Os serviços da 019 e da 020 (Sound, Network, Bluetooth, Power) cobrem o que os ícones de estado precisam;
  o que faltar (o tempo restante da bateria, pra dica do ícone) é acrescentado neles, não lido à parte. O
  que as janelinhas de estado pedem a mais está listado na 023.
- O Open-Meteo continua grátis e sem chave pra uso não comercial, com limite bem acima de 96 pedidos por dia.
  Se mudar, o clima cai no caso "serviço fora do ar" sem quebrar nada.
- Os serviços de IP da cadeia (`ipapi.co`, `ipwho.is`) seguem com plano grátis, sem chave e por HTTPS, com
  limite bem acima de um pedido por partida. Se um deles cair ou fechar, a cadeia passa pro próximo; se
  todos, vale o local guardado ou a pessoa usa City. Os limites e os termos de uso (inclusive uso num app
  open source) o plano confere antes do código.
- A imagem do lab pode ganhar `python-gobject` (ou equivalente) pros programas de teste; isso é do lab, não
  do produto.
- A barra continua uma faixa só, sem segunda linha.
- As larguras estimadas (clima, ícones, setinha, layout do teclado, UPDATE) são confirmadas na galeria antes do
  código; a tabela de "O espaço" é refeita com os números medidos no plano.
- O código só começa depois da 0.1.0 (regra "release primeiro").

## O que fica de fora

- Alertas de clima, radar, qualidade do ar, várias cidades, previsão por hora.
- Localização pelo GPS ou pelo Wi-Fi (geoclue).
- O `ip-api.com` (o plano grátis só responde por HTTP) e qualquer serviço de IP que peça chave.
- Achar o local pelo IP de tempos em tempos durante a sessão (só na partida, no `Locate again` e, se o plano
  decidir, quando a rede volta).
- Bandeja XEmbed (apps antigos, Wine).
- Teclas de mídia: continuam na config da pessoa.
- OSD ou transmissão do Pod na troca de faixa e na roda do volume.
- A música (widget, janelinha MEDIA, MPRIS), o sistema de widgets (Bar / Drawer / Off) e o widget STATUS
  com a janelinha de monitoramento: futura spec dos widgets (ver a seção no fim).
- O LOG na barra (contador e janelinha): removido pelo dono; o LOG fica na aba LOG do menu.
- Volume por app (ideia CS-25, do mixer).
- Navegar entre meses, eventos e agenda na DATE (feature do calendário, item 5 da fila).
- As janelinhas SOUND, NETWORK, BLUETOOTH e POWER: spec 023.
- Medidores de uso na barra e a opção Meters.
- Fundo escurecido na janelinha (o dono pediu sem; não vira opção).
- Clima na tela de bloqueio.
- Abrir janelas de apps ou mudar de área pelo compositor a partir da bandeja.
- Os atalhos de teclado pra cada janelinha: o plano escolhe as teclas, no arquivo que a pessoa inclui.

## Clarifications

### Session 2026-12-02 (respostas do dono)

- Q: Medidores de uso na barra? → A: Não. "Isso era útil mais pra quando estávamos testando." CPU e RAM saem;
  volume e bateria viram ícones de estado.
- Q: O que entra no lugar? → A: Ícones de estado com "pequenas janelas com a mesma animação do menu só que
  sem o fundo escuro".
- Q: Ícones da bandeja em tinta ou nas cores dos apps (antiga pergunta 2)? → A: Tinta, na bandeja e nos de
  estado. Original color fica como opção, não como padrão.
- Q: A música? → A: É um widget que a pessoa adiciona e remove. (Em 03.12 (e), foi para a futura spec dos
  widgets.)
- Q: O que cede quando a direita aperta (antiga pergunta 4)? → A: A pergunta caiu com as leituras. O que não
  cabe fica atrás de uma setinha que expande, como no Omarchy, no lugar do `+N`. Passar o mouse revela a
  gaveta no lugar; clicar na seta abre a lista de gerenciar. Não é automático por largura.
- Q: Teclas de mídia (antiga pergunta 5)? → A: Ficam na config da pessoa.
- Q: Painel da mídia nesta spec (antiga pergunta 3)? → Sem resposta explícita; o protótipo aprovado como
  direção inclui a MEDIA. Fica como P2 (US8). (Em 03.12 (e), foi com a música para a futura spec dos
  widgets.)

### Session 2026-12-03 (reescrita)

Renumeração (antigo → novo): FR-001–004 → FR-001–004; FR-005 (cede, leituras compactas) → FR-005 reescrito;
FR-006 → FR-006; FR-007 → FR-007 ampliado; FR-008 → FR-025; FR-009 → FR-026; FR-010 → FR-027; FR-011
(`+N`) → sai, vira FR-035 a FR-040; FR-012 → FR-017 e FR-028; FR-013 → FR-029; FR-014 → FR-030; FR-015 →
FR-031; FR-016 → FR-032; FR-017 → FR-033; FR-018 → FR-034; FR-019 (Hidden icons) → FR-035 e FR-038;
FR-020–025 → FR-042–047; FR-026 → FR-041 e FR-048; FR-027–036 → FR-049–058; FR-037 (cartão de previsão) →
FR-060; FR-038 → FR-068; FR-039–043 → FR-069–073. Novos: FR-008 (sem medidores), FR-009–015 (ícones de
estado), FR-016–024 (a janelinha), FR-059 (Location), FR-061–067 (LOG, UPDATE e janelinhas de estado),
FR-074 (só na primeira vez). US antigas: US1 → US1; US2 → US2; US6 (`+N`) → US3 (gaveta); US3 → US4; US4 →
US5; US5 → US8; US7 → US9 (DATE); US8 → US10. Novas: US6 e US7. SC-012 a SC-015 são novos.

Separação (03.12, depois da reescrita): a US7 e os FR-063 a FR-067 foram para a 023 e ficam como lacunas
aqui, sem renumerar o resto; a tabela de origem (021 → 023) está na própria 023.

- Q: As janelinhas de som, rede, Bluetooth e energia ficam nesta spec ou viram a 023? → A: Viram a 023 (o dono
  delegou a decisão ao coordenador, que escolheu separar). Ficam aqui a peça da janelinha e os ícones de
  estado, que até lá abrem o SYSTEM.

### Session 2026-12-03 (c) (resposta do dono à pergunta 2)

O dono viu uma página com as duas saídas: (a) a opção Meters desligada mais um cartão STATUS no menu, e (b)
sumir de vez.

- Q: Pra onde vão CPU e RAM? → A: "Na real é bom ter um widget pra mostrar a caixinha igual tu fez. Aí deixa
  a mesma animação do menu que a gente conversou pra aparecer a modal do monitoramento. Adiciona também um
  monitoramento de carga de uso da GPU se possível." Leitura do coordenador: nada de barrinhas na barra nem
  opção Meters; um widget STATUS (ícone de tinta, sem número) abre a janelinha STATUS (a peça comum, FR-016
  a FR-024) com a caixinha: CPU, RAM, GPU quando der pra ler, e disco. Não há cartão no menu. Viraram a
  US11, os FR-075 a FR-083 e as SC-016 a SC-019; o FR-008 aponta pra eles.
- Q: O widget vem ligado? → A: Não respondido; o coordenador escolheu Off, pela barra limpa de 02.12. Pode
  mudar.
- Q: E a GPU Intel, que não dá porcentagem sem root? → A: Fica pro plano (FR-082), com a regra de nunca
  mostrar número que não seja o que diz ser; até lá, a linha some.

Em 03.12 (e), o widget STATUS inteiro (US11, FR-075 a FR-083, SC-016 a SC-019) foi para a futura spec dos
widgets; as respostas acima valem lá.

### Session 2026-12-03 (d) (resposta do dono à pergunta 1)

A pergunta oferecia (a) só a cidade digitada em City e (b) além disso Location: Automatic, pelo IP; a
recomendação do coordenador era (a).

- Q: Como o clima sabe a cidade? → A: "b", como o Serpantinum. Leitura do coordenador: Automatic é o padrão,
  e City fica como a outra saída da linha Location (FR-059, FR-084). Referência conferida no código do
  Serpantinum (ilyamiro/serpantinum, master d3dff6d, versão 2.7.1, 03.12): clima pelo Open-Meteo sem chave
  (antes usava o OpenWeather com chave e largou); local automático por IP tentando serviços em sequência
  (`ipapi.co`, depois `ip-api.com`, depois `ipwho.is`), 5 s cada; local manual também existe; o local fica
  salvo nas configurações e é reaproveitado.
- Q: Por que não copiar a cadeia do Serpantinum inteira? → A: O `ip-api.com` grátis só responde por HTTP, e
  a spec só aceita HTTPS. A proposta é `ipapi.co` e `ipwho.is`, com o `ipinfo.io` como alternativa a avaliar
  no plano.
- Q: E a privacidade? → A: O IP vai a um serviço de fora só com Automatic; a linha diz isso em uma frase, o
  README e o `CREDITS.md` listam os serviços, e quem escolhe City não manda pedido de IP nenhum. Quem
  escolheu City nunca volta sozinho pra Automatic (FR-074).

### Session 2026-12-03 (e) (o dono olhando a página de aprovação)

- Q: E o contador LOG na barra? → A: "o log ali some viu. muito feio. pode remover." Saem o `LOG N` (e o
  `DND N`) e a janelinha LOG (FR-061, US9 cenário 3). O LOG continua na aba LOG do menu, como hoje (FR-015).
- Q: E a música (widget, MEDIA)? → A: "o negócio da música vira widget cara. já conversamos. isso é opcional
  e outro teste até em uma outra atividade, onde vamos tratar especificamente dos widgets". Saem a US4, a
  US8, os FR-042 a FR-048, a SC-005, o `mpris-fake`, o domínio `media` e as armadilhas e casos de borda da
  mídia, para a futura spec dos widgets.
- Q: Widgets em Drawer (o item a confirmar)? → A: "não acho tão interessante decidir sobre os widgets agora.
  depois vemos sobre." Sai o sistema de widgets inteiro (FR-041, US10 cenários 2 e 3) e, com ele, o widget
  STATUS (US11, FR-075 a FR-083, SC-016 a SC-019), para a mesma futura spec. O Drawer de widgets não está
  decidido; a gaveta desta spec é só de apps (FR-039). A barra fica sem medidores e sem STATUS por enquanto.
- Q: Clique na setinha (o outro item a confirmar)? → A: "sim clique na seta abre a lista". Confirmado o que a
  spec já propunha: clique esquerdo e direito na setinha abrem a TRAY (FR-038).

Os IDs que saíram ficam como lacunas ("movido para a spec dos widgets" ou "removido pelo dono"), sem
renumerar. O texto completo está em `para-spec-widgets.md`, nesta pasta.

### Session 2026-12-03 (f) (aprovação)

- Q: A spec está aprovada? → A: "specs têm minha aprovação. depois de usar no dia a dia eu vejo ajustes."
  Aprovada em 03.12.2026; os ajustes vêm depois do uso no dia a dia. Código só depois da 0.1.0.

### Itens pro plano (não bloqueiam; não há item a confirmar com o dono)

- **Tempos da gaveta** (150 ms de espera, 300 ms de folga ao sair) e o número de ícones por linha das
  janelinhas: a galeria confirma.
- **Open on: Hover** e as opções de triângulos e ritmo existem pela regra "alternativas viram opção", com o
  padrão recomendado; ficam assim até o dono pedir o contrário.
- **Clima, pro plano:** os serviços de IP da cadeia e a ordem (`ipapi.co`, `ipwho.is`; avaliar o
  `ipinfo.io`): os limites do plano grátis, os termos de uso (se permitem uso num app open source e o que
  pedem de crédito), o formato do JSON de cada um e se algum recusa o User-Agent do produto; o tempo limite
  exato (5 s proposto); se o shell acha o local de novo quando a rede volta (FR-084); o texto final da
  linha de ajuda da Location.
- **Larguras medidas na galeria** (clima, ícones, setinha, layout do teclado, UPDATE): a tabela de "O espaço"
  é refeita com elas.
- **FR-025:** o resultado da sondagem de reiniciar o shell com apps de bandeja já no ar.

## Perguntas pro dono

Nenhuma. As perguntas 1 (localização do clima) e 2 (CPU e RAM) foram respondidas em 03.12 (d) e (c), e os
dois itens a confirmar (widgets em Drawer; clique na setinha) foram resolvidos em 03.12 (e): ver
Clarifications. O que resta são os itens pro plano, acima.

## Vai para a spec dos widgets (futura)

A futura spec dos widgets (ainda sem número) trata as peças opcionais da barra. Saíram desta spec em 03.12
(e). O texto completo, copiado sem edição da versão anterior, está em `para-spec-widgets.md`, nesta pasta;
abaixo, o resumo de cada item, com as decisões do dono que já valem.

**Decisões do dono que valem lá:** a música é um widget que a pessoa adiciona e remove (02.12); sem
medidores de uso na barra, ícones em tinta (02.12); STATUS é um ícone de tinta sem número na barra, que abre
uma janelinha com a animação do menu e sem escurecer, com CPU, RAM, GPU (só quando legível sem acordar uma
placa dedicada suspensa) e disco (03.12 (c)); o Drawer (widget dentro da gaveta da bandeja) **não está
decidido** (03.12 (e)).

**O sistema de widgets**
- **FR-041** Cada peça da direita (Now playing, Network, Bluetooth, Sound, Power, Keyboard layout, Status)
  com lugar em SYSTEM › Top bar: Bar / Drawer / Off. Decidido só o "adicionar e remover" (Bar / Off) da
  música; Drawer em aberto. UPDATE ficava sempre na barra.
- **FR-039 (parte)** Widgets em Drawer apareceriam na gaveta depois dos ícones de app e abririam a
  janelinha deles dali. Depende do Drawer.
- **FR-068 (parte)** As linhas de lugar dos widgets e a linha Cover (capa em Ink / Original color) na Top
  bar.
- **FR-074 (parte)** O lugar inicial de cada widget vale até a pessoa mudar; update não reescreve.
- **US10 cenários 2 e 3** Música em Drawer aparece na gaveta e abre a MEDIA dali; Bluetooth em Off some
  da barra.

**A música**
- **US4 / FR-042 a FR-044** Widget com botão ▶/❚❚ em tinta e "Artista — Faixa" num texto que rola (máximo
  260 px de jogo); some sem player ou com todos parados; nunca "Unknown"; o player mostrado só muda por
  escolha ou quando o atual para ou some. Proposta antiga: no começo da direita, antes do UPDATE.
- **US8 / FR-045 a FR-047** Janelinha MEDIA: capa (Ink ou Original color), título, artista, álbum,
  progresso clicável (seek), anterior / play-pause / próxima, escolha do player, `raise()`; o progresso só é
  acompanhado com ela aberta.
- **FR-048** Música sem Center (o centro é do relógio e do clima); teclas de mídia na config da pessoa
  (decisão de 02.12, que continua valendo também aqui).
- **SC-005** Play/pause em até 300 ms; CPU no máximo +1 ponto com player tocando e MEDIA fechada; outro
  player emitindo eventos não rouba o widget; seek sem voltar; smoke com Firefox e Chromium.
- **Lab:** `mpris-fake` (players falsos com os modos das armadilhas) e `playerctl` na imagem do lab;
  domínio de fixture `media`; campo `media` do `hud dump`.
- **Armadilhas:** seis da mídia (pulo de player, posição em laço, seek que volta, capa, artista tarde,
  navegador "Unknown").
- **Espaço:** a música ia de ≈ 107 px (texto no mínimo de 120 px de jogo) a ≈ 205 px (máximo de 260).

**O widget STATUS**
- **US11 / FR-075 / FR-076** Ícone de tinta, glifo próprio, sem número na barra (≈ 23 px como um ícone de
  estado), padrão Off (escolha do coordenador); clique abre a janelinha STATUS, a peça comum.
- **FR-077 / FR-078** Linhas CPU, RAM, GPUs e DISK, cada uma com rótulo, barrinha e porcentagem; leitura de
  2 em 2 s só com ela aberta; fechada, nada é lido.
- **FR-079 a FR-082** GPU: uma linha por placa; antes de qualquer leitura olha o `runtime_status` e, se
  `suspended`, mostra `Asleep` sem acordar a placa; AMD por `gpu_busy_percent`; NVIDIA por `nvidia-smi`
  (opcional, uma chamada por vez, tempo limite); Intel sem porcentagem sem privilégio (frequência rotulada ou
  esconder, para o plano); nunca um número que não seja o que diz ser.
- **FR-083** Campo `usage` do `hud dump`, fixture `usage`, variáveis só de teste pro `/sys` e o
  `nvidia-smi`.
- **SC-016 a SC-019** Tempo de abrir igual às outras janelinhas; zero leituras e chamadas com ela fechada;
  GPU dormindo continua dormindo; memória estável em 2 h.
- **Lab:** árvore `sysfs` falsa, `nvidia-smi` falso, `stress-ng`, `inotifywait`.

**Não vai para a spec dos widgets:** o LOG na barra (contador `LOG N`, `DND N` e a janelinha LOG, FR-061)
foi removido pelo dono. O texto que saiu está no fim do mesmo arquivo de apoio, só como registro.
