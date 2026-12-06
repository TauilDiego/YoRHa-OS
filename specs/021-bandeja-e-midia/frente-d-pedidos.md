# Frente D (U136): pedidos para a junção

Arquivos da frente 0 que a frente D não mexeu, e o que precisa neles. Nenhum é mudança de contrato que trave: o caminho
do clima funciona sem eles; o que falta é o que se vê no SYSTEM.

## 1. `settings/SettingsPage.qml`: o painel City precisa de onde desenhar (bloqueia só o visual da linha City)

O gancho da frente 0 cria o `CityPane` e passa as teclas, mas ninguém desenha o painel (o `QtObject` não tem pai visual).
O `CityPane` desenha uma janelinha por cima da página (como o `SecretDialog` da 020) dentro de `host`. Uma linha:

```qml
    readonly property CityPane cityPane: CityPane {
        active: root.visible && root.rowPane === "city"
        host: root                                   // ← frente D: onde o painel se desenha
        onCloseRequested: root.closeRowPane()
    }
```

O `TrayAppsPane` (frente C) deve ter o mesmo problema; combinar a mesma forma na junção. Sem a linha, a busca e a escolha
funcionam pelas teclas (a `check-021 weather` passa; o `settings dump` mostra `rowPane.drawn: false` e o bloco anota
INFO); os screenshots do painel da frente D foram tirados com essa linha aplicada só numa cópia na VM
(`lab/021/frente-d-gancho.patch`).

## 2. `services/SettingsModel.qml`: as linhas City e Location

- **`paneText("city")`**: hoje mostra a cidade só com Location = City. A cidade de City continua guardada com Automatic
  (FR-059: "Trocar pra Automatic não apaga a cidade de City"); trocar por
  `Weather.city ? Weather.placeName(Weather.city) : T.cityNone`. (`Weather.city` e `Weather.placeName()` são acréscimos da
  frente D à interface, ver 5.)
- **Linha Location com o local achado** (FR-059, catálogo): com Automatic, o texto da linha (ou a descrição) mostra
  `Weather.placeName(Weather.location)` ("Porto Alegre, BR"); sem local, `Strings.weather.locationNotFound`.
- **Enter na Location com Automatic = Locate again** (FR-059, contracts/catalogo.md): hoje o Enter de um `choice` avança o
  valor (Automatic → City). Proposta: em `activate()`, `if (catId === "topbar" && optId === "location" &&
  Weather.mode === "auto") { Weather.locateAgain(); Sounds.play("confirm"); return false; }` (←→ continuam trocando).

## 3. Catálogo (`shell/fixtures/settings-default.json`): a linha de ajuda do crédito

A frente 0 deixou o crédito do Open-Meteo na descrição da linha Weather e a decisão comigo. **Decisão da D:** uma linha
`info` no fim da Top bar ("Weather data by Open-Meteo.com (CC BY 4.0)."), como a FR-058 e a US10.6 escrevem ("quando
chego no fim dela, a linha de ajuda diz…"), com `needs: "weather"`; a descrição da Weather pode continuar dizendo o mesmo.
Isso muda a lista de linhas que a `block-contrato.sh` confere (13 → 14).

## 4. `strings/Strings.qml`

- `Strings.weather.searchFailed: "Could not reach the city search."` (busca de cidade sem rede; hoje cai em
  `noResults`, que diz outra coisa).
- `Strings.settings.topbar.search: "Search"` (a dica do Enter no campo City; hoje cai em "Searching" sem as reticências).

## 5. Contrato (`contracts/servicos.md`, Weather): acréscimos da frente D

Só acréscimos, nada mudou de nome nem de forma:
- `city` (var): a cidade guardada de City (ou `null`), também com Location = Automatic;
- `placeName(l)`: "Porto Alegre, BR" (nome, país; coordenadas se não houver nome);
- `ageHours()`: horas inteiras desde a leitura (o "Updated N h ago");
- `reading.atMs` (epoch da leitura; `at` continua "HH:mm");
- `dump()` ganhou `feels`, `code`, `enabled`, `units`, `location.place`, `chosenCity`, `searching`, `results`,
  `lastError`, `busy`, `queued`, `failures`, `roundRunning`, `lastRoundFailed`, `nextInMs`;
- `results[]` ganhou `countryName`;
- as funções devolvem `"ok"`, `"fixture"`, `"off"`, `"empty"`, `"busy"`, `"not automatic"`, `"no location"`,
  `"no such result"`.
- A cadeia padrão ficou `ipwho.is` → `ipinfo.io` (o `ipapi.co` saiu, research R8).

## 6. Lab (`lab-021`)

- **`lab/021/weather-env.sh on` em toda VM que roda checks com o shell da 021** (as da junção também), antes das checks
  antigas: com o clima real, cada reinício do shell pediria IP e previsão à internet de verdade (e, sem rede, avisaria no
  log, derrubando o `log_check` das checks antigas). O script põe os falsos num serviço de usuário da VM (127.0.0.1:8790 e
  8791) e as três variáveis no `~/.config/uwsm/env` (reinicia a VM uma vez). Nada muda nas checks antigas.
- **`lab/check-021`**: o bloco da D é `weather` (o nome que o `check-021` já tem), que roda `block-local.sh` e
  `block-clima.sh` (`WEATHER_ONLY=clima|local` pra um só). Se a junção preferir os nomes do quickstart (`clima`, `local`),
  é só pôr os dois na lista do laço.
- `README.md` do lab: a linha da spec 021 cita `weather-env.sh` (feito na `lab-021-d`).

## 7. `ds/composites/OptionList.qml`: linhas que não aparecem num `LiveList` fora do SettingsPage (achado da D)

No painel City (janela criada com `createObject`), os resultados chegavam (`LiveList.count` 2, a legenda "PORTO 2") mas
nenhuma linha aparecia: o `onOptionsChanged` do `OptionList` só rodava na próxima leitura de `options`, então o
`sync()` não criava as linhas (`shown` 0). A D contornou no próprio `CityPane` (passa `rows` um turno depois e chama
`list.sync()`); vale a frente 0 olhar se outro `LiveList` novo (o `TrayAppsPane` da C, por exemplo) cai no mesmo caso e
se o certo é o `OptionList` sincronizar também quando `count` muda.
