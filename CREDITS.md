# Créditos

## Design

- **"NieR: Automata - UI"**, de **tyleo** ([tyleo.com](https://tyleo.com)):
  - [arquivo na Figma Community](https://www.figma.com/community/file/1598348131070316402/nier-automata-ui);
  - licença: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/);
  - uso: tokens (cores, tipografia, sombras, espaçamentos) e anatomia dos componentes descritos
    em [`docs/design-system.md`](docs/design-system.md), adaptados pro desktop.

## Fontes

- **M PLUS 1**, de The M+ FONTS Project Authors
  ([github.com/coz-m/MPLUS_FONTS](https://github.com/coz-m/MPLUS_FONTS)):
  - licença: [SIL Open Font License 1.1](shell/assets/fonts/OFL.txt);
  - arquivo: `shell/assets/fonts/MPLUS1[wght].ttf` (fonte variável, tirada de
    [google/fonts](https://github.com/google/fonts/tree/main/ofl/mplus1));
  - uso: fonte padrão da UI, no lugar das fontes comerciais do jogo. Também é a fonte da tela de
    login e da tela de boot (spec 011), instalada no sistema pelo módulo de boot e login;
  - a tela de boot usa uma versão derivada, "YoRHa-Shell Boot"
    (`system/boot/plymouth/yorha-shell/assets/font/YoRHaShellBoot.ttf`, com o `OFL.txt` ao lado): a
    instância estática de peso 700, cortada no latim e renomeada, porque o Plymouth do initramfs
    carrega um arquivo só e não escolhe peso de fonte variável. Gerada por `gen/assets.py`, sob a
    mesma OFL 1.1 (a M PLUS 1 não tem nome reservado).

## Cursores

- **YoRHa-Shell Cursors** (`system/cursors/`): desenho próprio, vetorial, com os 39 formatos e a
  composição do **NieR Cursors**, de **Beinsezii**
  ([github.com/Beinsezii/NieR-Cursors](https://github.com/Beinsezii/NieR-Cursors)), licença MIT
  (Copyright (c) 2020 Beinsezii). Os dois cursores de carregamento usam os quadros renderizados
  dela, recoloridos; o release é baixado no build e conferido pelo sha256. O aviso MIT vai junto
  do tema instalado (`NOTICE`). A seta segue a "nave" do minigame de hacking de NieR:Automata;
  nenhum arquivo do jogo é usado.
- O anel de carregamento (`Loading_Circle`) também vai, em quadros PNG, pra tela de boot (claro sobre
  escuro) e pra tela de login (tinta sobre papel), gerado pelo mesmo `fam_loading.py` (spec 011). O
  aviso MIT vai junto dos quadros (`frames.txt` e este arquivo).
  Os mesmos quadros da tela de login vão no shell (`shell/assets/ring/`, `ds/base/LoadingRing.qml`):
  a espera do Apply da aba DISPLAYS (spec 018).

## Sons

- **Sons da interface, do boot e do login** (`system/sounds/`, spec 013): nossos, gerados pela
  receita de `system/sounds/gen/synth.py`, sob a licença do projeto. Nenhum arquivo do jogo é usado:
  o estudo de som da spec mediu só o caráter dos sons (brilho, duração, ordem de volume). Quem tem o
  jogo no PC pode trocar pelos da própria cópia, pela pasta de sons (`docs/sons-do-jogo.md`).

## Serviços usados pelo clima (spec 021)

O clima da barra pede dados a serviços na internet, direto do PC de quem usa (sem servidor nosso no meio). O que cada
um recebe está no `README.md` ("O clima"). Termos lidos em 06.12.2026; se um serviço mudar os termos, fechar ou passar a
pedir chave, ele sai da cadeia num update.

- **Open-Meteo** ([open-meteo.com](https://open-meteo.com)): a previsão (`api.open-meteo.com/v1/forecast`) e a busca de
  cidades (`geocoding-api.open-meteo.com/v1/search`):
  - dados sob [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/); atribuição: "Weather data by
    Open-Meteo.com (CC BY 4.0)", também em SYSTEM › Top bar;
  - [termos](https://open-meteo.com/en/terms): a API grátis é só pra uso não comercial (projetos sem assinatura nem
    anúncio, como este), sem chave, até 10.000 pedidos por dia, 5.000 por hora e 600 por minuto, contados por IP. O
    shell faz até 96 previsões por dia (uma a cada 15 min).
- **ipwho.is**, da ipwhois.io ([ipwhois.io](https://ipwhois.io)): o primeiro da cadeia do Location: Automatic:
  - HTTPS sem chave; grátis até 1.000 pedidos por dia por IP (depois, 429 até o dia seguinte); uso comercial permitido;
    sem garantia de disponibilidade; [termos](https://ipwhois.io/terms): não pede atribuição; a licença fala em "uso
    pessoal ou interno", e cada pessoa pergunta do próprio PC, só pelo próprio IP. O shell faz um pedido por partida.
- **IPinfo** ([ipinfo.io](https://ipinfo.io)): o segundo da cadeia, quando o primeiro falha:
  - o endereço `ipinfo.io/json`, sem token (não documentado na página de preços, que fala do plano Lite com token);
    [termos](https://ipinfo.io/terms-of-service): os dados são pra quem usa o app, sem revenda e sem passar adiante;
    a tabela de planos marca o Lite com "Attribution required": o crédito fica aqui;
  - nenhum dado do IPinfo é guardado além do local achado (cidade, região, país, coordenadas, fuso), na pasta de estado
    de quem usa.
- O **ipapi.co**, que o Serpantinum usa, ficou de fora: o nome não resolveu (DNS) da VM do laboratório nem do host em
  06.12.2026, e os termos não puderam ser lidos.

## Código de terceiros

Código de outros projetos só entra com licença compatível com a AGPL-3.0 e com crédito aqui e no
próprio arquivo.

- **Hash without Sine**, de **David Hoskins** ([shadertoy.com/view/4djSRW](https://www.shadertoy.com/view/4djSRW)),
  licença MIT (Copyright (c) 2014 David Hoskins): a função `hash` de três linhas em
  `shell/shaders/transition.frag` (os sorteios por célula das transições do papel de parede).

- **Qylock**, de **Darkkal44** ([github.com/Darkkal44/qylock](https://github.com/Darkkal44/qylock)),
  licença GPL-3.0: a forma de conversar com o SDDM (lista de usuários, sessões, envio da senha) no
  tema de login (`system/login/sddm/yorha-shell/`, spec 011). Os arquivos que espelham o código dele
  levam o aviso de autoria e a GPL-3.0 no cabeçalho. O desenho da tela é nosso; o layout dele está
  em "Inspirações", no `README.md`.

## Marcas

NieR:Automata e YoRHa são marcas da Square Enix. O YoRHa-Shell é um projeto de fã, sem afiliação. Não
distribuímos fontes, sons, imagens nem vídeos do jogo.
