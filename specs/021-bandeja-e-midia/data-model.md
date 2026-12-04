# Data model: barra nova

## Bloco do centro (`HudCenter`)

| Campo | Tipo | Regra |
|---|---|---|
| `clockW` | int | largura do texto mais largo (`8888.88.88` + vão + `88:88:88`) na fonte e no `s` atuais |
| `weatherW` | int | 0 com Weather Off; senão glifo + vão + `−88°F` (ou `°C`) |
| `w` | int | `clockW + (weatherW > 0 ? vão + weatherW : 0)`; só muda com Weather On/Off, unidade, `s` |
| `x` | int | `snap(width/2 − w/2)`; nunca depende dos lados |

## Ícone de estado (`BarStatus.icons[]`)

| Campo | Valores |
|---|---|
| `kind` | `layout` \| `network` \| `bluetooth` \| `sound` \| `battery` (nesta ordem) |
| `available` | o hardware existe (sem bateria, sem adaptador, um layout só: não entra na lista) |
| `state` | rede: `wifi`, `off`, `airplane`, `disconnected`, `wired`; Bluetooth: `off`, `on`, `connected`; som: `ok`, `muted`; bateria: `discharging`, `charging`, `low` (≤ 15%); layout: o código curto (`US`) |
| `level` | rede 0–3 (barras), som 0–3 (0, ≤ 33, ≤ 66, acima), bateria 0–4 (blocos), senão −1 |
| `value` | número da bateria (`87`) ou volume real (pode passar de 100) |
| `text` | a dica (`Wi-Fi · <rede>`, `No internet`, `Volume 64%`, `Battery 87% · 3 h 12 min`) |
| `stale` | o serviço não respondeu: último estado, tom apagado |
| `popup` | o `kind` da janelinha registrada (023) ou `""` → abre a categoria `category` |
| `category` | `network`, `bluetooth`, `sound`, `power`, `keyboard` |

Etiquetas (`BarStatus.tags[]`): `awake` (Never sleep ligado), `night` (luz noturna ligada agora).

## Janelinha (`Popups`)

| Campo | Tipo | Notas |
|---|---|---|
| `kind` | string | `""` \| `date` \| `update` \| `tray` \| `traymenu` (e os da 023) |
| `screen` | string | nome da tela onde está |
| `anchor` | `{ x, w }` | caixa do gatilho em px lógicos da tela; `null` = centrada (DATE) |
| `byKeyboard` | bool | aberta por atalho/IPC |
| `phase` | string | ver transições |
| `trigger` | string | id do gatilho (`status:sound`, `tray:<id>`, `clock`, `update`, `arrow`) pra placa e haste |

### Transições

```text
closed ──open(kind)──▶ opening (haste 160 → grade 100 → triângulos 300) ──▶ assembling ──▶ open
open ──open(outro) | Tab──▶ swapping (sai 133, vazio 67, moldura 150, entra em cascata) ──▶ open
open | opening | assembling | swapping ──Esc | clique fora | mesmo gatilho──▶ closing (triângulos 230, haste 120) ──▶ closed
qualquer ──Lock.covering──▶ closed (na hora)
qualquer ──Reduce motion──▶ as mesmas transições, cada uma com duração 0
```

Os controles respondem a partir de `assembling` (≈ 0,4 s depois do clique). Um clique noutro gatilho durante `opening` vira troca
assim que os triângulos terminam (não reinicia a abertura).

## Item da bandeja (`Tray.items[]`)

| Campo | Origem / regra |
|---|---|
| `id` | `SystemTrayItem.id` (chave da ordem e do estado) |
| `title` | `title`, ou o `id` |
| `status` | `active` \| `attention` (Passive não entra) |
| `place` | `pinned` \| `drawer` (padrão de um app novo) \| `hidden`, de `tray.json` |
| `icon` | URL do ícone; `drawn`: `ink` \| `color` \| `fallback` (inicial) |
| `hasMenu`, `onlyMenu` | do item |
| `live` | `true` se está no ar; `false` = só conhecido pelo `tray.json` (aparece só na TRAY) |

`Tray.drawerOpen` (bool), `Tray.pinned`, `Tray.drawer` (listas de `id` à vista), `Tray.attention` (algum na gaveta fechada).

## Menu do app (`TrayMenu`)

Árvore de `QsMenuEntry`: `{ text, icon, separator, enabled, button: none|check|radio, checked, children }`. Estados da janelinha:
`loading` (anel, `children` vazio depois de 150 ms), `ready`, `no-answer` (3 s sem nada), `gone` (o app saiu: fecha).

## Clima (`Weather`)

| Estado | Quando | Barra |
|---|---|---|
| `off` | Weather Off | nada (centro só com data e hora) |
| `locating` | Automatic, primeira volta da partida em andamento, sem local guardado | traço com o anel na dica |
| `no-location` | City sem cidade, ou Automatic sem local (todos falharam e nada guardado) | traço; clique → linha City / Location |
| `ok` | leitura com menos de 1 h | glifo + temperatura |
| `stale` | leitura com 1 h ou mais | quadradinho vazado + temperatura em `ink2`; dica "Updated N h ago" |
| `no-data` | local sabido, nenhuma leitura nunca | traço; dica "No weather data yet." |

**Local** (`Weather.location`): `{ mode: auto|city, source: ipapi.co|ipwho.is|ipinfo.io|cache|city, name, region, country, lat, lon,
timezone, at }`. `ipRequests`: quantos pedidos de IP desde a partida.

**Leitura** (`Weather.reading`): `{ temp, unit, code, isDay, icon, feels, at, daily: [{ code, max, min }] × 4 }`.

**Ícone** (código WMO → forma): 0 → `clear-day`/`clear-night` (`is_day`); 1–2 → `few-clouds`; 3 → `cloudy`; 45, 48 → `fog`;
51–57, 61–67, 80–82 → `rain`; 71–77, 85, 86 → `snow`; 95, 96, 99 → `storm`; desconhecido → `cloudy`.

### Transições do local

```text
partida, Weather On:
  mode = city ── cidade? ──sim──▶ previsão
              └─não──▶ no-location (nenhum pedido)
  mode = auto ──▶ volta na cadeia (serviço 1 → 2 → 3, 5 s cada)
                   bom ──▶ guarda ipLocation ──▶ previsão
                   todos falham ──▶ ipLocation guardado? ──sim──▶ source = cache ──▶ previsão
                                                        └─não──▶ no-location ("Location not found.")
                   (rede volta e a última volta falhou: uma volta nova)
Locate again (Enter na Location, mode = auto) ──▶ uma volta nova
escolher cidade em City ──▶ mode = city, grava city ──▶ previsão (nenhum pedido de IP daí em diante)
Location → Automatic ──▶ volta nova; city continua guardada
Weather Off ──▶ off; nada sai
```

### Transições da previsão

```text
local sabido ──▶ pedido ──ok──▶ ok (próximo em 15 min)
                        └─falha──▶ espera 1, 2, 4, 8 min, depois 15 (um aviso no log por sequência)
ok ──1 h sem atualizar──▶ stale ──próximo ok──▶ ok (uma linha no log "voltou")
```

## Escolhas guardadas

| Onde | O quê |
|---|---|
| `settings.json` | `bar.windowTitle`, `bar.tray`, `bar.trayIcons`, `bar.popupOpenOn`, `bar.popupTriangles`, `bar.popupPace`, `weather.enabled`, `weather.location`, `weather.units`; `shell.barHeight` e `barContrast` (as de hoje) |
| `tray.json` | `apps.<id>.place`, `title`, `seen` |
| `weather.json` | `city` (de City), `ipLocation` (do Automatic), `reading` (a última) |

Nenhum update reescreve esses valores (FR-074). Nenhum guarda o IP da pessoa.
