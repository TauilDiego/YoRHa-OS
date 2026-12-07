# Contrato: o arquivo de encaixe do Hyprland

**Arquivo:** `system/hypr/yorha-os.lua`. É lido pelo `current`, então acompanha os updates.

**A linha que a pessoa inclui** no começo do `~/.config/hypr/hyprland.lua`:

```lua
pcall(dofile, os.getenv("HOME") .. "/.local/share/yorha-os/current/system/hypr/yorha-os.lua")
```

**O que o arquivo faz:**
- `hl.on("hyprland.start", …)` roda `yorha shell start`, uma vez;
- os atalhos chamam só o `yorha ipc …` (nunca um caminho de versão), menos os dois do menu, que desde a
  U13 (auditoria D-04/D-05, 03.11) são atalhos globais do Hyprland (`hl.dsp.global("yorha:pause")`,
  `yorha:settings`, registrados pelo shell): nenhum processo começa, o menu aparece com o teclado logo
  depois da tecla e o que se digita em seguida vai pra ele (a captura do submapa `yorha-menu` é um segundo
  bind na mesma tecla, que só age no aperto e só quando o menu está fechado; U124, 04.12). Sem o
  `hl.dsp.global`, voltam pro `yorha ipc`:
  | Tecla | Ação |
  |---|---|
  | SUPER+Escape | atalho global `yorha:pause` (`pause toggle`) |
  | SUPER+I | atalho global `yorha:settings` (`settings toggle`) |
  | SUPER+T | `wallpaper picker toggle` (não o SUPER+W, que fecha a janela em muitas configs; decisão do dono, 03.11) |
  | SUPER+N | `notify toggle` |
  | SUPER+CTRL+N | `notify dnd toggle` |
- as teclas de volume, microfone (`wpctl`) e brilho (`brightnessctl`); o OSD do shell mostra a mudança;
- `layer_rule` com `no_anim` pra `yorha-notify`, `yorha-osd` e `yorha-popup`.
- `quirks:skip_non_kms_dmabuf_formats = false` (num `pcall`): o padrão de antes da 0.57.0 do Hyprland,
  que o upstream desfez depois (#16731). Com ele ligado, numa GPU cujos planos só aceitam XRGB8888, os
  clientes GL recebem buffers sem alfa e as camadas transparentes (a barra, as notificações) saem pretas.
  Uma linha da pessoa depois do include vence.
- `misc:force_default_wallpaper = 0`, `misc:disable_hyprland_logo = true`,
  `misc:disable_splash_rendering = true` e `misc:background_color = rgb(a6a18d)` (um `pcall` por
  opção): atrás do shell, enquanto ele sobe depois do login e quando reinicia (update, queda), o
  Hyprland pinta a cor lisa do papel do menu, não o papel de parede de anime nem o logo padrão dele.
  Uma linha da pessoa depois do include vence. *(Emenda de 04.12, `fix-login-fundo`, achado do U122.)*

O arquivo não escreve em nada e não define regras de janela da pessoa.
