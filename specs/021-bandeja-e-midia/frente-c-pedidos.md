# Frente C (U135): pedidos para a junção e para as outras frentes

Nada aqui trava a frente C: cada item tem um caminho que já funciona na branch `021-c`. São mudanças em arquivos que não são da C
(`plan.md`, "Frentes, modelo e donos dos arquivos").

## Para a junção (arquivos da frente 0)

1. **`popup/contents/Registry.qml`: quando a TRAY existe.** Hoje `tray` só está disponível com algo na gaveta
   (`Tray.drawer.length > 0`). A spec quer a setinha abrindo a TRAY também com só fixados ou só ocultos ("Só apps fixados, gaveta
   vazia: a setinha continua, pra abrir a TRAY"; FR-038). Pedido: `available: () => Tray.enabled && Tray.items.some(i => i.live)`.
   Sem isso, clicar na setinha com a gaveta vazia não abre nada (a gaveta e o resto funcionam).
2. **`settings/SettingsPage.qml`: desenhar o painel Tray apps.** O gancho `rowPane` existe, mas a página não desenha nada pra ele.
   O `TrayAppsPane` agora dá `view` (um `Component` com as linhas: `TrayAppRows`, ligado ao `current` do painel). Pedido: com
   `rowPane === "tray"`, um `Loader { sourceComponent: trayAppsPane.view }` no lugar da `LiveList` (x/width de `options`, y logo
   abaixo das linhas, `item.s = root.s`, `item.maxBody = bottomY - y`). As teclas já funcionam pelo `handleKey` (↑↓ andam, ←→ mudam
   o lugar, Enter ativa o app, Esc e ← no começo devolvem o foco) e o `settings dump` já mostra `rowPane` com as linhas. O mesmo
   molde serve pro `CityPane` da D.
3. **`lab/check-021`: os blocos `gaveta` e `menu`.** A lista de blocos da check só tem `tray`. Hoje o `block-tray.sh` faz `source`
   do `block-gaveta.sh` e do `block-menu.sh` (escolha por `TRAY_PARTS=tray,gaveta,menu`). Pedido: pôr `gaveta` e `menu` na lista e
   no `--only` (e então o `block-tray.sh` deixa de chamá-los).
4. **`lab/guest/sni-test`: `--status-every S`.** A SC-003 pede um item trocando ícone **e status** a cada segundo; o `sni-test` só
   troca o ícone (`--icon-every`). O bloco testa só o ícone.
5. **Contrato (`contracts/servicos.md`, `ipc-dump-e-fixtures.md`): acréscimos da C, sem quebrar nada.** `Tray` ganhou
   `drawerScreen` (a barra cuja gaveta está aberta; `""` = todas, o IPC), `tip` (`{ id, title, text, screen }` da dica à vista),
   `drawn` (id → `ink` | `color` | `fallback`), `drawerTimes` (`hoverAt`, `openAt`, `doneAt`, `leaveAt`, `closeAt`, `closedAt`, em
   ms de `Date.now()`, pra SC-014), `writeError`, `noteDrawn()`, `noteDrawer()`; o `tray dump` ganhou `known`, `tip`, `writeError`,
   `drawerTimes` e, por item, `live`, `icon`, `hasMenu`, `onlyMenu`, `drawn`. O `menu` do `popup dump` (traymenu) ganhou `count`,
   `readyMs` (ms até as linhas, SC-004) e `slow` (o anel ligado); `list` ganhou `cursor`. A `TrayArea` dá também `drawnOf(id)` e
   `tipDump()`.
6. **Aviso esperado do Quickshell.** Quando o shell sobe com um app já na bandeja cujo ícone é um nome que o tema não tem (e sem
   pixmap), o próprio Quickshell escreve `WARN quickshell.service.sni.item: Unable to create pixmap for tray icon …` no `ui.log`
   (visto com os nomes do `sni-test` no tema da VM, depois de cada reinício). Não é aviso de QML nem dá pra evitar do lado do shell
   (o ícone chega como `image://qspixmap/…`; o `TrayIcon` desenha a inicial). O `block-tray.sh` marca essas linhas
   `expected-warn`. Fica pra junção/dono decidir se o `log_check` geral aceita essa linha (na máquina do dono, apps reais podem
   gerá-la).

## Para a frente A (`Hud.qml`, `HudRight.qml`)

7. **`hud dump`, `tray.items[].drawn`.** Hoje o `Hud.qml` escreve `Tray.iconsInk ? "ink" : "color"`; o ícone que caiu na inicial
   (FR-033) diz `fallback`. Pedido: `drawn: Tray.drawn[i.id] ?? (Tray.iconsInk ? "ink" : "color")` (ou `right.tray.drawnOf(i.id)`).
8. **`TrayArea.room`.** A gaveta aberta mostra só os ícones que cabem antes do bloco do centro (FR-005, FR-040). A `TrayArea` tem
   `room` (px pros ícones da gaveta aberta); sem ele, ela mede sozinha (acha o `HudCenter` entre os filhos da barra pelo
   `barWidth` e mede a distância com a gaveta fechada). Pedido: o `HudRight` dar `room` = borda esquerda do bloco da direita
   (gaveta fechada) − (borda direita do centro + vão de 18 px). E a `fitKey` com a gaveta fechada (FR-005), que já é da A.

## Para a frente B (`BarPopupCard.qml`, `BarPopupLayer.qml`)

9. **O teto do corpo.** O cartão não passa pro conteúdo quanto ele pode crescer. `TrayMenu`, `TrayPopup` e `TrayAppRows` calculam
   o próprio teto por `Window.height − barra − margens − faixa e rodapé do esqueleto (40 + 36 px de jogo)`. Pedido: o cartão dar
   `maxBody` ao conteúdo (a altura que sobra pro corpo); os três já têm a propriedade `maxBody`.
10. **Submenu ao lado.** A spec quer o submenu "ao lado, do lado que couber, como uma segunda janela de escolha". O contrato tem uma
    janelinha por vez e o cartão recorta o conteúdo, então o `TrayMenu` abre o submenu **no lugar** do menu, com uma primeira
    linha `◂ <nome>` que volta (← também). Se a B quiser a segunda placa ao lado, o `TrayMenu` já guarda a pilha (`stack`) e um
    `QsMenuOpener` por nível; falta a camada desenhar uma segunda placa.
