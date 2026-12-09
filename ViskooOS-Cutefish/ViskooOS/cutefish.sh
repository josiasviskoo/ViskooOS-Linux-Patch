# ViskooOS para Cutefish — funções comuns (carregado com "source" pelos scripts da pasta)
#
# O Cutefish (Debian 13, desktop próprio em C++/Skia sobre Wayland) não usa gsettings para o visual:
# tudo passa pelo serviço da sessão org.cutefish.Services (cutefish-core), que grava em
# ~/.config/cutefish/services.conf e avisa os outros componentes. O dock é do compositor
# (org.cutefish.Dock, grava em ~/.config/cutefish/shell.conf). Mudar pelos serviços aplica NA HORA.

# No Debian, plymouth-set-default-theme e update-initramfs ficam em /usr/sbin, fora do PATH do usuário
case ":$PATH:" in *:/usr/sbin:*) ;; *) PATH="$PATH:/usr/sbin:/sbin" ;; esac

CF_SVC=org.cutefish.Services
CF_AP_PATH=/org/cutefish/Services/Appearance
CF_AP_IF=org.cutefish.Services.Appearance
CF_DOCK_SVC=org.cutefish.Dock
CF_SHELL_CONF="$HOME/.config/cutefish/shell.conf"   # [Dock] Direction, Style, Visibility, IconSize

STATE="$HOME/.local/share/viskooos"
BACKUP="$STATE/cutefish.backup"      # valores originais (salvos só na 1ª instalação), separados por TAB
MANIFEST="$STATE/files.manifest"     # arquivos/pastas criados pelo instalador
PKGS_NEW="$STATE/packages.new"       # pacotes que NÃO existiam antes
CSS_MARK="/* ViskooOS */"            # marca das linhas que o ViskooOS põe nos gtk.css

log()  { printf '\n\033[1;36m==> %s\033[0m\n' "$*"; }
ok()   { echo "  ✔ $*"; }
warn() { echo "  ⚠ $*"; }

cf_running()   { busctl --user status "$CF_SVC" > /dev/null 2>&1; }
dock_running() { busctl --user status "$CF_DOCK_SVC" > /dev/null 2>&1; }

# ap <método> <assinatura> <valor>   ex.: ap setAccentColor i 5
ap()   { busctl --user call "$CF_SVC" "$CF_AP_PATH" "$CF_AP_IF" "$@" > /dev/null; }
# dock <método> <assinatura> <valor> ex.: dock setIconSize i 56
dock() { busctl --user call "$CF_DOCK_SVC" /Dock "$CF_DOCK_SVC" "$@" > /dev/null; }

# apget <propriedade>  — valor atual (bool vira true/false; lista, uma por linha)
apget() {
  busctl --user --json=short get-property "$CF_SVC" "$CF_AP_PATH" "$CF_AP_IF" "$1" 2> /dev/null |
    python3 -I -c 'import json, sys
d = json.load(sys.stdin)["data"]
if isinstance(d, bool): print("true" if d else "false")
elif isinstance(d, list): print("\n".join(map(str, d)))
else: print(d)'
}

# dock_get <Chave> <padrão>  — lê o [Dock] de ~/.config/cutefish/shell.conf (o dock não tem leitura via D-Bus)
dock_get() {
  python3 -I - "$CF_SHELL_CONF" Dock "$1" "$2" <<'PY'
import configparser, sys
path, group, key, default = sys.argv[1:5]
c = configparser.RawConfigParser(strict=False, interpolation=None)
c.optionxform = str
try:
    c.read(path)
    print(c.get(group, key).strip().strip('"'))
except Exception:
    print(default)
PY
}

# css_add <gtk.css> <arquivo a importar>  — põe "@import ...; /* ViskooOS */" logo depois dos @import do
# topo. O Cutefish deixa o @import dele na 1ª linha e preserva o resto; o GTK ignora @import depois de regras.
css_add() {
  python3 -I - "$1" "$2" "$CSS_MARK" <<'PY'
import os, pathlib, sys
path, target, mark = sys.argv[1:4]
real = os.path.realpath(path)
os.makedirs(os.path.dirname(real), exist_ok=True)
lines = open(real).read().split("\n") if os.path.exists(real) else []
lines = [l for l in lines if mark not in l]
while lines and not lines[-1]:
    lines.pop()
i = 0
while i < len(lines) and lines[i].lstrip().startswith("@import"):
    i += 1
lines.insert(i, f'@import url("{pathlib.Path(target).as_uri()}"); {mark}')
open(real, "w").write("\n".join(lines) + "\n")
PY
}
# css_del <gtk.css>  — tira só as linhas do ViskooOS
css_del() {
  [ -e "$1" ] || return 0
  python3 -I - "$1" "$CSS_MARK" <<'PY'
import os, sys
path, mark = sys.argv[1:3]
real = os.path.realpath(path)
lines = [l for l in open(real).read().split("\n") if mark not in l]
while lines and not lines[-1]:
    lines.pop()
open(real, "w").write("\n".join(lines) + ("\n" if lines else ""))
PY
}

# Registra um caminho no manifesto apenas se ele ainda não existir (não apaga nada seu depois)
track() { [ -e "$1" ] || echo "$1" >> "$MANIFEST"; }
# Copia src -> dest registrando dest
put() {
  track "$2"; mkdir -p "$(dirname "$2")"
  if [ -d "$1" ]; then mkdir -p "$2"; cp -a "$1/." "$2/"; else cp -a "$1" "$2"; fi
}

# nomes padronizados: minúsculas, sem acento, sem espaço ("Pôr do Sol.png" -> "por-do-sol.png")
slug() {
  python3 -I -c 'import sys,unicodedata,re
n=unicodedata.normalize("NFKD",sys.argv[1]).encode("ascii","ignore").decode().lower()
b,_,e=n.rpartition(".")
print(re.sub(r"[^a-z0-9]+","-",b).strip("-")+"."+e)' "$1"
}

# A sessão do Cutefish precisa estar aberta (os serviços aplicam e gravam as configurações)
require_session() {
  if ! command -v busctl > /dev/null; then echo "busctl (systemd) não encontrado."; exit 1; fi
  if ! cf_running; then
    echo "O serviço do Cutefish (org.cutefish.Services) não está rodando."
    echo "Rode este script num terminal DENTRO da sessão do Cutefish (não por TTY/SSH)."
    exit 1
  fi
}
