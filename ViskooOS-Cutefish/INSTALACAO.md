# ViskooOS — Personalização do Cutefish

Pasta auto-instalável para deixar um **Cutefish recém-instalado** com o visual ViskooOS: modo escuro com destaque laranja, botões das janelas coloridos (estilo macOS), ícones com pastas laranja, cursor preto/laranja, fontes DM Sans/DM Mono, papéis de parede próprios (também na tela de login), dock flutuante e **logo ViskooOS na tela de boot** e em *Configurações → Sobre*. Tudo pode ser desfeito com `uninstall.sh`.

> Feito para o **Cutefish atual** (cutefish.org): **Debian 13 "trixie"**, desktop próprio em C++/Skia sobre **Wayland** (`cutefish-compositor`, `cutefish-core`, `cutefish-dm`), `amd64` e `arm64`.
> **Não serve** para o CutefishOS antigo (2021–2022, Qt/QML + KWin): lá as configurações ficavam em outro lugar.

> Histórico de mudanças: veja [`ATUALIZACOES.md`](ATUALIZACOES.md). A versão para Ubuntu GNOME está em [`../ViskooOS-Ubuntu`](../ViskooOS-Ubuntu/INSTALACAO.md).

---

## 1. Conteúdo da pasta

```
ViskooOS-Cutefish/
├── INSTALACAO.md          ← este guia
├── install.sh             ← instalador automático
├── uninstall.sh           ← desfaz tudo e volta como era antes
├── DesViskar-OS.sh        ← tira só a marca ViskooOS e mantém o visual
├── install-apps.sh        ← ViskooOS Apps: instalador de aplicativos
├── viskooos-apps.py       ← interface gráfica do ViskooOS Apps
└── ViskooOS/
    ├── cutefish.sh          funções comuns (D-Bus do Cutefish, backup, gtk.css)
    ├── _.themes/ViskooOS    cores ViskooOS para apps GTK 3/4 e libadwaita → ~/.themes
    ├── _.icons/ViskooOS     pastas laranja + logo ViskooOS + cursor DMZ preto/laranja → ~/.icons
    ├── _.icons/BibataMOD    cursor alternativo (Bibata Oil) → ~/.icons
    ├── fonts/               DM Sans e DM Mono (licença OFL)
    ├── wallpapers/          12 papéis de parede + instalar-papel-de-parede.sh (para todos os usuários)
    ├── plymouth/            tela de boot estilo Apple (logo, barra de progresso, script, preview.png)
    ├── branding/            about-logo.svg (Configurações → Sobre)
    └── zen/                 design ViskooOS do Zen Browser
```

### Por que é diferente do Ubuntu

| No Ubuntu GNOME | No Cutefish |
|---|---|
| `gsettings` + extensão User Themes | Serviço da sessão **`org.cutefish.Services`** (D-Bus). Aplica **na hora**, sem sair da sessão |
| Tema GTK `ViskooOS` escolhido no Ajustes | O Cutefish **força** `Adwaita`/`Adwaita-dark` a cada login. O laranja entra por uma linha `@import … /* ViskooOS */` no `~/.config/gtk-3.0/gtk.css` e no `gtk-4.0/gtk.css`, logo abaixo do `@import` do próprio Cutefish |
| Tema do GNOME Shell (painel, menus) | Não existe: barra de menus, dock e launcher são desenhados pelo compositor. Eles seguem o **modo escuro** e a **cor de destaque laranja** |
| Dash to Dock (`gsettings`) | Dock do compositor (`org.cutefish.Dock`): embaixo, flutuante, 56 px, ocultar inteligente |
| Botões das janelas configurados no tema | O Cutefish já usa fechar/minimizar/maximizar à esquerda; o script liga **Botões coloridos** |
| Logo na tela de login (GDM) e `monitors.xml` | A tela de login (`cutefish-dm`) **recebe o papel de parede sozinha**. Não tem logo de distribuição nem o problema do "pulo" das telas do GDM |
| `update-alternatives default.plymouth` | `plymouth-set-default-theme` (Debian); o tema original é `cutefish-logo` |
| Kvantum (apps Qt) e Plank | Fora: o plugin Qt do Cutefish força o estilo Fusion (seguindo modo escuro, fontes e ícones), e o dock é o do próprio Cutefish |
| Snap | O Cutefish não traz Snap: o ViskooOS Apps usa Flatpak/APT (Snap só se você instalar o snapd) |

---

## 2. Instalação automática (recomendado)

Abra o **Terminal do Cutefish** (precisa ser dentro da sessão gráfica, não por TTY/SSH) e rode:

```bash
cd ViskooOS-Cutefish
bash install.sh
```

O script pede a senha (sudo) para os pacotes, o logo de *Sobre* e a tela de boot.

### O que o script faz

0. Salva as configurações atuais em `~/.local/share/viskooos/cutefish.backup` (só na primeira vez).
1. Instala `python3-gi`, `gir1.2-gtk-4.0`, `gir1.2-adw-1`, `zenity` e `whiptail` (para o ViskooOS Apps) e anota quais eram novos.
2. Copia o tema GTK para `~/.themes/ViskooOS` e os ícones/cursores para `~/.icons`.
3. Põe as cores ViskooOS nos apps GTK (`gtk.css`).
4. Instala as fontes **DM Sans** (interface) e **DM Mono** (terminal) e as aplica.
5. Copia os papéis de parede para `~/.local/share/backgrounds/viskooos`, adiciona a pasta em *Configurações → Papel de parede* e aplica o padrão. A tela de login acompanha.
6. Aplica: modo escuro fixo, destaque **laranja**, **botões coloridos**, ícones `ViskooOS` e cursor `ViskooOS`.
7. Ajusta o dock.
8. Troca o logo de *Configurações → Sobre* (`dpkg-divert`: o original fica guardado e as atualizações não trazem ele de volta).
9. Instala a tela de boot ViskooOS e recria o initramfs de todos os kernels.

> **"Dependências desencontradas"?** Algum pacote ficou instalado pela metade (comum com `.deb` instalado por `dpkg -i`), e isso trava o APT inteiro. O script já tenta consertar sozinho (`dpkg --configure -a` + `apt-get -f install`). Se ainda assim falhar, ele aplica o visual e avisa; rode `sudo apt --fix-broken install` e depois `bash install.sh` de novo.

Não precisa sair da sessão: o visual muda na hora. Apps GTK que já estavam abertos precisam ser reabertos, e a tela de boot muda na próxima reinicialização.

### Opções

```bash
WALLPAPER="liberdade-na-estrada-ao-por-do-sol.png" bash install.sh   # outro papel de parede
CURSOR_THEME=BibataMOD bash install.sh                               # cursor Bibata
ACCENT=0 bash install.sh               # destaque: 0 azul, 1 vermelho, 2 verde, 3 roxo, 4 rosa, 5 laranja, 6 cinza
DOCK_VISIBILITY=0 bash install.sh      # dock: 0 sempre visível, 1 sempre oculto, 2 ocultar inteligente
DOCK_ICON_SIZE=48 bash install.sh
SKIP_APT=1 SKIP_BOOT=1 SKIP_BRANDING=1 bash install.sh   # pula pacotes / tela de boot / logo de Sobre
```

---

## 3. Instalação manual (passo a passo)

As mesmas mudanças, uma a uma (os comandos usam o serviço do Cutefish, como o *Configurações* faz):

```bash
cd ViskooOS-Cutefish/ViskooOS
AP="busctl --user call org.cutefish.Services /org/cutefish/Services/Appearance org.cutefish.Services.Appearance"
DOCK="busctl --user call org.cutefish.Dock /Dock org.cutefish.Dock"

mkdir -p ~/.themes ~/.icons ~/.local/share/fonts/ViskooOS ~/.local/share/backgrounds/viskooos
cp -a _.themes/ViskooOS ~/.themes/
cp -a _.icons/. ~/.icons/
cp fonts/*.ttf ~/.local/share/fonts/ViskooOS/ && fc-cache -f
cp wallpapers/*.png ~/.local/share/backgrounds/viskooos/

$AP setDarkModeSchedule i 0
$AP setDarkMode b true
$AP setAccentColor i 5                # laranja
$AP setColoredWindowControls b true
$AP setIconTheme s ViskooOS
$AP setCursorTheme s ViskooOS
$AP setSystemFont s "DM Sans"
$AP setSystemFixedFont s "DM Mono"
$AP addWallpaperFolder s ~/.local/share/backgrounds/viskooos
$AP setWallpaper s ~/.local/share/backgrounds/viskooos/motocicleta-custom-em-garagem-industrial.png
$DOCK setVisibility i 2
$DOCK setIconSize i 56
```

Apps GTK: acrescente, **logo abaixo da 1ª linha** (o `@import` do Cutefish), em `~/.config/gtk-3.0/gtk.css`:

```css
@import url("file:///home/SEU_USUARIO/.themes/ViskooOS/gtk-3.0/gtk-dark.css"); /* ViskooOS */
```

e em `~/.config/gtk-4.0/gtk.css`:

```css
@import url("file:///home/SEU_USUARIO/.themes/ViskooOS/gtk-4.0/libadwaita.css"); /* ViskooOS */
```

### Tela de boot (Plymouth) — estilo Apple

Fundo preto, **logo ViskooOS branco no centro exato da tela** e uma **barra de progresso fina e arredondada** embaixo. Se o disco for criptografado, o campo de senha aparece no lugar da barra. Veja `ViskooOS/plymouth/preview.png`.

```bash
cd ViskooOS-Cutefish/ViskooOS/plymouth
sudo mkdir -p /usr/share/plymouth/themes/viskooos
sudo install -m644 logo.png progress-track.png progress-fill.png viskooos.script viskooos.plymouth /usr/share/plymouth/themes/viskooos/
sudo plymouth-set-default-theme viskooos
sudo update-initramfs -u -k all
```

Para voltar: `sudo plymouth-set-default-theme cutefish-logo && sudo update-initramfs -u -k all`.

O menu do GRUB continua com o tema do Cutefish (`/usr/share/grub/themes/cutefish`).

---

## 4. Desinstalar / voltar como era antes

```bash
bash uninstall.sh                 # pergunta se remove os pacotes apt
REMOVE_APT=1 bash uninstall.sh    # remove os pacotes sem perguntar
```

Ele restaura as configurações do backup (modo escuro, destaque, ícones, cursor, fontes, papel de parede e dock), tira as linhas `/* ViskooOS */` dos `gtk.css`, apaga **só** os arquivos que o instalador criou, volta a tela de boot anterior, devolve o logo original de *Sobre* e, se você quiser, remove os pacotes que ele instalou.

### Tirar só a marca (DesViskar OS)

```bash
bash DesViskar-OS.sh                      # temas passam a se chamar "Laranja"
NOVO_NOME=MeuTema bash DesViskar-OS.sh
```

Remove o logo e o nome ViskooOS (boot, *Sobre*, ícones, papéis de parede, atalho de apps) e **mantém** o resto: modo escuro, laranja, botões coloridos, cores dos apps GTK, dock, pastas laranja, cursor e fontes.

---

## 5. Verificação rápida

```bash
AP="busctl --user get-property org.cutefish.Services /org/cutefish/Services/Appearance org.cutefish.Services.Appearance"
$AP isDarkMode; $AP accentColor; $AP iconTheme; $AP cursorTheme; $AP systemFont; $AP wallpaper
grep -n ViskooOS ~/.config/gtk-3.0/gtk.css ~/.config/gtk-4.0/gtk.css
plymouth-set-default-theme            # deve mostrar: viskooos
```

---

## Instalador de aplicativos (ViskooOS Apps)

```bash
bash install-apps.sh            # interface gráfica (GTK4/libadwaita)
bash install-apps.sh --zenity   # interface simples
bash install-apps.sh --tui      # menu no terminal
bash install-apps.sh --dry-run  # simula tudo, sem instalar nada
bash install-apps.sh --list     # lista o catálogo e o que já está instalado
```

Pede a senha **uma vez**, instala cada app isolado (se um falhar, os outros continuam) e cria o atalho **ViskooOS Apps** no menu. Log em `~/.local/share/viskooos/install-apps.log`.

Diferenças em relação ao Ubuntu:

- **Sem extensões do GNOME** (Compiz, Gerenciador de Extensões, Ajustes do GNOME) e **sem Snap Store**.
- **Flatpak + Flathub** é a fonte principal; fontes `snap:` só são tentadas se o `snapd` estiver instalado.
- **arm64:** VS Code e TeamViewer usam o `.deb` oficial arm64; o Chrome não tem versão arm64 (vai pelo Flatpak). Spotify, Discord, Slack e Bottles não existem para arm64 no Flathub e são pulados.
- **Pinta e Telegram** não estão no Debian 13: vêm só pelo Flatpak.
- **VirtualBox** (não está no Debian 13) foi trocado por **GNOME Boxes**.
- **ArtCraft:** Flatpak primeiro; o repositório APT deles (ainda sem assinatura) fica só como reserva.
- **Zen Browser** recebe o design ViskooOS (`ViskooOS/zen/`), como no Ubuntu.
- **IA:** **Claude** (repositório APT oficial da Anthropic), **ChatGPT** (`.deb` oficial da OpenAI, em prévia; ele mesmo cria o repositório de atualizações), **Claude Code** e **Codex CLI**. Os dois CLIs usam os instaladores oficiais, que rodam como **seu usuário** (sem senha) e põem o comando em `~/.local/bin`. Se o `claude`/`codex` não for encontrado depois, abra um terminal novo.
