# Contrato: SYSTEM › Top bar (congelado pela frente 0)

Categoria `topbar`, rótulo "Top bar", logo depois de `appearance` em `shell/fixtures/settings-default.json`. Textos finais em
inglês ficam em `Strings.settings.topbar` (a frente 0 escreve; a junção revisa).

| id | Rótulo | Tipo | Chave | Valores (padrão em negrito) | Nota |
|---|---|---|---|---|---|
| `bar-height` | Top bar height | choice | `shell.barHeight` | as de hoje | sai de Appearance, mesma chave |
| `bar-contrast` | Bar contrast | choice | `barContrast` | as de hoje | sai de Appearance, mesma chave |
| `window-title` | Window title | toggle | `bar.windowTitle` | **On** / Off | FR-004 |
| `tray` | Tray | toggle | `bar.tray` | **On** / Off | FR-068 |
| `tray-icons` | Tray icons | choice | `bar.trayIcons` | **Ink** / Original color | FR-034 |
| `tray-apps` | Tray apps | pane | (`tray.json`) | uma linha por app: Pinned / **Drawer** / Hidden | FR-038; `TrayAppsPane` |
| `open-on` | Open on | choice | `bar.popupOpenOn` | **Click** / Hover | FR-018 |
| `popup-triangles` | Popup triangles | choice | `bar.popupTriangles` | **Half** / Menu size | FR-018 |
| `popup-pace` | Popup pace | choice | `bar.popupPace` | **Proportional** / Like the menu / Direct | FR-018 |
| `weather` | Weather | toggle | `weather.enabled` | **On** / Off | FR-055 |
| `location` | Location | choice | `weather.location` | **Automatic** / City | FR-059; mostra o local achado; Enter com Automatic = Locate again; ajuda "Finds your city from your IP, sent to a location service." |
| `city` | City | pane | (`weather.json`) | campo + resultados | FR-051; `CityPane` |
| `units` | Units | choice | `weather.units` | **°C** / °F | FR-054 |
| (ajuda) | — | info | — | "Weather data by Open-Meteo.com (CC BY 4.0)." | FR-058, US10.6 |

`needs`: `tray-icons` e `tray-apps` pedem Tray On; `location`, `city` e `units` pedem Weather On.

Outras mudanças no catálogo: Appearance perde `bar-height` e `bar-contrast`; as descrições de Sound › Volume ("The top bar shows it
as VOL.") e Sound › Mute ("The top bar shows MUTE.") e a ajuda do Do not disturb deixam de citar a barra (FR-015). Nenhuma migration:
as chaves não mudam (FR-068). O `settings.schema.json` da 003 ganha o tipo `pane` com `pane: "tray" | "city"`.

## Congelamento (06.12, frente 0)

Congelado com o catálogo do esqueleto (`shell/fixtures/settings-default.json`, `Settings.keys`, `SettingsModel` com o tipo `pane`,
os ganchos `TrayAppsPane`/`CityPane` no `SettingsPage`). Diferenças do quadro acima que valem como contrato:

- O crédito do Open-Meteo fica na descrição da linha Weather (e a de Units diz "Celsius or Fahrenheit…"). **Junção (decisão da
  frente D):** também uma linha `info` própria no fim da Top bar, `weather-credit` ("Weather data", texto "Open-Meteo.com",
  descrição "Weather data by Open-Meteo.com (CC BY 4.0).", `needs: "weather"`): a Top bar tem 14 linhas.
- `needs` usa os `key` `tray` e `weather` (mensagens "Turn on Tray first.", "Turn on Weather first.").
- Linha `pane`: sem `setting` nem valor; o texto da linha é o resumo (`Strings.settings.topbar`: "%1 apps" / "Not set" / a cidade).
  Enter emite `SettingsModel.paneRequested(cat, opt, pane)` e o `SettingsPage` abre o painel (`rowPane`); com ele aberto, o painel
  recebe as teclas (`handleKey(event)` → true se usou); Esc ou ← que ele não usar fecha e devolve o foco à linha. `settings dump`
  ganhou `rowPane` (`null` ou `{ pane, … }` do `dumpState()` do painel).
- As descrições de Sound › Volume, Sound › Mute e Power › Battery que citam a barra (VOL, MUTE, BAT) mudam com a frente A, quando
  as leituras saem (FR-015); no esqueleto elas continuam.
- `settings openAt <categoria> <linha>` abre o SYSTEM na categoria com o foco na linha (`""` = nas categorias).

## Acréscimos da junção (06.12)

- A linha `pane` mostra o resumo como texto (`SettingsModel.resolve` põe `text`).
- Location com Automatic: a descrição termina com o lugar achado ("Found now: Porto Alegre, BR." / "Location not found." /
  "Finding your location…") e o Enter procura de novo (`Weather.locateAgain()`, rodapé "Enter Locate again"); ←→ seguem trocando.
- City (`paneText`): a cidade guardada de City, também com Automatic (FR-059).
- Tray apps: as linhas dos apps (`TrayAppRows`) aparecem sob três linhas da página (a do cursor à vista), até o rodapé; o rodapé
  diz ↑↓ Select, ←→ Change, Esc Back. City: a janelinha do painel é desenhada sobre a página (`host`).
- Textos que saíram de citar a barra: Sound › Volume e Mute, Power › Battery, a ajuda do Do not disturb (FR-015).
