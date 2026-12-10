#!/bin/bash
# =============================================================================
#  destravar-janela-arquivo.sh — destrava um app (ex.: Chrome) preso por uma
#  janela de "Abrir arquivo" que sumiu da tela no Cutefish (Wayland).
#
#  Uso:   bash destravar-janela-arquivo.sh      (rode como usuário normal, SEM sudo)
#
#  Fecha os processos do portal que desenham a janela de arquivos. A janela
#  invisível some e o app volta a responder. Os processos se reiniciam sozinhos
#  na próxima vez que algum app pedir para abrir um arquivo.
#  Explicação completa: LEIAME.md, item 5.
# =============================================================================
set -u

if [ "$(id -u)" = 0 ]; then
    echo "Rode sem sudo, como seu usuário normal: bash $0"
    exit 1
fi

achou=0
for p in xdg-desktop-portal-cutefish xdg-desktop-portal-gtk; do
    if pkill -u "$(id -u)" -f "/$p\$" 2>/dev/null; then
        echo "Encerrado: $p"
        achou=1
    fi
done

if [ "$achou" = 1 ]; then
    echo "Pronto. Se o app continuar travado, feche-o e abra de novo (Chrome: pkill -x chrome)."
else
    echo "Nenhum processo do portal estava rodando. Se o app continua travado, feche-o e abra de novo."
fi
