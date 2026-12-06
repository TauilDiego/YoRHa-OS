# Frente B: pedidos para a junção (spec 021)

Agente U134, 06.12. O que a frente B precisou em arquivos que não são dela, ou que muda o contrato por acréscimo. Nada aqui
travou o trabalho: tudo é aditivo e a frente seguiu.

## Para outras frentes (gatilhos)

1. **Clique no relógio abre a DATE (FR-060).** O `HudCenter.qml` é da frente A e nenhuma tarefa liga o clique. Pedido: no
   relógio, `Popups.toggle("date", "clock", <tela da barra>, null)` (a DATE fica centrada, então o `anchor` pode ser `null`). O
   clima (frente D, T110) já faz o mesmo quando há local. Até lá, a DATE abre por IPC (`yorha ipc popup toggle date`) e pela volta
   do Tab.
2. **Open on: Hover nos gatilhos (FR-018).** O `Popups` ganhou `hoverEnter(kind, trigger, screen, anchor)` e `hoverLeave()`; o
   `UpdateTag` (frente B) já usa. Pedido: os outros gatilhos chamam os dois no `HoverHandler`/`containsMouse` deles (ícones de
   estado da A, setinha da gaveta e ícones da C, clima da D). Com Open on: Click as funções não fazem nada.
3. **Tab debaixo do gatilho.** O `Popups` guarda onde cada gatilho foi clicado por tela (`anchors["<trigger>@<tela>"]`); a volta
   do Tab usa isso e, sem registro, centra a janelinha. Se a A, a C ou a D quiserem que o Tab caia sob o gatilho mesmo sem um clique
   antes, podem escrever ali a caixa do gatilho (`{ x, w }` em px lógicos da tela) quando ela muda.
4. **`hud/WeatherGlyph.qml` (frente D).** A DATE carrega esse arquivo se ele existir e põe nele, por nome, `icon` (string, uma das
   8 formas) e `s` (real). Sem o arquivo (como nesta branch), cada dia mostra as 3 primeiras letras da condição. Pedido: o glifo
   da D ter essas duas propriedades.

## Contrato (acréscimos; registrar em `contracts/janelinha.md` e `contracts/ipc-dump-e-fixtures.md`)

5. `Popups` ganhou, além do congelado: `serial` (conta aberturas e trocas), `at` e `closingAt` (ms do relógio do processo em que a
   última abertura/troca e o último fechamento começaram), `pending` (troca pedida durante a abertura), `anchors`, `quick`
   (`Tokens.instant` ou Popup pace Direct), `openOn`/`triangles`/`pace` (as chaves da Top bar), `advance(from, to)` (o cartão diz
   que uma fase acabou), `hoverEnter`/`hoverLeave`/`cardHover`. Nada do congelado mudou de nome nem de sentido.
6. `popup dump` com uma janelinha aberta ganhou campos extras: `title`, `footer` (o texto do rodapé), `at`, `closingAt` e `card`
   (`mode`, `t`, `paper`, `reveal`, `paceF`, `cell`, `stem`, `marks` com `clock`/`grid`/`paper`/`controls`/`landed` em ms depois de
   `at`, `times`, `phys` com x, y, largura, altura e sombra em px físicos). Fechada continua `{ "kind": "", "exists": false }`.
7. IPC de teste `popupfx` (no `BarPopupLayer`): `freeze <open|swap|close|idle> <ms>`, `unfreeze`, `gallery` (abre a galeria da
   janelinha) e `fakeUpdate <versão>` (põe o selo UPDATE num shell que o yorha não instalou; recusa num shell instalado).
8. `toggle` do `traymenu`: o mesmo ícone fecha, outro ícone troca (o esqueleto fechava com qualquer ícone).

9a. **Teclado e máscara da camada (mudou o que a J1 mediu; a J1 só rodou na 0.57).** Na 0.56.2, uma camada com teclado
    `Exclusive` recebe todo clique de todas as telas (os de fora dela se perdem) e a máscara não deixa a faixa da barra de fora: o
    clique num gatilho fechava a janelinha em vez de trocar, o Hover não abria e o clique na outra tela não fechava nem chegava ao
    app (FR-021). A frente B trocou: a janela começa sob a barra (margem de cima inteira em px lógicos e físicos, 68 a 1 e a 1,25),
    sem máscara, e o teclado é `Exclusive` por 150 ms depois de cada abertura ou troca e `OnDemand` depois (o Hyprland mantém o
    teclado na camada, então o Esc segue fechando sem clicar antes). A placa do gatilho fica logo abaixo da borda da barra (não mais
    sobre ela). Registrar no `research.md` (J1) e no plano (linha "Teclado"). O menu de pausa usa `Exclusive` em tela cheia e não
    sofre disso.

## Arquivos compartilhados

9. **`lab/check-021`** (frente 0): o laço dos blocos ganhou `robustez` e `date-update` depois de `popup` (os nomes que o `tasks.md`
   usa em `--only popup,robustez,date-update`).
10. **Galeria.** A galeria da janelinha é uma página própria (`shell/gallery/PopupGallery.qml`, `yorha ipc popupfx gallery`),
    fora da volta do Tab da galeria principal: pôr uma 8ª página lá muda a contagem de Tab das `check-004` e `check-007`, que a
    junção ajusta junto com as páginas da A e da C.
11. **`TriangleReveal.qml`** (do menu, spec 013): o Popup triangles Half usa o `s` do `TriangleReveal` × 0,5 (a célula vira 120 × 60
    px de jogo), o que também afina a linha da grade e as franjas pela metade (a linha continua com ≥ 1 px físico). Se a junção
    preferir a linha igual à do menu, o `TriangleReveal` pode ganhar `cellW`/`cellH` próprios (uma linha cada) e o cartão passa a
    usar esses.
12. **Comentário velho** no esqueleto do `DatePopup`/`UpdatePopup` dizia "front D owns this file"; pelo plano e pelo `tasks.md`
    são da B, e foram reescritos por ela.

## Para o dono (decisões abertas)

13. **Notas da versão na UPDATE (FR-062, "até 3 linhas das notas").** O `yorha update --check --json` não devolve notas, então a
    UPDATE mostra 0 linhas de notas e o `Notes ▸` abre SYSTEM › Updates. Notas de verdade pedem que o canal (VPS ou GitHub) publique
    um resumo por versão: fica pra uma spec do update.
14. **Popup pace.** Proportional (padrão) = a grade e os triângulos multiplicados por √(área do cartão ÷ área do painel do menu),
    entre 0,5 e 1; a janelinha de 560 px de jogo fica no 0,5 (grade 50 ms, triângulos 150 ms; papel em ≈ 250 ms, controles em
    ≈ 390 ms). Like the menu = 1 (160 + 100 + 300). Direct = tudo na hora, como o Reduce motion.
