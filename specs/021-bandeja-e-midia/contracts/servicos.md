# Contrato: os serviços novos (congelado pela frente 0)

Todos em `shell/services/`, singletons, com o caminho de fixture inteiro desde a frente 0. Com fixture, nenhum D-Bus, nenhum
`Process` de rede, nenhum comando pro app ou pro sistema (FR-069).

## `Tray` (front C)

| Propriedade | Tipo | Notas |
|---|---|---|
| `enabled` | bool | `Settings` `bar.tray` (Off: nada na barra, nem a setinha) |
| `items` | list | `[{ id, title, status, place, icon, hasMenu, onlyMenu, live }]` ordenada por `id` (data-model) |
| `pinned`, `drawer` | list | `id`s à vista em cada lugar (só `live`) |
| `known` | list | todos os `id` da TRAY (no ar + ocultos guardados) |
| `drawerOpen` | bool | escrito pela `TrayArea` |
| `attention` | bool | algum `attention` na gaveta fechada |
| `iconsInk` | bool | Tray icons = Ink |

| Função | O que faz |
|---|---|
| `setPlace(id, place)` | grava em `tray.json`; a barra muda na hora |
| `activate(id)`, `secondary(id)`, `scroll(id, delta)` | as ações do item (FR-026) |
| `item(id)` | o `SystemTrayItem` (só pra `TrayMenu` criar o `QsMenuOpener`) ou `null` com fixture |
| `tooltip(id)` | `{ title, text }` lido na hora (FR-031) |

## `Weather` (front D)

| Propriedade | Tipo | Notas |
|---|---|---|
| `state` | string | `off` \| `locating` \| `no-location` \| `ok` \| `stale` \| `no-data` |
| `reading` | var | `{ temp, unit, code, isDay, icon, feels, at, daily[4] }` ou `null` |
| `location` | var | `{ mode, source, name, region, country, lat, lon, timezone, at }` ou `null` |
| `ipRequests` | int | pedidos de IP desde a partida |
| `searching` | bool | busca de cidade em andamento |
| `results` | list | `[{ name, region, country, lat, lon, timezone }]` (até 10) |
| `lastError` | string | texto curto pra linha (escrita que falhou, busca sem rede) |

| Função | O que faz |
|---|---|
| `locateAgain()` | uma volta nova na cadeia (só com Automatic) |
| `search(name)` | busca no geocoding (Enter na linha City) |
| `chooseCity(index)` | grava a cidade, Location = City, pede a previsão |
| `refresh()` | pede a previsão agora (testes; respeita "um por vez") |

**Variáveis só de teste** (FR-057): `YORHA_WEATHER_URL`, `YORHA_GEOCODING_URL`, `YORHA_IPGEO_URLS` (a cadeia, separada por espaço,
cada uma com o nome do serviço no fim do caminho pra o leitor certo: `…/ipapi.co`, `…/ipwho.is`, `…/ipinfo.io`),
`YORHA_WEATHER_SCALE` (divide 15 min e a espera crescente; nunca no catálogo).

## `BarStatus` (front A)

| Propriedade | Tipo | Notas |
|---|---|---|
| `icons` | list | `[{ kind, available, state, level, value, text, stale, popup, category }]`, só os que existem, na ordem da barra |
| `tags` | list | `["awake", "night"]`, só as ligadas |

| Função | O que faz |
|---|---|
| `tooltip(kind)` | o texto da dica, montado na hora |
| `volumeStep(dir)` | um passo da roda (o tamanho do passo numa constante, pergunta P1) |
| `toggleMute()` | clique direito no som |

Lê só de `Audio`, `SysAudio`, `Network`, `Bluetooth`, `Battery`, `SysPower`, `SysNight`, `Settings` (Never sleep) e
`Compositor.keyboardLayouts`. Nenhum `Timer` nem `Process` (FR-014).

## `Battery` (acréscimo, front A)

`timeToEmpty`, `timeToFull` (segundos, `0` = não se sabe), de `UPower.displayDevice`; sem UPower, `0`. A 023 (linha Battery da
POWER) usa os mesmos.

## `Popups`

Ver [janelinha.md](janelinha.md).

## Congelamento (06.12, frente 0)

Congelado com os esqueletos (`Tray.qml`, `Weather.qml`, `BarStatus.qml`; caminho de fixture inteiro, caminho real vazio).
Acréscimos que valem como contrato:

- `Tray`: `fixture` (bool), `places` (o que foi gravado nesta sessão), `menuOf(id)` (o menu da fixture, `[{ id, text, separator,
  check, checked, submenu, enabled }]`; `[]` no caminho real, onde o menu vem do `QsMenuOpener`), `dump()` (o `tray` do `hud dump`
  sem as caixas). Com fixture, `setPlace` muda só a memória.
- `Weather`: `fixture`, `enabled`, `units` (`C`/`F`), `mode` (`auto`/`city`), `roundTemp(t)` (−0 vira 0, FR-049), `iconOf(code,
  isDay)` (as 8 formas do data-model), `dump()`. As funções devolvem texto (`"fixture"` com fixture; a frente D devolve `"ok"` ou o
  erro).
- `BarStatus`: `fixture`, `wheelStep` (5, pela P1), `order`, `categories` (ícone → categoria do SYSTEM). Cada ícone também tem
  `popup` (o `kind` da 023 se registrado, senão `""`).
- Ordem da cadeia de IP refeita pela sondagem W2: `ipwho.is` → `ipinfo.io` → `ipapi.co` (`research.md` R8).
- UPower: `percentage` vem de 0 a 1 (sondagem E2).

## Acréscimos das frentes, registrados na junção (06.12)

- `Compositor.keyboardLayoutIndex` (frente A): o índice do layout ativo do teclado principal (`hyprctl devices -j`,
  `active_layout_index`), relido nos eventos `activelayout` e `configreloaded`.
- `Network.real.wired` (frente A): o cabo vem do carrier do sysfs quando conhecido (sonda E1) e `connected` exige cabo; um
  `ip -o monitor link` (só fora de fixture) pede uma releitura a cada linha.
- `Tray` (frente C): `drawerScreen` (a barra cuja gaveta está aberta; `""` = todas, o IPC), `tip` (`{ id, title, text, screen }`),
  `drawn` (id → `ink` | `color` | `fallback`), `drawerTimes`, `writeError`, `noteDrawn()`, `noteDrawer()`. A `TrayArea` dá
  `closedWidth` (a largura com a gaveta fechada, a que o `widthFit` conta), `room` (posto pelo `HudRight`: o que sobra do
  `trayRoom` com a gaveta fechada, FR-005), `forced` (a galeria), `drawnOf(id)` e `tipDump()`.
- `Weather` (frente D): `city` (a cidade guardada de City, também com Automatic), `placeName(l)` ("Porto Alegre, BR"),
  `ageHours()`, `reading.atMs`; as funções devolvem `"ok"`, `"fixture"`, `"off"`, `"empty"`, `"busy"`, `"not automatic"`,
  `"no location"`, `"no such result"`. A cadeia de IP ficou `ipwho.is` → `ipinfo.io`: o `ipapi.co` saiu (research R8).
- `Telemetry.qml` saiu (R11), com a linha do `qmldir`.
