# Frente A: pedidos pra junção e desvios do plano

Agente U133, branch `021-a`. O que a frente A precisa em arquivos que não são dela, e o que ela fez fora do combinado.

## Pedidos (arquivos da frente 0 / junção)

1. **Telemetry sai.** Apagar `shell/services/Telemetry.qml` e a linha dele no `shell/services/qmldir` (R11). Na `021-a` o
   arquivo ficou, sem uso (singleton preguiçoso, nada o carrega).
2. **Textos do catálogo que citam a barra** (`shell/fixtures/settings-default.json`, FR-015, R11):
   - Sound › Volume: "Output volume. The top bar shows it as VOL." → "Output volume. The wheel on the top bar's sound icon
     changes it too."
   - Sound › Mute: "Silences the output in use. The top bar shows MUTE." → "Silences the output in use. A right click on the
     top bar's sound icon does it too."
   - Power › Battery: "Charge of the internal battery. The top bar shows it as BAT." → "Charge of the internal battery, and
     the time left when the system knows it. The top bar shows it next to the battery icon."
   - Ajuda do Do not disturb (`Strings.qml`, `settings.help.dnd`, linha 657): tirar "The top bar shows DND and the unread
     count." → "Keeps transmissions off the screen. Critical ones still show, and everything waits in the text log. Default:
     Off."
   - `Strings.qml`: `counterDnd` (e o que mais só o `LogCounter` usava) pode sair.
3. **`lab/check-021`** (da frente 0): a frente A pôs `layout` na lista de blocos (`contrato layout status …`) e no `--only`
   do uso. É só uma palavra; se a junção preferir, o bloco pode ir pra dentro do `status`.

## Informação pras outras frentes

- **Frente C (bandeja):** o `HudRight` dá `hud.trayRoom` (a largura que a bandeja pode ocupar com a gaveta aberta, até um vão
  depois do bloco do centro) e lê `TrayArea.closedWidth` quando ela existe (número): é a largura com a gaveta fechada, a que o
  `widthFit` da barra conta. Sem `closedWidth`, usa a largura atual da `TrayArea`.
- **Frente B (janelinha):** a placa de tinta e a haste até a régua dos ícones de estado abertos (FR-013) são desenhadas no
  `StatusIcons.qml`, a partir de `Popups.trigger === "status:<kind>"`. O clique chama `Popups.toggle(kind, "status:<kind>",
  monitor, {x, w})` quando `Popups.avail(kind)`; senão abre a categoria do SYSTEM.
- **Frente D (clima):** o `HudCenter` põe a `WeatherView` depois do relógio, com um vão, e soma a largura dela no bloco do
  centro só quando visível e com largura > 0.

## Desvios do plano

- **`Compositor.keyboardLayoutIndex`** (novo na fachada e nos backends `HyprlandBackend`/`NullBackend`): o índice do layout
  ativo do teclado principal, por `hyprctl devices -j` (`active_layout_index`), relido nos eventos `activelayout` e
  `configreloaded`. O ícone de layout precisa dele, e não havia leitura.
- **`Network.real.wired`**: `cable` vem do carrier do sysfs quando conhecido (o Networking não avisa cabo fora, sonda E1), e
  `connected` exige cabo. Novo `Process` `ip -o monitor link` (só fora de fixture): cada linha pede uma releitura. É evento,
  não laço.
- **`hud dump`**: cada item de `status` leva também `popup`, `category` e `text` (a dica em palavras), além dos campos do
  contrato. Só acréscimo.
- **`shell.qml`**: saiu a linha `onLogRequested: shell.openLog()` do `Hud` (o sinal não existe mais).
- **`gallery/notify/GalleryNotify.qml`**: saiu a seção "Bar counter" (mostrava o `LogCounter`, que foi apagado).
- **Checks antigas** (`lab-021-a`): `check-u1`, `check-004`, `check-008`, `check-013`, `019/block-reads.sh`,
  `019/block-audio.sh` e `019/block-appearance.sh` ajustadas (status no lugar de readings, sem contador LOG/DND, Top bar
  height e Bar contrast em SYSTEM › Top bar). O `check-u1` SC-007 agora troca a dica do som (`Volume %1%`) em vez do rótulo
  CPU.
