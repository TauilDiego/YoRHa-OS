# YoRHa-Shell

Uma interface para o Linux inspirada em NieR:Automata: barra, papel de parede, menu de pausa com o
movimento dos menus do jogo (em janela ou tela cheia), notificações no estilo do Pod, sons da
interface, telas de boot e login e a tela de bloqueio. Feita em
[Quickshell](https://quickshell.org/) para o Hyprland, no Arch Linux.

Os sons que vêm com o YoRHa-Shell são nossos. Quem tem o jogo no PC pode usar os da própria cópia, por
uma pasta de sons ([`docs/sons-do-jogo.md`](docs/sons-do-jogo.md)).

> **Estado:** prévia, antes da 1.0. Cada versão é testada em máquinas virtuais antes de sair, mas
> ainda pode quebrar coisas de uma versão pra outra.

> **Projeto de fã.** O YoRHa-Shell é gratuito e não tem ligação com a Square Enix. NieR e YoRHa são
> marcas da Square Enix. Nada do jogo vem junto: nem fontes, nem sons, nem imagens, nem vídeos.

## Requisitos

- Arch Linux ou um derivado.
- Hyprland 0.56 ou mais novo, com a config em Lua (`~/.config/hypr/hyprland.lua`).
- Quickshell 0.3.1 ou mais novo (a 0.3.1 corrigiu quedas da tela de bloqueio e do PAM). Com o
  `quickshell-git`, que não diz a versão ao pacman, o instalador avisa e segue.

O instalador confere o resto pela lista de [`system/deps`](system/deps): o Qt 6 e os módulos dele, o
som (PipeWire, WirePlumber), o `uwsm`, o `curl` e o `libnotify`. Opcionais: o `brightnessctl` (teclas de
brilho), o `power-profiles-daemon` (perfil de energia), o `upower` (a bateria em SYSTEM › Power e o
aviso de bateria crítica), o `hyprsunset` (luz noturna), o `kitty` (terminal do "Update now"), o
NetworkManager (Wi-Fi em SYSTEM › Network) e o BlueZ com o `bluez-utils` (SYSTEM › Bluetooth). Ele
pergunta antes de instalar qualquer pacote (os opcionais numa pergunta à parte, com "não" como padrão),
e uma versão velha demais ele não troca: só diz que é preciso atualizar o sistema.

A interface, por enquanto, é só em inglês. Outros idiomas, a começar pelo português, vêm depois.

## Instalar

Num Arch com o Hyprland funcionando, como o seu usuário (sem `sudo`):

```sh
bash <(curl -fsSL https://github.com/TauilDiego/YoRHa-Shell/releases/latest/download/install.sh)
```

- **O que ele baixa:** a versão estável mais nova, das
  [releases](https://github.com/TauilDiego/YoRHa-Shell/releases). Antes de instalar, ele confere o
  pacote pelo checksum; se não bater, não instala nada.
- **Onde fica:** tudo vai pra `~/.local/share/yorha-shell/`, e o comando `yorha` pra `~/.local/bin/`.
- **O seu `~/.config/hypr` não é tocado.** No fim, o instalador mostra uma linha pra você colocar no
  topo do `hyprland.lua`:

  ```lua
  pcall(dofile, os.getenv("HOME") .. "/.local/share/yorha-shell/current/system/hypr/yorha-shell.lua")
  ```

  - É Lua pro Hyprland, não um comando de terminal: abra o arquivo num editor, cole a linha no topo,
    salve e entre de novo na sessão.
  - Ela sobe o shell e liga os atalhos, com SUPER. Pra usar ALT, ponha `YORHA_MOD = "ALT"` na linha
    de cima.
  - O `pcall` faz o Hyprland seguir normal se o YoRHa-Shell não estiver instalado.

## Usar

| Comando | O que faz |
|---|---|
| `yorha status` | Mostra a versão instalada, o canal e de onde vêm as versões |
| `yorha version` | Mostra só a versão em uso |
| `yorha update` | Traz a versão nova, se houver |
| `yorha update --check` | Só diz se há versão nova (`--json` pra scripts), sem baixar nada |
| `yorha rollback` | Volta pra versão anterior, com o estado de antes |
| `yorha channel` | Mostra o canal: `stable` (o padrão) ou `testing` |
| `yorha channel stable\|testing` | Troca o canal. No `testing` chegam também as versões de teste (pré-releases), que podem ter mais problemas |
| `yorha boot-login install` | Põe as telas de boot (Plymouth) e de login (SDDM). Pede `sudo` e faz backup do que troca |
| `yorha boot-login uninstall` | Tira as telas de boot e de login e volta o backup |
| `yorha boot-login status` | Mostra o que as telas de boot e de login trocaram no sistema. Pede `sudo` |
| `yorha shell restart` | Reinicia o shell, na versão em uso (também de um TTY, com a sessão trancada) |
| `yorha shell start` | Sobe o shell; a linha do `hyprland.lua` já faz isso no login |
| `yorha uninstall` | Tira o YoRHa-Shell. A sua config em `~/.config/yorha-shell` fica |

- **Versão nova:** o shell confere 30 s depois de subir e depois a cada hora. Quando sai uma, uma
  transmissão avisa, e um sinal fica na barra e no menu até você atualizar (SYSTEM › Updates escolhe
  onde, ou desliga).
  SYSTEM › Updates também tem o "Update now", que roda o `yorha update`.
- **Conferência automática:** dá pra desligar em SYSTEM › Updates. Aí o shell só confere quando
  você abre SYSTEM › Updates ou roda o `yorha update`.
- **Sem telemetria:** o shell só pergunta qual é a versão mais nova e, com o clima ligado, o que está em "O clima"
  abaixo.
- **Desinstalar:** o `yorha uninstall` pergunta se tira também o estado salvo
  (`~/.local/state/yorha-shell`). Os pacotes do sistema que o instalador pôs ficam, e a linha do
  `hyprland.lua` é sua: tire ela à mão.

### A tela de bloqueio

- **Bloquear:** POWER › Lock no menu de pausa, ou `loginctl lock-session` de qualquer lugar (um atalho
  seu, por exemplo: `hl.bind("SUPER + L", hl.dsp.exec_cmd("loginctl lock-session"))`). A sessão fica
  trancada de verdade, pelo bloqueio do próprio Wayland, e só a sua senha destrava.
- **Outro bloqueador:** se o hyprlock (ou o swaylock) estiver trancando a sessão, o YoRHa-Shell não
  tranca por cima. Troque o `hyprlock` dos seus atalhos por `loginctl lock-session`.
- **Senha errada demais:** vale a trava do sistema (`faillock`, no Arch 3 erros e 10 minutos). A tela
  mostra quanto falta.
- **Never sleep** (SYSTEM › Power, desligado por padrão): o tempo sem uso só tranca e apaga a tela, e
  fechar a tampa tranca e apaga a tela do notebook, sem suspender; tudo continua rodando. A máquina fica
  acordada com a tampa fechada: não guarde na mochila assim. O Suspend do menu e a bateria crítica
  continuam suspendendo. O YoRHa-Shell usa o inibidor de tampa do logind (o mesmo do GNOME e do KDE) e
  não edita o `logind.conf`.

**Se o shell cair com a sessão trancada,** ela continua trancada; nada destrava sem a senha, e não
existe comando do YoRHa-Shell que destrave.

1. O shell volta sozinho, e a tela de bloqueio aparece de novo em uns 2 s.
2. Se não voltar: vá pra um TTY (Ctrl+Alt+F2), entre com o seu usuário, rode `yorha shell restart`,
   volte pra sessão gráfica (Ctrl+Alt+F1, ou a tecla em que ela estava) e digite a senha na tela de
   bloqueio.
3. Se o shell ainda não voltar: encerre a sessão pelo TTY com
   `loginctl terminate-session <id>` (o id sai de `loginctl list-sessions`). As janelas abertas se
   perdem.

Os passos 1 e 2 dependem da opção `misc:allow_session_lock_restore`, que a linha do `hyprland.lua`
liga. Se a sua config desligar essa opção, o shell não tenta trancar de novo depois de uma queda (o
Hyprland derrubaria ele em laço), a tela de queda do Hyprland segura a sessão, e sobra o passo 3.

### A barra

À esquerda as áreas de trabalho e o título da janela; no meio, sempre no centro da tela, a data, a hora e o clima; à
direita o selo UPDATE (quando há versão nova), a bandeja e os ícones de estado (rede, Bluetooth, som, bateria, layout do
teclado). SYSTEM › Top bar junta os ajustes dela.

- **Ícones de estado:** clicar abre a categoria do SYSTEM; no som, a roda muda o volume e o clique direito tira o som.
- **Bandeja:** os apps que rodam em segundo plano. Cada um fica fixado na barra, na gaveta atrás da setinha ou oculto
  (SYSTEM › Top bar › Tray apps, ou a janelinha TRAY, que abre no clique na setinha). Passar o ponteiro na setinha abre a
  gaveta; clicar com o direito num ícone abre o menu do app. Os ícones vêm na tinta da barra (Tray icons: Ink) ou nas
  cores do app (Original color).
- **Janelinhas:** clicar na hora abre a DATE (o mês e a previsão), e no selo UPDATE, a janelinha da versão nova. Uma por
  vez; Esc, clique fora ou o mesmo clique fecham, e Tab passa pra próxima. Abrem no clique (ou no ponteiro parado, com
  Open on: Hover).
- **Atalhos:** o YoRHa-Shell não liga tecla nenhuma pras janelinhas. Pra ligar, use o `yorha ipc`, por exemplo
  `hl.bind("SUPER + D", hl.dsp.exec_cmd("yorha ipc popup toggle date"))` no seu `hyprland.lua`. Os nomes: `date`,
  `update` e `tray`.

### O clima

No meio da barra, depois da hora, o ícone e a temperatura (SYSTEM › Top bar: Weather, Location, City, Units). Atualiza a
cada 15 min; sem rede, fica o último valor, com um quadradinho vazado depois de 1 h. Clicar no traço (sem local) leva à
linha City ou Location.

- **Location: Automatic** (o padrão): uma vez por partida do shell (e no Enter da linha Location, "Locate again"), o shell
  pergunta a cidade a um serviço de localização por IP. O serviço recebe o seu IP (pela própria conexão; o pedido não
  leva parâmetro nenhum) e pode errar a cidade (VPN, operadora): o nome achado aparece na dica e na linha Location.
  A cadeia, em ordem, para no primeiro que responde: [ipwho.is](https://ipwhois.io) e [IPinfo](https://ipinfo.io)
  (`ipinfo.io/json`), 5 s cada. Se todos falharem, vale o último local achado.
- **Location: City:** você digita o nome em SYSTEM › Top bar › City, Enter busca no Open-Meteo (só o nome digitado vai)
  e escolhe na lista. Daí em diante nenhum pedido de IP sai do PC. A cidade só muda pela própria linha City.
- **A previsão** vem do [Open-Meteo](https://open-meteo.com) (dados CC BY 4.0), que recebe só as coordenadas (com duas
  casas decimais, uns 1 km), as variáveis e a unidade.
- **Todos os pedidos** usam o `curl` do sistema, só HTTPS, com o User-Agent `YoRHa-Shell/<versão>`, sem cookie e
  desistindo em 10 s (5 s nos serviços de IP). Nada de identificador nem telemetria. O local achado, a cidade e a última
  leitura ficam em `~/.local/state/yorha-shell/weather.json`; o IP não é guardado.
- **Weather: Off** tira o clima da barra e não faz pedido nenhum.

Termos e atribuições dos serviços estão no [`CREDITS.md`](CREDITS.md).

## Inspirações

Este projeto não existiria sem o trabalho de outras pessoas. Nada destes projetos foi copiado ou
embutido aqui: eles foram a referência e a inspiração para uma versão própria. O que foi
efetivamente usado, com a licença de cada coisa, está em [`CREDITS.md`](CREDITS.md).

- **[NieR:Automata](https://nierautomata.square-enix-games.com/)**, da PlatinumGames e da Square
  Enix: a linguagem visual inteira, do menu de pausa à tela de boot.
- **[Serpantinum](https://github.com/ilyamiro/serpantinum)**, de ilyamiro: a ideia de um shell
  completo em Quickshell sobre o Hyprland, que vive nas pastas dele e avisa quando sai versão nova.
- **[Omarchy](https://github.com/basecamp/omarchy)**, da Basecamp: o jeito de atualizar, com um
  comando e migrations.
- **[Qylock](https://github.com/Darkkal44/qylock)**, de Darkkal44: o layout da tela de login.
- **[nierlock](https://github.com/xendak/nierlock)**, de xendak: ideias para a tela de bloqueio.
- **[Unit-3](https://github.com/samyns/Unit-3)**, de samyns: o seletor de papel de parede em
  Quickshell.
- **[Nier-Automata-Rice](https://github.com/anteczko/Nier-Automata-Rice)**, de anteczko: referências
  de papel de parede e de fundo.
- **[O post de jinzurei](https://x.com/jinzurei/status/2083322529058582761)**: referência de
  papel de parede e de fundo.

## Créditos e licenças

O código do YoRHa-Shell é distribuído sob a [GNU AGPL-3.0-or-later](LICENSE). Fontes, desenhos e
trechos de código de terceiros usados no projeto, com as licenças de cada um, estão em
[`CREDITS.md`](CREDITS.md).

NieR:Automata e YoRHa são marcas da Square Enix. O YoRHa-Shell é um projeto de fã, sem afiliação, e
não distribui fontes, sons, imagens nem vídeos do jogo.
