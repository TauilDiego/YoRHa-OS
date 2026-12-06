# Research: barra nova

Leitura da spec, do código na `main` (`shell/hud/Hud.qml`, `shell/popup/`, `shell/services/{Audio,SysAudio,Network,Bluetooth,
Battery,SysPower,Osd,Updater,Lock,Compositor}.qml`, `shell/settings/`, `shell/ds/`, `system/hypr/yorha-shell.lua`) e do que a spec
já leu dos `.qmltypes` do Quickshell 0.3.2. O que se diz aqui do Quickshell, do D-Bus e dos serviços de fora é leitura: **não prova
nada** no sentido do princípio IV. Cada ponto que importa vira uma sondagem da frente 0, registrada em `sondagem.md` antes do código.

## R1. O centro fixo e a conta do espaço (FR-001 a FR-005, SC-001, SC-002)

**Hoje:** o título é centrado entre as abas e as leituras (`title.half`), e as leituras, o UPDATE, o LOG e o relógio ficam num
`Row` à direita. O `widthFit` encolhe a barra inteira quando a soma passa da tela, e a `fitKey` reinicia a conta quando o que a
barra tem muda.

**Decisão:** o bloco do meio é posto em `round(width/2 − w/2)` (alinhado à grade física com `Tokens.snap`), e os lados se ajustam a
ele, nunca o contrário. A largura `w` é fixa pro conteúdo: a caixa do relógio é a do texto mais largo possível na fonte e na escala
(um `Label` invisível com `8888.88.88` e `88:88:88`, como o `widest` do `ReadingView` de hoje faz com "100"), e a do clima é a de
`−88°F` mais o glifo. Assim os segundos, a temperatura e a gaveta nunca mexem no centro. A esquerda vai da margem até
`centro.x − vão`; o título encolhe com reticências e some quando sobram menos de 18 px. A direita ancora na margem direita; a
gaveta aberta só pode crescer até `centro.x + w + vão` e mostra os ícones que cabem.

O `widthFit` fica, como último recurso, mas a `fitKey` passa a ser calculada com a gaveta fechada: abrir a gaveta nunca encolhe a
barra (FR-005, US1.6). Em 1366 sobram ≈ 92 px pro título, e as abas sozinhas cabem; o `widthFit` só entra com muitas áreas.

**Alternativas rejeitadas:** `RowLayout` com espaçadores (o centro anda quando um lado cresce); centro entre os vizinhos (é o que a
spec proíbe).

**Medido (sondagem G, 06.12):** o centro tem 355 px, não 332 (data + hora 244, vão 18, clima 93: glifo 17 + 6 + a caixa de `−88°C`
de 70 px); em 1366 sobram 80 px pro título (não 92); a direita cheia tem 359 px e, aberta, a gaveta mostra 5 ícones em 1366, 17 em
1920, 19 em 2048 e 31 em 2560 (tabela em "O espaço" da spec). Os mesmos números nos perfis 1080 e hidpi (`s` = 0,7021).

## R2. A janelinha: peça nova, não o `PopupFrame` (FR-016 a FR-024, SC-012, SC-013)

**Hoje:** `PopupWindow` + `PopupFrame` são o menu de pausa e o seletor de papel de parede: painel de 1612 × 908 px de jogo,
escurecer em volta, abas, rodapé com dicas, vinheta, a abertura de 013 (grade, triângulos, montagem) e a troca de aba. A grade e os
triângulos já moram num componente separado, o `TriangleReveal` (shader `triangles.frag.qsb`), que recebe `target`, `panelW/H`,
`mode`, `elapsed`, `duration` e `seed`.

**Decisão:** a janelinha é um cartão novo (`BarPopupCard.qml`) que reaproveita o `TriangleReveal` e as peças do `ds` (`PageHeader`
pra o título digitando, `Rule`, `OptionRow`/`ListItem`, `LoadingRing`, `KeyHints` não: o rodapé é só o atalho). O relógio da
abertura segue o mesmo desenho do `PopupFrame` (um `NumberAnimation` em `openT`, `trisEnd`, `level(start, dur)`), copiado e
encolhido, sem o escurecer, sem abas e sem o `morph` de tela cheia. A troca entre janelinhas é a troca de aba (`tabOut` 133, `tabGap`
67) mais o deslize da moldura (150 ms, OutCubic), que é novo.

Por que não estender o `PopupFrame`: ele tem 616 linhas de comportamento afinado na 013 e na U13 (o primeiro quadro, o menu feito
escondido), e a janelinha não usa metade (escurecer, abas, `presentation`, `fullInset`, vinheta). Mexer nele pra servir os dois
arrisca o menu; a 023 e a futura spec dos widgets vão usar o cartão novo.

**Janela e cliques:** uma `PanelWindow` por tela (`Variants`), camada `Overlay`, transparente, num `LazyLoader`. A da tela da
janelinha desenha o cartão; todas pegam o clique fora e não deixam passar (FR-019). A máscara de entrada tira a faixa da barra: a
barra é de outra janela (camada `Top`) e continua recebendo hover (gaveta, dica) e cliques. Um clique num outro gatilho troca
(FR-020); um clique em qualquer outro lugar da barra fecha a janelinha e faz o que faria (mudar de área, por exemplo). Fora da barra
e do cartão: fecha e não passa. Sondagem J1.

**`LazyLoader` e o tempo:** o menu de pausa passou a ficar feito e escondido (U13) porque nascer custava quadros. A FR-073 pede que
cada janelinha só exista aberta. A sondagem J4 mede do clique ao papel com a camada nascendo fria. Se passar de 450 ms (SC-012),
a saída proposta é manter a **camada** feita e escondida (sem superfície mapeada, como o menu) e destruir só o **conteúdo**, o que
ainda cumpre a FR-073 ("cada janelinha … nasce num `LazyLoader`") e a SC-011 (o dump diz que nenhuma janelinha existe). Isso vira
pergunta ao dono só se nem assim couber.

**Teclado:** o menu usa `Exclusive`. Pra janelinha aberta por clique, `OnDemand` deixaria o app de baixo com o teclado até a
pessoa clicar no cartão, e o Esc não fecharia. A J1 testa os dois; a escolha esperada é `Exclusive` na tela da janelinha (o clique
fora já fecha, então nada fica preso) e `None` nas outras.

**Alternativas rejeitadas:** `PopupWindow` do Quickshell (xdg-popup ancorado na barra): fecha sozinho ao perder o foco (a FR-019
proíbe), não pega clique noutra tela e não deixa a troca deslizar entre ícones. Uma janela só sobre todas as telas: o layer-shell é
por tela.

**Medido (sondagens J1, J2, J4, 06.12):** J1 confirma `Exclusive` na tela da janelinha: só com ele o Esc fecha sem clicar antes; o
clique fora (na mesma tela ou noutra) fecha e não chega ao app, e o da faixa da barra chega à barra; `kill -9` não deixa camada nem
teclado preso. J4: a camada nasce no `LazyLoader` em ≤ 68 ms (escala 1) e ≤ 37 ms (1,25), papel em ≈ 330 ms: **fica o
`LazyLoader`**, a saída da camada escondida não é necessária. A camada precisa de `no_anim` (sem ele o Hyprland faz o fade da camada
nova): regra `yorha-bar-popup-noanim`, já no `yorha-shell.lua`. J2: o cartão fecha no mesmo instante do `Lock.covering` e nenhum
quadro mostra os dois. J3 (meio-triângulos) ficou inconclusiva na sonda; a frente B mede com o cartão real.

**Revisto pela frente B (06.12, J1 só tinha rodado na 0.57):** na 0.56.2 uma camada com teclado `Exclusive` recebe todo clique
de todas as telas (os de fora dela se perdem) e a máscara não deixa a faixa da barra de fora: o clique num gatilho fechava a
janelinha em vez de trocar, o Hover não abria e o clique na outra tela não fechava nem chegava ao app (FR-021). Ficou assim: a
janela começa sob a barra (margem de cima inteira em px lógicos e físicos), sem máscara; o teclado é `Exclusive` por 150 ms depois
de cada abertura ou troca e `OnDemand` depois (o Hyprland mantém o teclado na camada, então o Esc segue fechando sem clicar antes);
a placa do gatilho fica logo abaixo da borda da barra. O menu de pausa usa `Exclusive` em tela cheia e não sofre disso.

## R3. A bandeja no Quickshell (FR-025 a FR-034)

**O que a spec leu (0.3.2):** `SystemTray.items` com `id`, `title`, `status`, `category`, `icon`, `tooltipTitle`,
`tooltipDescription`, `hasMenu`, `menu`, `onlyMenu`; `activate()`, `secondaryActivate()`, `scroll(delta, horizontal)`,
`display(window, x, y)`; menus por `QsMenuOpener` (`children` de `QsMenuEntry` com `text`, `icon`, `isSeparator`, `enabled`,
`buttonType`, `checkState`, `hasChildren`, `triggered()`). O Quickshell vira o `StatusNotifierWatcher` se ninguém for.

**Decisões:**
- Ordem pelo `id` e `Repeater` com chave `id` (um `ListModel` mantido em sincronia por `id`, com `move`/`insert`/`remove`, nunca
  recriado), pra nenhum ícone pular (FR-029, Dux #3386).
- A dica lê `tooltipTitle`/`tooltipDescription` dentro de uma função chamada quando o `Timer` de 500 ms dispara; nenhuma
  propriedade da barra se liga a elas (FR-031, noctalia #5292).
- O `icon` vem como URL `image://…`; o `AppIcon` do `ds` já aplica o shader duotone (Ink) e tem `fallback`. Tamanho fixo
  (`sourceSize`) pra o cache não crescer (FR-073).
- `display()` nunca: o menu é desenhado pelo shell (FR-027).
- O produto exige Quickshell ≥ 0.3.1 (`system/deps`). A frente 0 confere que tudo acima existe nos `.qmltypes` do 0.3.1; se não,
  o que faltar fica atrás de um teste de módulo ou a exigência sobe pra 0.3.2 (com o OK do dono).

**Sondagens:** T1 (tempos, `id`, Passive, ícones), T2 (reinício: FR-025), T4 (ações chegam), T5 (outro vigia).

**Medido (06.12):** T1: item aparece em 1–2 ms e some em ≈ 230 ms; **Passive vem em `SystemTray.items`** (o `Tray` filtra); ícone
inexistente chega como `image://icon/<nome>` (precisa do `fallback`); o `id` é estável. T2 (FR-025): quem registra uma vez não volta
depois de reiniciar o shell; quem registra de novo e o `nm-applet` voltam. T4: as quatro ações e `triggered()` chegam; caixa =
`buttonType` 1, rádio = 2, marcado = `checkState` 2. T5: com o `waybar` vigia o shell funciona; quando o waybar sai, os itens que
registraram nele somem até registrarem de novo (o mesmo limite da FR-025). Tudo existe no 0.3.1: a exigência fica em 0.3.1.

## R4. O menu do app que demora ou não responde (FR-032, SC-004) — sondagem T3, portão G1

**O que se sabe:** o DMS (#726) e o Caelestia (#918) travaram com menus D-Bus que demoram. A leitura não mostra se o `QsMenuOpener`
do Quickshell faz a chamada `GetLayout` de forma assíncrona; se fizer síncrona, um app que não responde para o shell até o tempo
limite do D-Bus (25 s).

**A sondagem:** QML mínimo com um `QsMenuOpener` sobre um item do `sni-test` com menu que demora 5 s e que nunca responde; um `Timer`
de 16 ms anota o maior intervalo entre disparos; 20 vezes; e como `children` se comporta enquanto espera (vazio? sinal quando chega?).

**Portão G1:** parada acima de 100 ms → a frente 0 para e leva ao coordenador as saídas:
1. abrir o menu num segundo processo curto (um `qs` só pra o menu; mais memória e outro ciclo de vida: decisão do dono);
2. usar `display()` (o menu nativo do Qt) só pra app que não respondeu a tempo (contraria a FR-027: mudar a spec);
3. relatar ao Quickshell e esperar uma versão assíncrona.

**Decisão que não depende da medida:** o anel aparece se `children` estiver vazio depois de 150 ms; "No answer from the app."
depois de 3 s; o relógio da barra é a prova de que nada parou (SC-004).

**Medido (T3, 06.12): G1 passou.** Parada máxima 37 ms (0.56) e 27 ms (0.57), contra a base de 17–20 ms; `createObject` ≤ 1 ms. O
`QsMenuOpener` não bloqueia: menu normal em 3–16 ms, lento em ≈ 5 s, morto nunca, e enquanto espera os `children` ficam vazios sem
sinal. "Ainda não chegou" = `children` vazio aos 150 ms (20/20 nos lentos e mortos, 0/20 nos normais).

## R5. Os ícones de estado sem laço novo (FR-009 a FR-014, SC-015)

**Hoje:** som por `Audio`/`SysAudio` (PipeWire, avisa sozinho); Bluetooth por `Quickshell.Bluetooth` (avisa); bateria por
`Battery` (UPower, avisa; sem UPower lê `/sys` a cada 3 s só com Never sleep); layout por `Compositor.keyboardLayouts`. A rede é o
caso delicado: `Network.real` usa `Quickshell.Networking` (avisa Wi-Fi ligado, redes e conexão) mais um `probe` (`busctl`, `ip`,
`rfkill`) que roda na subida, depois de ações, e **a cada 2 s só com SYSTEM › Network na tela** (`SettingsModel.watching`). O
estado do cabo (`wired`) vem do `Networking` quando o NetworkManager lista o aparelho; o NetworkManager vivo (`nmUp`) e o `rfkill`
só vêm do `probe`.

**Decisão:** `BarStatus.qml` é só tradução: lê as propriedades que já existem e devolve `icons: [{ kind, state, level, text,
available }]`. Nenhum `Timer`, nenhum `Process`. Se a sondagem E1 mostrar que alguma mudança não chega com a página fechada (o mais
provável: NetworkManager parado e de volta, `rfkill` de fora), a saída é um vigia de **evento** no `Network` (`gdbus monitor` no
nome do NetworkManager, como o `Bluetooth` já faz com o `org.bluez`; `rfkill event`), que dorme até algo mudar. Isso não é laço de
consulta, mas é um processo a mais: entra só se a E1 pedir, e fica anotado na entrega.

**O tempo da bateria** (dica do ícone, e a linha Battery da 023): `UPower.displayDevice.timeToEmpty`/`timeToFull` (segundos) no
`Battery.qml`; sem UPower, sem tempo (a dica mostra só a porcentagem). Sondagem E2.

**Fixture `status`:** um domínio compacto (`{ network: {...}, bluetooth: {...}, sound: {...}, battery: {...}, layouts: [...] }`)
que vence os domínios de cada serviço só dentro do `BarStatus`; as outras telas continuam lendo as fixtures delas. Assim um
screenshot da barra não precisa da fixture inteira da 020.

**Medido (E1, E2, 06.12):** com a página fechada chegam pelo `Networking` o Wi-Fi ligado/desligado (22–73 ms), a desconexão e a
reconexão, o `rfkill` de fora (18–61 ms) e o NetworkManager parado e de volta (12–95 ms). **Não chega o cabo fora** (QMP `set_link`:
nenhum evento em 6 s), e o sinal da rede conectada só muda com varredura. Então o vigia de evento entra **só pro cabo**: a frente A
confirma com `ip link set … down` (como a 020) e, se faltar mesmo, usa `ip monitor link` (dorme até mudar). UPower: `timeToEmpty`,
`timeToFull` e o estado chegam em 6–8 ms; **`percentage` vem de 0 a 1**. Bluetooth com a página fechada ficou inconclusivo na sonda
(a check-020 cobre).

## R6. A roda no som e o passo (FR-012, SC-015; pergunta P1)

`WheelHandler` no ícone de som: soma `angleDelta.y` e dá um passo a cada 120 (um entalhe de mouse); o touchpad manda deltas menores
e acumula até um entalhe. Cada passo chama `SysAudio.setLevel("volume", …)`, que já tem a escrita otimista (o valor pedido aparece
na hora e a próxima escrita substitui a anterior), então 10 entalhes rápidos não perdem nenhum. Limite: 0 a 100, ou o máximo que o
SYSTEM permite (`SysAudio.rangeOf("volume")`). Clique direito: `SysAudio.setLevel("mute", !mute)`.

O passo: a 021 diz 5 na roda; a 019 FR-014 diz 2 no SYSTEM e nas teclas (`wpctl … 2%+`). O plano implementa 5 na roda e deixa o
número numa constante. A pergunta P1 fica pro dono.

**A OSD:** o `Osd.qml` mostra qualquer mudança do sink, venha de onde vier. A roda vai disparar a OSD, a não ser que a barra a
suprima. Pergunta P2; a recomendação é deixar aparecer.

## R7. O pedido HTTPS: `curl`, não `XMLHttpRequest` (FR-050, FR-053, FR-056, FR-057, FR-070)

**O que pesa:** a FR-056 pede um User-Agent próprio (o Open-Meteo devolve 403 pro padrão do `curl`, segundo o Omarchy), nenhum
cookie e desistir em 10 s. O `XMLHttpRequest` do QML segue a lista de cabeçalhos proibidos do W3C, que inclui `User-Agent`; não tem
tempo limite próprio (precisa de `Timer` + `abort()`); e não diz por que falhou. A sondagem W3 confirma (só pra registrar).

**Decisão:** `curl` num `Process` (`--proto =https`, `--max-time 10` na previsão e na busca, `--max-time 5` em cada serviço de IP,
`-A "YoRHa-Shell/<versão>"`, `--fail-with-body` pra o código HTTP sair no código de saída, saída em `StdioCollector`). Nunca `-b`,
`-c` nem `-L` pra outro host. O `curl` é dependência do `pacman`, então existe em todo Arch: nenhuma dependência nova (FR-070). O
nome e a versão vêm de `Product.pretty` e da versão instalada. Os testes trocam o host por `YORHA_WEATHER_URL`,
`YORHA_GEOCODING_URL` e `YORHA_IPGEO_URLS` (lista separada por espaço, na ordem da cadeia; aceita `http://` só de `127.0.0.1`, pra
o servidor falso da VM).

**Alternativas rejeitadas:** `XMLHttpRequest` (acima); um ajudante em Python ou no `bin/yorha` (processo e linguagem a mais pro que
o `curl` faz).

**Medido (W1, W3, 06.12):** dois dos motivos acima não se confirmaram: o Open-Meteo respondeu 200 também pro User-Agent padrão do
`curl` (W1), e o `XMLHttpRequest` do Qt mandou o User-Agent do produto (o servidor falso viu `YoRHa-Shell/0.0.14`) e o `Timer` +
`abort()` desistiu em 10 s exatos (W3). O que fica: o `abort` e a falha chegam como `status` 0, sem dizer por quê (DNS, TLS, recusa),
e o `curl` dá `--proto =https` e o código de saída. A decisão continua `curl`, agora por esses dois motivos; a frente D pode trocar
por `XMLHttpRequest` sem mudar contrato se achar melhor (o User-Agent manda nos dois casos).

## R8. A localização automática (FR-059, FR-084, SC-020) — sondagens W2 e W4

**Cadeia (ordem refeita pela W2, 06.12):** `ipwho.is` (`/`) → `ipinfo.io` (`/json`; devolve `loc` como texto "lat,lon"; o plano
Lite pede crédito) → `ipapi.co` (`/json/`, por último: não resolveu no lab nem no host em 06.12, termos não lidos; a frente D
confere antes de deixar na cadeia). Cada um tem um leitor próprio que devolve `{ city, region, country, lat, lon, timezone }` ou falha.
Falha: código diferente de 200, 429, JSON quebrado, `error: true` (`ipapi.co`) ou `success: false` (`ipwho.is`), coordenada
faltando ou fora de −90..90 / −180..180. A volta para no primeiro bom; um pedido por vez, nunca dois.

**Quando:** uma volta por partida (se Location = Automatic e Weather = On, depois que a barra aparece); no `Locate again` (Enter na
linha Location); e **uma vez quando a rede volta**, só se a última volta falhou inteira. "A rede voltou" é a conectividade do
NetworkManager passar de `none`/`limited` pra `full` (sondagem W4); se o Quickshell 0.3.x não expuser isso, fica "na próxima
partida", que a spec também aceita. Nunca de tempos em tempos.

**Guardado:** `weather.json` → `ipLocation: { city, region, country, lat, lon, timezone, source, at }`, trocado só por resposta boa;
nunca escreve em `city` (o de City).

**A W2 registra:** formato, HTTPS sem chave, limite do grátis, termos (uso em app open source, crédito pedido), resposta ao
User-Agent do produto. Se um serviço proibir o uso, sai da cadeia; se sobrar um só, a cadeia fica com ele e o local guardado. A
ordem final e os termos vão pro `CREDITS.md` e pro README (FR-058).

**Medido (W2, W4, 06.12):** `ipwho.is`: HTTPS sem chave, `latitude`/`longitude` numéricos e `success`; grátis 1.000 pedidos por dia,
uso comercial permitido, sem garantia de disponibilidade. `ipinfo.io`: 200 sem token, `loc` em texto. Nenhum manda cabeçalho de
limite. W4: o `Networking.connectivity` muda sozinho (cabo fora e de volta: `None` → `Limited` → `Full` em ≈ 0,6 s depois da volta):
"a rede voltou" pode ser `Full` depois de `None`/`Limited`, sem laço.

**Frente D (U136, 06.12):** o `ipapi.co` continua sem resolver (DNS) de dentro da VM `t-021-d` e também pela busca
web do agente; os termos não puderam ser lidos. **Saiu da cadeia padrão**, que fica `ipwho.is` → `ipinfo.io` (o leitor
do `ipapi.co` continua no `Weather.qml`, pra voltar num update ou pelos testes com `YORHA_IPGEO_URLS`). Termos lidos e
citados no `CREDITS.md`: Open-Meteo (não comercial, sem chave, 10.000/dia, CC BY 4.0); ipwho.is (1.000/dia por IP, uso
comercial permitido, sem atribuição; a licença fala em "uso pessoal ou interno"); IPinfo (`/json` sem token não aparece
na página de preços; os termos proíbem revender ou passar os dados adiante; o Lite pede atribuição). Os dois serviços de
IP têm termos escritos pra quem integra com conta/chave; o uso do shell (cada pessoa pergunta do próprio PC, pelo próprio
IP, uma vez por partida) é o mesmo do Serpantinum, mas fica como ponto pro dono (entrega da frente D).

**Frente D, R7 (curl):** mantido o `curl` (`-q` pra o `~/.curlrc` não entrar, `--proto =https`, `--fail-with-body`,
`-w '\n%{http_code}'` pra o código HTTP), pelos dois motivos que a W3 deixou: o código de saída diz por que falhou (fica
no aviso do log) e o `--proto` garante HTTPS. As coordenadas vão com duas casas decimais (uns 1 km).

## R9. Estado da bandeja e do clima: arquivos próprios (FR-035, FR-051, FR-074)

`tray.json` (`{ version: 1, apps: { "<id>": { state, title, seen } } }`) e `weather.json` (`{ version: 1, city, ipLocation,
reading }`) em `$XDG_STATE_HOME/yorha-shell/`, escritos atômicos com `FileView` (`atomicWrites`), como o `network.json` da 020. Não
vão pro `settings.json` porque não são opções do catálogo: são dados (uma lista de apps, uma cidade com coordenadas, uma leitura), e
o `settings reset` de uma linha não pode apagá-los (FR-051, SC-006). As opções (Location, Units, Weather…) ficam no `settings.json`,
com `settings reset` normal; a Location reset volta a Automatic **só** se a pessoa der reset nela mesma. Uma escrita que falha
aparece na linha (FR-051, Ambxst #167).

## R10. Duas peças novas no SYSTEM: Tray apps e City (FR-038, FR-051, FR-068)

O `SettingsPage` já sabe desenhar uma lista viva embaixo das linhas de uma categoria (`pane`, 020: `NetworkPane`, `BluetoothPane`,
com `rows`, `actionsAt`, `run`). **Tray apps** usa esse molde: `TrayAppsPane.qml` dá uma linha por app (ícone, nome, valor
`◂ Pinned ▸`), e ←→ mudam o estado. A TRAY desenha as mesmas linhas a partir do mesmo objeto. **City** é uma linha com campo de
texto: não há tipo `text` no catálogo hoje. `CityPane.qml` é um painel de uma linha (campo, Enter busca, a lista de resultados
abaixo, que é a `LiveList` da 020 com o anel na legenda), sem som de digitação (FR-071). Assim o `SettingsPage` ganha só dois
ganchos, no mesmo lugar dos da 020, e a frente 0 faz os dois.

**Alternativa rejeitada:** um tipo `text` geral no `OptionRow` (mexe na peça de todas as linhas do SYSTEM pra um caso só).

## R11. O que sai da barra e as checks antigas (FR-008, FR-015, SC-009)

`Telemetry.qml` (lê CPU e RAM) só existe pra barra: sai (menos trabalho no shell). `LogCounter.qml` sai. As descrições do catálogo
que citam a barra (`Volume`: "The top bar shows it as VOL."; `Mute`: "The top bar shows MUTE."; a linha de ajuda do DND) mudam de
texto. As checks que leem `readings` e `log` do `hud dump` (`check-u1`, `check-008`, `check-013`, `019/block-reads.sh`,
`019/block-audio.sh`) e as que chegam a Bar contrast pelas teclas de Appearance (`check-004`, `019/block-appearance.sh`) são
ajustadas pela frente A; as que medem a posição do relógio passam a usar `layout.center`.

## R12. Atalhos (pergunta P4)

A spec deixa as teclas pro plano. O `yorha-shell.lua` hoje usa `SUPER+Escape`, `SUPER+I`, `SUPER+T`, `SUPER+N`, `SUPER+CTRL+N`.
Qualquer tecla nova pode bater com a config da pessoa (que inclui o nosso arquivo). Proposta: nenhuma tecla nova por padrão; o IPC
`yorha ipc popup toggle <kind>` abre no monitor focado e recebe o teclado (FR-017, FR-021), e o README mostra como ligar. Se o dono
quiser teclas, a proposta é `SUPER+CTRL+` a inicial (D, T; e S, W, B, P na 023), conferindo que não colidem com as do produto.
