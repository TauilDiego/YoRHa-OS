# Quickstart: validar a 021

Tudo roda no lab privado (`YoRHa-OS-private/lab/`, branch `lab-021`), nunca no host. Cada rodada:
`NIER_LAB_VM=<vm> NIER_LAB_CPUS=4 NIER_LAB_MEM=4G`, com `lab/perf begin "<teste>"` antes e `lab/perf end --result …` depois.
Nos dois perfis (1080 e `NIER_LAB_PROFILE=hidpi`, escala 1,25) e nas duas versões (`hypr-iso`, 0.56.2; `hypr-057`, 0.57). O
perfil de duas telas da 018 (a segunda em x ≠ 0) nos blocos `popup`, `menu` e `robustez`. O que cada valor significa está em
[data-model.md](data-model.md) e [contracts/](contracts/).

## Preparar uma camada

```
lab/new t-021-56 --from hypr-iso          # e t-021-57 --from hypr-057
NIER_LAB_PROFILE=hidpi lab/up t-021-56
lab/provision-step sound                  # sinks nulos (check-019)
lab/provision-step tray                   # python-gobject, nm-applet, waybar (desligado), sni-test, weather-fake, ipgeo-fake, click-catcher
YORHA_REPO=<worktree> lab/sync
```

Os programas de teste só existem na imagem da VM:
- `sni-test --items N --status active|passive|attention --icon name|pixmap|broken --menu none|short|long|submenu|checks|slow:N|dead
  [--only-menu] [--exit-after N] [--reregister]`: log de cada `Activate`, `SecondaryActivate`, `Scroll` e linha escolhida.
- `weather-fake --mode normal|slow|500|down` e `ipgeo-fake --mode <serviço>=normal|slow|500|429|broken|nocoords|down`: log de cada
  pedido (caminho, parâmetros, User-Agent). O shell aponta pra eles por `YORHA_WEATHER_URL`, `YORHA_GEOCODING_URL`,
  `YORHA_IPGEO_URLS`.
- `click-catcher`: uma janela em tela cheia que anota cada clique (tela, x, y, hora).

## Sondagens (frente 0, antes de qualquer código)

```
lab/021/sonda-bandeja    t-021-56     # T1, T4, T5
lab/021/sonda-reinicio   t-021-56     # T2 (FR-025)
lab/021/sonda-menu       t-021-56     # T3, portão G1; repetir em t-021-57
lab/021/sonda-camada     t-021-56     # J1 (duas telas), J2, J3, J4
lab/021/sonda-estado     t-021-56     # E1, E2, E3
lab/021/sonda-clima      t-021-56     # W1, W2 (um pedido de cada serviço, da VM), W3, W4
gallery (galeria do shell na VM)      # G: larguras e tempos medidos
```

**Esperado:** cada uma escreve a linha dela em `sondagem.md`. T3 acima de 100 ms: **parar** e levar ao coordenador (research.md,
R4). T2 preenche a FR-025 na spec antes do código. G refaz a tabela de "O espaço".

## Rodar a check-021

```
lab/check-021 [--only contrato,layout,status,tray,gaveta,menu,popup,robustez,clima,local,date-update,topbar,visual,memoria] \
              [--profile 1080|hidpi|both] [pasta]
```

| Bloco | Cenários | Esperado em poucas palavras |
|---|---|---|
| `contrato` | FR-007, FR-069 | Cada fixture nova desenha; com fixture, nenhum pedido sai (logs dos falsos vazios) e nada vai pro D-Bus |
| `layout` | US1.1 a US1.6, SC-001, SC-002 | Centro a ± 1 px físico em 1366, 1920, 2048 e 2560; caixa do centro idêntica em todos os casos; nada se sobrepõe; sem `readings` nem `log`; gaveta com 12 à vista (5 ± 1 em 1366); `widthFit` = 1 |
| `status` | US6.1 a US6.6, SC-015 | Ordem e glifos de cada estado da FR-010 em ≤ 1 s; roda: 10 entalhes = 10 passos; clique direito = mudo; perfil sem bateria e sem Bluetooth: os dois não existem; layout só com dois |
| `tray` | US2.1 a US2.7, SC-003 | Item em ≤ 1 s; cliques no log do `sni-test`; dica em 500 ms; `onlyMenu`; 6 itens trocando ícone e dica: nenhuma caixa muda, sem redesenho pelo tooltip (`lab/burst`); reinício (FR-025) registrado |
| `gaveta` | US3.1 a US3.7, SC-014 | Setinha e 2 fixados; hover abre em ≤ 200 + 250 ms, recolhe em ≤ 500 ms; segura com menu aberto; clique abre a TRAY; Pinned/Drawer/Hidden na hora e depois do restart; TRAY de 12 rola por linha |
| `menu` | US2.3, US2.4, FR-027 a FR-032, SC-004 | Menu em ≤ 150 ms colado no ícone (6 ± 2 px), também na tela em x ≠ 0; separadores, caixas, submenu; 40 linhas rolam; lento: anel em ≤ 150 ms; morto: "No answer" em 3 s e o relógio anda |
| `popup` | FR-016 a FR-024, SC-012 | Papel em ≤ 450 ms, troca ≤ 400 ms (`lab/burst`); pixels fora do cartão iguais (nada escurece); Tab troca; Esc, clique fora (outra tela) e mesmo gatilho fecham, sem passar pro `click-catcher`; Reduce motion na hora; Open on Hover |
| `robustez` | SC-013 | 500 ciclos abrir/trocar/fechar alternando as telas; depois de cada um, o clique chega no `click-catcher`; `kill -9` com uma aberta: o clique seguinte chega; bloqueio com uma aberta: fecha antes |
| `clima` | US5.4 a US5.11, SC-006, SC-007 | City: 1 busca só com o nome, valor em ≤ 2 s, só lat/lon/variáveis/unidade, User-Agent do produto; 8 formas dia/noite; °F; 4 pedidos/h (escala de teste); Off: 0 pedidos; 2 h sem rede: 1 aviso, velho em 1 h, volta em ≤ 1 min; −0,3 → "0°C" |
| `local` | US5.1 a US5.3, SC-020, FR-084 | Automatic: 1 pedido de IP por partida (5 partidas, 5), nenhum nos refrescos; 500/lento/429 → segundo serviço (≤ 3 s / ≤ 8 s); todos fora: `cache` em ≤ 12 s, 1 aviso; sem cache: traço e `no-location`; nunca dois pedidos juntos; City → 0 pedidos de IP em 30 min e duas partidas; reset de outras linhas não mexe na cidade |
| `date-update` | US9.1, US9.2, US9.4 | DATE centrada com mês e 4 dias; velho diz há quanto tempo; sem local, `Set your city ▸`; UPDATE com as versões e `Update now ▸` igual ao menu |
| `topbar` | US10.1, US10.4 a US10.6, FR-068 | Ink → Original color (`color_share`); Tray Off: nada na barra; Popup triangles (`lab/burst`); ajuda do Open-Meteo; Top bar height e Bar contrast com as mesmas chaves |
| `visual` | screenshots | A barra nas quatro larguras, cada janelinha, a gaveta aberta, a Top bar, nos dois perfis, pra página de revisão do dono |
| `memoria` | SC-011 | 1 h, 500 ciclos de cada janelinha, do menu da bandeja e da gaveta; RSS ≤ +10% (ou 20 MB); `popup dump` diz que nada existe |

Cada bloco anota o `sha256sum` do `hyprland.lua` da VM antes e depois (FR-070) e o `ui.log` sem WARN/ERROR fora dos marcados
`expected-warn` (FR-072).

## Regressão

```
lab/check-003; lab/check-004; lab/check-008; lab/check-013; lab/check-019; lab/check-u1     # sem FAIL novo (SC-009)
```

As que liam `readings`, `log` ou o caminho de teclas até Bar contrast foram ajustadas pela frente A (research.md, R11).

## Relatório

`lab/perf end --result pass|fail` em cada rodada; o resumo do relatório vai junto da entrega, com a pasta da `check-021`
(`summary.txt`) e os screenshots do bloco `visual` numa página de revisão pro dono.
