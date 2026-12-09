#!/usr/bin/env bash
# Instala os papéis de parede do Viskoo OS para TODOS os usuários do Cutefish
# (aparecem em Configurações > Papel de parede, junto com os do sistema) e aplica o padrão
# ao usuário atual: motocicleta-custom-em-garagem-industrial.png
# O install.sh já faz isso só para o seu usuário; use este script em máquinas com várias contas.
set -euo pipefail
DIR="$(cd "$(dirname "$0")" && pwd)"
DEST=/usr/share/backgrounds/cutefishos/viskooos     # o Cutefish lista as imagens de .../backgrounds/cutefishos
PADRAO="$DEST/motocicleta-custom-em-garagem-industrial.png"

sudo install -d "$DEST"
# nomes padronizados: minúsculas, sem acento, sem espaço
for f in "$DIR"/*.png; do
  n="$(python3 -I -c 'import sys,unicodedata,re
n=unicodedata.normalize("NFKD",sys.argv[1]).encode("ascii","ignore").decode().lower()
b,_,e=n.rpartition(".")
print(re.sub(r"[^a-z0-9]+","-",b).strip("-")+"."+e)' "$(basename "$f")")"
  sudo install -m 644 "$f" "$DEST/$n"
done

# Aplica também ao usuário atual, se a sessão do Cutefish estiver aberta
if busctl --user status org.cutefish.Services > /dev/null 2>&1; then
  busctl --user call org.cutefish.Services /org/cutefish/Services/Appearance \
    org.cutefish.Services.Appearance setWallpaper s "$PADRAO"
fi
echo "Papéis de parede do Viskoo OS instalados em $DEST."
