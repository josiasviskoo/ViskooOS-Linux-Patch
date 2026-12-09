#!/usr/bin/env bash
# DesViskar OS (Cutefish) — tira a marca Viskoo do sistema e mantém todo o resto do visual.
#
# REMOVE:   logo ViskooOS da tela de BOOT (Plymouth), de Configurações > Sobre, do tema de ícones,
#           do atalho de apps e os papéis de parede ViskooOS (também da tela de login, que segue o papel de parede).
# TEXTO:    os temas "ViskooOS" (GTK, ícones e cursor) são renomeados (padrão: "Laranja"),
#           então o nome ViskooOS some de Configurações; o atalho vira "Instalar Apps".
# DEVOLVE:  logo oficial do Cutefish no boot e em Sobre, e o papel de parede padrão do Cutefish.
# MANTÉM:   modo escuro, destaque laranja, botões coloridos, cores dos apps GTK, dock,
#           pastas laranja, cursor, fontes, Zen Browser e os apps instalados.
#
# Uso:  bash DesViskar-OS.sh
#       NOVO_NOME=MeuTema bash DesViskar-OS.sh   (escolhe o novo nome dos temas)
# Para remover TUDO do ViskooOS:  bash uninstall.sh
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=ViskooOS/cutefish.sh
source "$ROOT/ViskooOS/cutefish.sh"
NOVO="${NOVO_NOME:-Laranja}"

[ "$(id -u)" -ne 0 ] || { echo "Não rode como root; o script pede sudo quando precisa."; exit 1; }
if ! [[ "$NOVO" =~ ^[A-Za-z0-9._-]+$ ]] || [[ "${NOVO,,}" == *viskoo* ]]; then
  echo "NOVO_NOME inválido: use só letras, números, ponto, hífen ou _ (e sem 'viskoo')."; exit 1
fi
require_session

echo "DesViskar OS: o logo e o nome ViskooOS serão removidos do boot, de Sobre e dos temas."
echo "Os temas passam a se chamar \"$NOVO\". Cores, janelas e o dock continuam como estão."
read -r -p "Continuar? [s/N] " r
[[ "$r" =~ ^[sSyY]$ ]] || { echo "Cancelado."; exit 0; }
sudo -v || { echo "Senha não confirmada."; exit 1; }
mkdir -p "$STATE"

# 1. Tema de ícones: tira os logos ViskooOS (pastas laranja e cursor ficam)
ICON_DIR="$HOME/.icons/ViskooOS"; [ -d "$ICON_DIR" ] || ICON_DIR="$HOME/.icons/$NOVO"
if [ -d "$ICON_DIR" ]; then
  log "Removendo o logo ViskooOS do tema de ícones"
  for f in scalable/apps/{distributor-logo,start-here,viskooos}.svg \
           symbolic/actions/{distributor-logo,start-here,viskooos}-symbolic.svg; do
    [ -e "$ICON_DIR/$f" ] && rm -f -- "$ICON_DIR/$f" && ok "removido: $ICON_DIR/$f"
  done
fi

# 2. Texto "ViskooOS": renomeia os temas GTK/ícones/cursor e troca o nome dentro dos arquivos
log "Tirando o nome ViskooOS dos temas (novo nome: $NOVO)"
for base in "$HOME/.themes" "$HOME/.icons"; do
  de="$base/ViskooOS"; para="$base/$NOVO"
  if [ -d "$de" ]; then
    if [ -e "$para" ]; then warn "$para já existe; mantendo $de (use NOVO_NOME=outro)"; continue; fi
    mv -- "$de" "$para" && ok "renomeado: $de → $para"
  fi
  [ -d "$para" ] && grep -rlI 'ViskooOS' "$para" 2> /dev/null | while IFS= read -r f; do
    sed -i "s/ViskooOS/$NOVO/g" "$f"
  done
done
ICON_DIR="$HOME/.icons/$NOVO"
[ -f "$ICON_DIR/icon-theme.cache" ] && gtk-update-icon-cache -f -q "$ICON_DIR" 2> /dev/null
# os @import do gtk.css apontam para ~/.themes/<nome>
if [ -d "$HOME/.themes/$NOVO" ]; then
  css_add "$HOME/.config/gtk-3.0/gtk.css" "$HOME/.themes/$NOVO/gtk-3.0/gtk-dark.css"
  css_add "$HOME/.config/gtk-4.0/gtk.css" "$HOME/.themes/$NOVO/gtk-4.0/libadwaita.css"
  ok "gtk.css apontando para ~/.themes/$NOVO"
fi
[ "$(apget iconTheme)" = ViskooOS ] && ap setIconTheme s "$NOVO" && ok "ícones = $NOVO"
[ "$(apget cursorTheme)" = ViskooOS ] && ap setCursorTheme s "$NOVO" && ok "cursor = $NOVO"
# o uninstall.sh continua achando os arquivos renomeados
[ -f "$MANIFEST" ] && sed -i -E "s#/(\.themes|\.icons)/ViskooOS(/|\$)#/\1/$NOVO\2#" "$MANIFEST"

# 3. Logo de Configurações > Sobre: devolve o original (dpkg-divert)
divs="$(LC_ALL=C dpkg-divert --list 2> /dev/null | awk '$NF == "viskooos" {print $3}')"
if [ -n "$divs" ]; then
  log "Devolvendo o logo original do Cutefish (Configurações > Sobre)"
  while IFS= read -r dst; do
    [ -n "$dst" ] || continue
    sudo rm -f -- "$dst"
    if sudo dpkg-divert --package viskooos --rename --remove "$dst" > /dev/null; then ok "restaurado: $dst"
    else warn "não consegui remover o desvio de $dst"; fi
    # sem o original guardado, reinstala o pacote dono do arquivo
    if [ ! -e "$dst" ]; then
      pkg="$(dpkg-query -S "$dst" 2> /dev/null | head -1 | cut -d: -f1)"
      [ -n "$pkg" ] && sudo apt-get install -y --reinstall "$pkg"
    fi
  done <<< "$divs"
fi

# 4. Tela de boot (Plymouth): volta para o tema do Cutefish
PLY_DIR="/usr/share/plymouth/themes/viskooos"
if [ -d "$PLY_DIR" ] || [ "$(plymouth-set-default-theme 2> /dev/null)" = viskooos ]; then
  log "Restaurando a tela de boot do Cutefish"
  prev=""
  [ -s "$STATE/plymouth.previous" ] && prev="$(cat "$STATE/plymouth.previous")"
  if [ -n "$prev" ] && [ "$prev" != viskooos ] && [ -d "/usr/share/plymouth/themes/$prev" ]; then
    sudo plymouth-set-default-theme "$prev"
  elif [ -d /usr/share/plymouth/themes/cutefish-logo ]; then
    sudo plymouth-set-default-theme cutefish-logo
  else
    sudo plymouth-set-default-theme --reset
  fi
  sudo rm -rf -- "$PLY_DIR"
  log "Recriando initramfs de todos os kernels (pode demorar ~1 min)"
  sudo update-initramfs -u -k all
  ok "tema de boot: $(plymouth-set-default-theme 2> /dev/null)"
fi

# 5. Papéis de parede ViskooOS (a tela de login acompanha o papel de parede)
log "Removendo os papéis de parede ViskooOS"
WP_DIR="$HOME/.local/share/backgrounds/viskooos"
cur="$(apget wallpaper)"
if [[ "$cur" == *viskoo* ]] || grep -qxF "$cur" "$STATE/user-wallpapers" 2> /dev/null; then
  for f in /usr/share/backgrounds/cutefishos/default.jpg /usr/share/backgrounds/cutefishos/*; do
    [ -f "$f" ] && { ap setWallpaper s "$f"; ok "papel de parede: $f"; break; }
  done
fi
ap removeWallpaperFolder s "$WP_DIR" 2> /dev/null || true
if [ -s "$STATE/user-wallpapers" ]; then
  while IFS= read -r w; do
    [ -n "$w" ] && ap removeUserWallpaper s "$w" 2> /dev/null && ok "removido: $w"
  done < "$STATE/user-wallpapers"
  rm -f "$STATE/user-wallpapers"
fi
[ -e "$WP_DIR" ] && rm -rf -- "$WP_DIR" && ok "removido: $WP_DIR"
rmdir "$HOME/.local/share/backgrounds" 2> /dev/null || true
# versão instalada para todos os usuários por ViskooOS/wallpapers/instalar-papel-de-parede.sh
[ -d /usr/share/backgrounds/cutefishos/viskooos ] && sudo rm -rf -- /usr/share/backgrounds/cutefishos/viskooos &&
  ok "removido: /usr/share/backgrounds/cutefishos/viskooos"
# o backup do uninstall.sh não pode voltar para um papel de parede que não existe mais
[ -f "$BACKUP" ] && sed -i '/setWallpaper.*viskoo/d' "$BACKUP"

# 6. Atalho de apps no menu: sem logo e sem o nome ViskooOS.
#    A marca "sem-marca" faz o install-apps.sh / viskooos-apps.py manterem isso nas próximas execuções.
touch "$STATE/sem-marca"
DESK="$HOME/.local/share/applications/viskooos-apps.desktop"
if [ -f "$DESK" ]; then
  sed -i 's|^Icon=.*|Icon=system-software-install|; s|^Name=.*|Name=Instalar Apps|' "$DESK" &&
    ok "atalho do menu: \"Instalar Apps\" com ícone genérico"
  update-desktop-database "$HOME/.local/share/applications" 2> /dev/null || true
fi

# 7. Conferência final
log "Conferindo"
left=0
[ -d "$PLY_DIR" ] && { warn "ainda existe: $PLY_DIR"; left=1; }
[ -n "$(LC_ALL=C dpkg-divert --list 2> /dev/null | awk '$NF == "viskooos"')" ] && { warn "ainda há logos desviados"; left=1; }
for k in iconTheme cursorTheme wallpaper; do
  v="$(apget "$k")"
  [[ "$v" == *[vV]iskoo* ]] && { warn "$k ainda é $v"; left=1; }
done
[ "$left" = 0 ] && ok "nenhum logo ou nome ViskooOS restante no boot, login, Sobre e temas"

log "Pronto! O logo do Cutefish volta na tela de boot na próxima reinicialização."
echo "Obs.: rodar o install.sh de novo traz o logo, o nome e os papéis de parede ViskooOS de volta."
