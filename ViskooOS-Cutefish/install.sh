#!/usr/bin/env bash
# ViskooOS — instalador de personalização do Cutefish (Debian 13, desktop Cutefish sobre Wayland)
# Uso:  bash install.sh          (num terminal DENTRO da sessão do Cutefish)
# Variáveis opcionais (ex.: WALLPAPER="liberdade-na-estrada-ao-por-do-sol.png" bash install.sh):
#   ICON_THEME, CURSOR_THEME, ACCENT, WALLPAPER, FONT, FIXED_FONT, DOCK_ICON_SIZE, DOCK_VISIBILITY,
#   SKIP_APT=1, SKIP_BOOT=1, SKIP_BRANDING=1
# Para desfazer:  bash uninstall.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="$ROOT/ViskooOS"
# shellcheck source=ViskooOS/cutefish.sh
source "$SRC/cutefish.sh"

ICON_THEME="${ICON_THEME:-ViskooOS}"        # pastas laranja + logo ViskooOS, herda os ícones do Cutefish
CURSOR_THEME="${CURSOR_THEME:-ViskooOS}"    # DMZ preto com contorno laranja (alternativa: BibataMOD)
# Cor de destaque do Cutefish, pela ordem de Configurações > Aparência:
#   0 azul, 1 vermelho, 2 verde, 3 roxo, 4 rosa, 5 laranja, 6 cinza
ACCENT="${ACCENT:-5}"
WALLPAPER="${WALLPAPER:-motocicleta-custom-em-garagem-industrial.png}"   # nome do arquivo em ViskooOS/wallpapers
FONT="${FONT:-DM Sans}"                     # interface (as mesmas de viskoo.com.br)
FIXED_FONT="${FIXED_FONT:-DM Mono}"         # terminal/código
# Dock ViskooOS: embaixo, flutuante, ícones 56px e "ocultar inteligente" (some quando uma janela encosta nele)
DOCK_DIRECTION=1                            # 0 esquerda, 1 embaixo, 2 direita
DOCK_STYLE=0                                # 0 flutuante, 1 encostado na borda
DOCK_VISIBILITY="${DOCK_VISIBILITY:-2}"     # 0 sempre visível, 1 sempre oculto, 2 ocultar inteligente
DOCK_ICON_SIZE="${DOCK_ICON_SIZE:-56}"
# Para o instalador de apps (viskooos-apps.py, GTK4/libadwaita) e as interfaces reserva
PACKAGES=(python3-gi gir1.2-gtk-4.0 gir1.2-adw-1 zenity whiptail)

[ -d "$SRC" ] || { echo "Pasta $SRC não encontrada."; exit 1; }
[ "$(id -u)" -ne 0 ] || { echo "Não rode como root; o script pede sudo quando precisa."; exit 1; }
command -v dpkg > /dev/null || { echo "Este instalador é para o Cutefish (Debian)."; exit 1; }
require_session
mkdir -p "$STATE"
touch "$MANIFEST" "$PKGS_NEW"

# 0. Backup das configurações atuais (somente na primeira vez)
#    Formato: alvo<TAB>método<TAB>assinatura<TAB>valor — o uninstall.sh só repete as chamadas.
if [ ! -s "$BACKUP" ]; then
  log "Salvando configurações atuais em $BACKUP"
  {
    printf 'ap\tsetDarkMode\tb\t%s\n'             "$(apget isDarkMode)"
    printf 'ap\tsetDarkModeSchedule\ti\t%s\n'     "$(apget darkModeSchedule)"
    printf 'ap\tsetAccentColor\ti\t%s\n'          "$(apget accentColor)"
    printf 'ap\tsetColoredWindowControls\tb\t%s\n' "$(apget coloredWindowControls)"
    printf 'ap\tsetIconTheme\ts\t%s\n'            "$(apget iconTheme)"
    printf 'ap\tsetCursorTheme\ts\t%s\n'          "$(apget cursorTheme)"
    printf 'ap\tsetSystemFont\ts\t%s\n'           "$(apget systemFont)"
    printf 'ap\tsetSystemFixedFont\ts\t%s\n'      "$(apget systemFixedFont)"
    printf 'ap\tsetBackgroundType\ti\t%s\n'       "$(apget backgroundType)"
    printf 'ap\tsetWallpaper\ts\t%s\n'            "$(apget wallpaper)"
    printf 'dock\tsetDirection\ti\t%s\n'          "$(dock_get Direction 1)"
    printf 'dock\tsetStyle\ti\t%s\n'              "$(dock_get Style 0)"
    printf 'dock\tsetVisibility\ti\t%s\n'         "$(dock_get Visibility 0)"
    printf 'dock\tsetIconSize\ti\t%s\n'           "$(dock_get IconSize 54)"
  } > "$BACKUP"
else
  log "Backup já existe ($BACKUP) — mantendo o original"
fi

# 1. Pacotes
if [ "${SKIP_APT:-0}" != "1" ]; then
  log "Instalando pacotes (sudo)"
  for p in "${PACKAGES[@]}"; do
    if ! dpkg -s "$p" > /dev/null 2>&1; then
      grep -qx "$p" "$PKGS_NEW" || echo "$p" >> "$PKGS_NEW"
    fi
  done
  sudo apt-get update || warn "apt-get update falhou (sem internet ou repositório fora do ar?)"
  # Um pacote pela metade (ex.: um .deb instalado com dpkg -i sem as dependências) trava o APT
  # inteiro com "Dependências desencontradas". Conserta antes de instalar.
  sudo dpkg --configure -a || true
  sudo apt-get -f install -y || true
  if ! sudo apt-get install -y "${PACKAGES[@]}"; then
    warn "Não foi possível instalar: ${PACKAGES[*]}"
    warn "O visual será aplicado mesmo assim, mas o ViskooOS Apps vai abrir só no terminal."
    warn "Veja o erro acima e, depois de resolver, rode: sudo apt-get -f install && bash install.sh"
  fi
fi

# 2. Tema GTK, ícones e cursores
#    O Cutefish força o tema GTK "Adwaita-dark" a cada login; o laranja ViskooOS entra pelo gtk.css do
#    usuário (passo 3). Os ícones e cursores ficam em ~/.icons, onde o Cutefish procura.
log "Copiando tema GTK, ícones e cursores"
for d in ~/.themes ~/.icons; do track "$d"; mkdir -p "$d"; done
put "$SRC/_.themes/ViskooOS" ~/.themes/ViskooOS
for d in "$SRC/_.icons"/*/; do
  name="$(basename "$d")"
  put "${d%/}" ~/.icons/"$name"
done
command -v gtk-update-icon-cache > /dev/null && gtk-update-icon-cache -f -q ~/.icons/ViskooOS 2> /dev/null || true

# 3. Apps GTK (Arquivos de terceiros, Firefox/GTK, apps Flatpak GTK3/GTK4/libadwaita)
#    Uma linha "@import ...; /* ViskooOS */" logo depois do @import do Cutefish (que ele mantém na 1ª linha)
log "Aplicando as cores ViskooOS nos apps GTK"
css_add ~/.config/gtk-3.0/gtk.css "$HOME/.themes/ViskooOS/gtk-3.0/gtk-dark.css"
css_add ~/.config/gtk-4.0/gtk.css "$HOME/.themes/ViskooOS/gtk-4.0/libadwaita.css"
ok "~/.config/gtk-3.0/gtk.css e ~/.config/gtk-4.0/gtk.css"

# 4. Fontes do sistema: DM Sans (interface) + DM Mono (terminal/código)
log "Instalando fontes $FONT e $FIXED_FONT"
FONT_DIR="$HOME/.local/share/fonts/ViskooOS"
track "$HOME/.local/share/fonts"; track "$FONT_DIR"; mkdir -p "$FONT_DIR"
cp "$SRC/fonts/"*.ttf "$SRC/fonts/OFL-DMSans-DMMono.txt" "$FONT_DIR/"
fc-cache -f "$FONT_DIR" > /dev/null 2>&1 || true
ap setSystemFont s "$FONT"
ap setSystemFixedFont s "$FIXED_FONT"

# 5. Wallpapers: a pasta entra em Configurações > Papel de parede e o padrão é aplicado.
#    A tela de login (cutefish-dm) recebe o mesmo papel de parede sozinha.
log "Instalando wallpapers"
WP_DIR="$HOME/.local/share/backgrounds/viskooos"
track "$HOME/.local/share/backgrounds"; track "$WP_DIR"; mkdir -p "$WP_DIR"
shopt -s nullglob nocaseglob
for f in "$SRC/wallpapers/"*.{png,jpg,jpeg,webp}; do
  cp -a "$f" "$WP_DIR/$(slug "$(basename "$f")")"
done
shopt -u nocaseglob
WALLPAPER="$(slug "$WALLPAPER")"
[ -f "$WP_DIR/$WALLPAPER" ] || { echo "Wallpaper $WALLPAPER não encontrado em $SRC/wallpapers"; exit 1; }
ap addWallpaperFolder s "$WP_DIR"
ap setBackgroundType i 0
ap setWallpaper s "$WP_DIR/$WALLPAPER"
# o Cutefish guarda uma cópia em ~/.local/share/backgrounds/cutefish/user; o uninstall.sh a remove
cur_wp="$(apget wallpaper)"
case "$cur_wp" in
  "$WP_DIR"/*) ;;
  ?*) grep -qxF "$cur_wp" "$STATE/user-wallpapers" 2> /dev/null || echo "$cur_wp" >> "$STATE/user-wallpapers" ;;
esac
ok "papel de parede: $cur_wp"

# 6. Aparência: modo escuro fixo, destaque laranja, botões coloridos (fechar/minimizar/maximizar), ícones e cursor
log "Aplicando modo escuro, destaque laranja, ícones e cursor"
ap setDarkModeSchedule i 0          # 0 = nunca troca sozinho (senão o pôr do sol desfaz o modo escuro)
ap setDarkMode b true
ap setAccentColor i "$ACCENT"
ap setColoredWindowControls b true  # bolinhas vermelha/amarela/verde, estilo macOS
ap setIconTheme s "$ICON_THEME"
ap setCursorTheme s "$CURSOR_THEME"

# 7. Dock
log "Configurando o dock"
if dock_running; then
  dock setDirection i "$DOCK_DIRECTION"
  dock setStyle i "$DOCK_STYLE"
  dock setVisibility i "$DOCK_VISIBILITY"
  dock setIconSize i "$DOCK_ICON_SIZE"
  ok "embaixo, flutuante, ${DOCK_ICON_SIZE}px"
else
  warn "o dock (org.cutefish.Dock) não respondeu; ajuste em Configurações > Dock"
fi

# 8. Logo ViskooOS em Configurações > Sobre
#    dpkg-divert guarda o original (.cutefish) e impede que atualizações tragam o logo de volta.
if [ "${SKIP_BRANDING:-0}" != "1" ]; then
  ABOUT_LOGO=/usr/share/cutefish-settings/images/logo.svg
  if [ -e "$ABOUT_LOGO" ] || dpkg-divert --list "$ABOUT_LOGO" | grep -q viskooos; then
    log "Logo ViskooOS em Configurações > Sobre (sudo)"
    if ! dpkg-divert --list "$ABOUT_LOGO" | grep -q viskooos; then
      sudo dpkg-divert --package viskooos --divert "$ABOUT_LOGO.cutefish" --rename --add "$ABOUT_LOGO" > /dev/null
    fi
    sudo install -D -m 644 "$SRC/branding/about-logo.svg" "$ABOUT_LOGO"
    ok "$ABOUT_LOGO"
  fi
fi

# 9. Tela de boot (Plymouth) — precisa de sudo
if [ "${SKIP_BOOT:-0}" != "1" ]; then
  if command -v plymouth-set-default-theme > /dev/null; then
    log "Instalando logo ViskooOS na tela de boot (Plymouth)"
    PLY_DIR="/usr/share/plymouth/themes/viskooos"
    if [ ! -s "$STATE/plymouth.previous" ]; then
      prev="$(plymouth-set-default-theme 2> /dev/null || true)"
      [ "$prev" = viskooos ] || echo "$prev" > "$STATE/plymouth.previous"
    fi
    # tema em script, estilo Apple: logo + barra de progresso fina
    sudo rm -rf -- "$PLY_DIR"
    sudo mkdir -p "$PLY_DIR"
    for f in logo.png progress-track.png progress-fill.png viskooos.script viskooos.plymouth; do
      sudo install -m 644 "$SRC/plymouth/$f" "$PLY_DIR/$f"
    done
    sudo plymouth-set-default-theme viskooos
    log "Recriando initramfs de todos os kernels (pode demorar ~1 min)"
    sudo update-initramfs -u -k all
  else
    warn "plymouth não está instalado; tela de boot mantida"
  fi
fi

sort -u -o "$MANIFEST" "$MANIFEST"
log "Concluído! O visual já está aplicado."
echo "Apps GTK que estavam abertos: feche e abra de novo. A tela de boot muda na próxima reinicialização."
echo "Para desfazer tudo:  bash \"$ROOT/uninstall.sh\""
