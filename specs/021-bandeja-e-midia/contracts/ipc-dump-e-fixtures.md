# Contrato: `hud dump`, IPC e fixtures (congelado pela frente 0)

## `hud dump` (por barra)

Saem `readings` e `log`. Ficam `monitor`, `height`, `tabs`, `title`, `date`, `time`, `tone`, `toneMix`, `contrast`, `texts`,
`update`. Entram:

```json
{
  "layout": { "left": {"x":0,"y":0,"w":0,"h":0}, "center": {"x":0,"y":0,"w":0,"h":0}, "right": {"x":0,"y":0,"w":0,"h":0},
              "titleShown": true, "widthFit": 1 },
  "status": [ { "kind": "battery", "state": "discharging", "level": 3, "value": 87, "stale": false,
                "box": {"x":0,"y":0,"w":0,"h":0} } ],
  "tags": [ "awake" ],
  "tray": { "enabled": true, "arrow": {"x":0,"y":0,"w":0,"h":0}, "attentionMark": false, "drawerOpen": false,
            "pinned": ["a"], "drawer": ["b","c"], "drawerShown": ["b","c"],
            "items": [ { "id": "a", "title": "A", "status": "active", "place": "pinned", "drawn": "ink",
                         "box": {"x":0,"y":0,"w":0,"h":0} } ] },
  "weather": { "state": "ok", "icon": "cloudy", "temp": 23, "unit": "C", "city": "…", "updated": "13:30",
               "box": {"x":0,"y":0,"w":0,"h":0},
               "location": { "mode": "auto", "source": "ipapi.co", "name": "…", "ipRequests": 1 } }
}
```

`texts` ganha os papéis `weather`, `status`, `tag` (contraste). `popup` fica fora da lista de barras, no topo do `popup dump`, e
também em cada barra como `popupOpen: "<kind>"`.

## `popup dump`

```json
{ "kind": "tray", "phase": "open", "screen": "Virtual-1", "trigger": "arrow", "byKeyboard": false, "exists": true,
  "box": {"x":0,"y":0,"w":0,"h":0}, "summary": "", "rows": [ {"id":"…","label":"…","value":"…","dimmed":false} ],
  "list": { "count": 12, "first": 0, "last": 7, "cut": false, "cutBottom": false, "busy": false },
  "menu": { "state": "ready", "depth": 1 }, "loops": [] }
```

Com tudo fechado: `{ "kind": "", "exists": false }` (SC-011: nenhuma janelinha existe).

## IPC novos

| Alvo | Funções |
|---|---|
| `popup` | `toggle(kind)`, `open(kind)`, `close()`, `dump()` |
| `tray` | `dump()`, `place(id, place)` (testes), `drawer(open)` (testes) |
| `weather` | `dump()`, `refresh()`, `locate()`, `search(name)`, `choose(index)` |
| `settings` | (existente) `openAt(category, row)` novo, pra o clique no traço e o rodapé da janelinha |

## Fixtures (domínios novos)

| Domínio | Forma | Arquivos |
|---|---|---|
| `tray` | `{ items: [{ id, title, status, icon (nome do tema ou "broken"), hasMenu, onlyMenu, menu: [...] }], places: { id: place } }` | `tray-12.json` (12 itens, 2 fixados), `tray-5.json`, `tray-empty.json`, `tray-attention.json`, `tray-long-menu.json` |
| `weather` | `{ state, reading, location, results }` | `weather-ok.json`, `weather-8-shapes/` (um por forma, dia e noite), `weather-stale.json`, `weather-no-location.json`, `weather-locating.json`, `weather-f.json` |
| `status` | `{ network: { state, level, name }, bluetooth: { state, connected }, sound: { volume, muted }, battery: { percent, charging, timeToEmpty } \| null, layouts: ["us","br"] }` | `status-default.json` (Wi-Fi 2, 1 aparelho, 64, 87), `status-no-battery.json`, `status-states/` (um por estado da FR-010) |

`hud-default.json` passa a incluir `status`, `tray-12` e `weather-ok`, pra os screenshots da barra saírem completos. Os schemas
(`specs/001-yorha-base-hud/contracts/fixtures.schema.json`) ganham os três domínios.

## Lab (variáveis e programas, só na VM)

`YORHA_WEATHER_URL`, `YORHA_GEOCODING_URL`, `YORHA_IPGEO_URLS`, `YORHA_WEATHER_SCALE`; `sni-test`, `weather-fake`, `ipgeo-fake`,
`click-catcher` (ver quickstart).

## Congelamento (06.12, frente 0)

Congelado com o esqueleto. No esqueleto, `readings` e `log` ainda estão no `hud dump` (as checks antigas leem); saem com a frente A.
`tray` também tem `fixture`; `weather` também tem `fixture`. As fixtures são só do domínio (o resto fica real), e as pastas
`weather-8-shapes/` (14 arquivos, cada forma de dia e de noite, mais `minus-zero.json`) e `status-states/` (22 arquivos, um por estado
da FR-010) estão em `shell/fixtures/`. `hud-default.json` inclui `status`, a bandeja de `tray-12` (sem os menus) e `weather-ok`.
