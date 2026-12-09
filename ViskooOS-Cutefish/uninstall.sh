#!/usr/bin/env bash
# ViskooOS — desinstalador para o Cutefish: volta o sistema como estava antes do install.sh
# Uso:  bash uninstall.sh                (pergunta se remove os pacotes apt)
#       REMOVE_APT=1 bash uninstall.sh   (remove os pacotes sem perguntar)
#       REMOVE_APT=0 bash uninstall.sh   (mantém os pacotes)
# Rode num terminal DENTRO da sessão do Cutefish.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=ViskooOS/cutefish.sh
source "$ROOT/ViskooOS/cutefish.sh"

[ "$(id -u)" -ne 0 ] || { echo "Não rode como root."; exit 1; }
require_session

WP_DIR="$HOME/.local/share/backgrounds/viskooos"

# 1. Configurações: repete as chamadas guardadas no backup; sem backup, volta ao padrão do Cutefish
if [ -s "$BACKUP" ]; then
  log "Restaurando configurações originais"
  while IFS=$'\t' read -r target method sig value; do
    [ -n "$target" ] || continue
    case "$target" in
      ap)
        # o papel de parede original pode ter sido um ViskooOS (instalação repetida) ou ter sumido
        if [ "$method" = setWallpaper ] && { [ -z "$value" ] || [[ "$value" == *viskoo* ]] || [ ! -e "${value#file://}" ]; }; then
          continue
        fi
        ap "$method" "$sig" "$value" 2> /dev/null || warn "não consegui restaurar $method = $value" ;;
      dock)
        dock_running && { dock "$method" "$sig" "$value" 2> /dev/null || warn "não consegui restaurar o dock ($method)"; } ;;
    esac
  done < "$BACKUP"
else
  log "Backup não encontrado — voltando ao padrão do Cutefish"
  ap setDarkModeSchedule i 0; ap setDarkMode b false; ap setAccentColor i 0
  ap setColoredWindowControls b false; ap setIconTheme s Cutefish; ap setCursorTheme s default
  ap setSystemFont s Inter; ap setSystemFixedFont s "Noto Mono"
  if dock_running; then dock setDirection i 1; dock setStyle i 0; dock setVisibility i 0; dock setIconSize i 54; fi
fi
# papel de parede: se ainda for um ViskooOS, volta para o padrão do Cutefish
if [[ "$(apget wallpaper)" == *viskoo* ]] || grep -qxF "$(apget wallpaper)" "$STATE/user-wallpapers" 2> /dev/null; then
  for f in /usr/share/backgrounds/cutefishos/default.jpg /usr/share/backgrounds/cutefishos/*; do
    [ -f "$f" ] && { ap setWallpaper s "$f"; break; }
  done
fi
# pasta de wallpapers ViskooOS e as cópias que o Cutefish fez
ap removeWallpaperFolder s "$WP_DIR" 2> /dev/null || true
if [ -s "$STATE/user-wallpapers" ]; then
  while IFS= read -r w; do
    [ -n "$w" ] && ap removeUserWallpaper s "$w" 2> /dev/null && echo "  removido: $w"
  done < "$STATE/user-wallpapers"
fi

# 2. gtk.css: tira só as linhas do ViskooOS (o @import do Cutefish e o resto ficam)
css_del "$HOME/.config/gtk-3.0/gtk.css"
css_del "$HOME/.config/gtk-4.0/gtk.css"

# 3. Arquivos copiados pelo instalador (só os que ele criou)
if [ -s "$MANIFEST" ]; then
  log "Removendo arquivos instalados"
  # ordem reversa: conteúdo antes das pastas-pai
  sort -r "$MANIFEST" | while IFS= read -r p; do
    case "$p" in "$HOME"/?*) ;; *) echo "  ignorado (fora do HOME): $p"; continue ;; esac
    [ -e "$p" ] || continue
    if [ -d "$p" ] && [[ "$p" =~ /(\.themes|\.icons|backgrounds|fonts)$ ]]; then
      rmdir "$p" 2> /dev/null && echo "  pasta vazia removida: $p" || echo "  mantida (tem outros arquivos): $p"
    else
      rm -rf -- "$p" && echo "  removido: $p"
    fi
  done
  fc-cache -f > /dev/null 2>&1 || true
else
  log "Manifesto não encontrado — nada de arquivos para remover automaticamente"
  echo "  Remova manualmente, se quiser: ~/.themes/ViskooOS ~/.icons/ViskooOS ~/.icons/BibataMOD $WP_DIR ~/.local/share/fonts/ViskooOS"
fi

# 4. Tela de boot (Plymouth): volta ao tema anterior (normalmente cutefish-logo)
PLY_DIR="/usr/share/plymouth/themes/viskooos"
if [ -d "$PLY_DIR" ] || [ "$(plymouth-set-default-theme 2> /dev/null)" = viskooos ]; then
  log "Restaurando a tela de boot original"
  prev=""
  [ -s "$STATE/plymouth.previous" ] && prev="$(cat "$STATE/plymouth.previous")"
  if [ -n "$prev" ] && [ "$prev" != viskooos ] && [ -d "/usr/share/plymouth/themes/$prev" ]; then
    sudo plymouth-set-default-theme "$prev"
  else
    sudo plymouth-set-default-theme --reset
  fi
  sudo rm -rf -- "$PLY_DIR"
  log "Recriando initramfs de todos os kernels (pode demorar ~1 min)"
  sudo update-initramfs -u -k all
fi

# 5. Logo de Configurações > Sobre: devolve o original (dpkg-divert)
# LC_ALL=C: em português a saída é "desvio de ... por viskooos"
divs="$(LC_ALL=C dpkg-divert --list 2> /dev/null | awk '$NF == "viskooos" {print $3}')"
if [ -n "$divs" ]; then
  log "Devolvendo os logos originais do Cutefish"
  for dst in $divs; do
    sudo rm -f -- "$dst"
    sudo dpkg-divert --package viskooos --rename --remove "$dst" > /dev/null && echo "  restaurado: $dst"
  done
fi

# 6. Pacotes apt que o instalador adicionou
if [ -s "$PKGS_NEW" ]; then
  mapfile -t pkgs < "$PKGS_NEW"
  ans="${REMOVE_APT:-}"
  if [ -z "$ans" ]; then
    read -r -p "Remover os pacotes instalados pelo ViskooOS (${pkgs[*]})? [s/N] " r
    [[ "$r" =~ ^[sSyY]$ ]] && ans=1 || ans=0
  fi
  if [ "$ans" = "1" ]; then
    log "Removendo pacotes: ${pkgs[*]}"
    sudo apt-get remove -y "${pkgs[@]}" && sudo apt-get autoremove -y
  else
    echo "Pacotes mantidos."
  fi
fi

rm -rf -- "$STATE"
log "Pronto! O visual original do Cutefish voltou. Apps GTK abertos: feche e abra de novo."
