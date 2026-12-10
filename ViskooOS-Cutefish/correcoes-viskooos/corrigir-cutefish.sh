#!/bin/bash
# =============================================================================
#  corrigir-cutefish.sh — correções pós-instalação do ViskooOS / Cutefish
#  (Debian 13 "trixie" + Cutefish nightly, Wayland, NVIDIA com nouveau)
#
#  Uso:   sudo bash corrigir-cutefish.sh            (aplica tudo)
#         sudo bash corrigir-cutefish.sh --sem-teclado --sem-chrome ...
#         sudo bash corrigir-cutefish.sh --com-eog   (instala também o Olho do GNOME)
#         bash corrigir-cutefish.sh --verificar      (só mostra o estado, sem mudar nada)
#
#  Pode ser rodado quantas vezes quiser: cada etapa verifica antes de mudar.
#  Explicação completa: LEIAME.md (na mesma pasta).
# =============================================================================
set -u

FAZER_CHROME=1; FAZER_TECLADO=1; FAZER_PNG=1; FAZER_MINIATURAS=1; FAZER_EOG=0; SO_VERIFICAR=0
for a in "$@"; do
    case "$a" in
        --sem-chrome) FAZER_CHROME=0 ;;
        --sem-teclado) FAZER_TECLADO=0 ;;
        --sem-png) FAZER_PNG=0 ;;
        --sem-miniaturas) FAZER_MINIATURAS=0 ;;
        --com-eog) FAZER_EOG=1 ;;
        --verificar) SO_VERIFICAR=1 ;;
        -h|--help) sed -n 2,14p "$0"; exit 0 ;;
        *) echo "Opção desconhecida: $a"; exit 1 ;;
    esac
done

verde() { printf '\033[1;32m%s\033[0m\n' "$*"; }
amarelo() { printf '\033[1;33m%s\033[0m\n' "$*"; }
vermelho() { printf '\033[1;31m%s\033[0m\n' "$*"; }
titulo() { printf '\n\033[1;36m== %s ==\033[0m\n' "$*"; }

PATCHER=/usr/local/sbin/cutefish-corrigir-png-c2pa
APT_HOOK=/etc/apt/apt.conf.d/99cutefish-png-c2pa

# ---------------------------------------------------------------- verificar --
if [ "$SO_VERIFICAR" = 1 ]; then
    titulo "Estado atual"
    H="$HOME"
    grep -q -- '--ozone-platform=x11' "$H/.local/share/applications/google-chrome.desktop" 2>/dev/null \
        && verde "Chrome: abre pelo X11" || amarelo "Chrome: atalho X11 não instalado"
    localectl status | grep -E 'X11 (Layout|Model)'
    [ -x "$PATCHER" ] && "$PATCHER" --verificar || amarelo "Correção PNG/C2PA: não instalada"
    [ -f "$APT_HOOK" ] && verde "Gancho do apt: presente" || amarelo "Gancho do apt: ausente"
    exit 0
fi

# ------------------------------------------------------------- pré-requisitos --
if [ "$(id -u)" != 0 ]; then
    vermelho "Rode com sudo:  sudo bash $0"
    exit 1
fi
USUARIO="${SUDO_USER:-}"
if [ -z "$USUARIO" ] || [ "$USUARIO" = root ]; then
    vermelho "Rode com sudo a partir do seu usuário normal (não como root direto)."
    exit 1
fi
UHOME="$(getent passwd "$USUARIO" | cut -d: -f6)"
como_usuario() { sudo -u "$USUARIO" -H env HOME="$UHOME" XDG_DATA_HOME="$UHOME/.local/share" XDG_CONFIG_HOME="$UHOME/.config" "$@"; }
ERROS=0

# ======================================================= 1. Chrome travando ==
# O Chrome em Wayland nativo congela no compositor do Cutefish
# ("CompositorAnimationObserver is active for too long"). Solução: rodar via X11.
if [ "$FAZER_CHROME" = 1 ]; then
    titulo "1. Google Chrome pelo X11"
    ORIG=/usr/share/applications/google-chrome.desktop
    DEST="$UHOME/.local/share/applications/google-chrome.desktop"
    if [ -f "$ORIG" ]; then
        como_usuario mkdir -p "$UHOME/.local/share/applications"
        sed -E 's#^(Exec=/usr/bin/google-chrome-stable)( --ozone-platform=x11)?#\1 --ozone-platform=x11#' "$ORIG" > "$DEST"
        chown "$USUARIO:" "$DEST"
        como_usuario update-desktop-database "$UHOME/.local/share/applications" 2>/dev/null || true
        verde "Atalho do Chrome (deb) agora usa --ozone-platform=x11"
    else
        amarelo "Chrome (deb) não instalado: pulando"
    fi
    # Chrome em Flatpak lê as flags deste arquivo
    if command -v flatpak >/dev/null && flatpak info com.google.Chrome >/dev/null 2>&1; then
        F="$UHOME/.var/app/com.google.Chrome/config/chrome-flags.conf"
        como_usuario mkdir -p "$(dirname "$F")"
        grep -qx -- '--ozone-platform=x11' "$F" 2>/dev/null || echo '--ozone-platform=x11' >> "$F"
        chown "$USUARIO:" "$F"
        verde "Chrome (Flatpak): flag X11 em chrome-flags.conf"
    fi
fi

# ===================================================== 2. Teclado ABNT2 ======
# O compositor do Cutefish lê o layout do sistema/variáveis XKB ao iniciar.
if [ "$FAZER_TECLADO" = 1 ]; then
    titulo "2. Teclado Brasileiro ABNT2"
    localectl set-x11-keymap br abnt2 && verde "localectl: br / abnt2" || { vermelho "localectl falhou"; ERROS=1; }
    if [ -f /etc/default/keyboard ]; then
        sed -i -E 's/^XKBLAYOUT=.*/XKBLAYOUT="br"/; s/^XKBMODEL=.*/XKBMODEL="abnt2"/' /etc/default/keyboard
        verde "/etc/default/keyboard: br / abnt2"
    fi
    como_usuario mkdir -p "$UHOME/.config/environment.d"
    printf 'XKB_DEFAULT_LAYOUT=br\nXKB_DEFAULT_MODEL=abnt2\n' > "$UHOME/.config/environment.d/90-teclado-br.conf"
    chown "$USUARIO:" "$UHOME/.config/environment.d/90-teclado-br.conf"
    verde "Sessão do usuário: XKB_DEFAULT_LAYOUT=br"
fi

# ============================================ 3. PNG com C2PA no Cutefish ====
# Defeito no cutefish-toolkit: PNG cujos primeiros 512 bytes contêm "<svg"
# (credenciais C2PA de imagens de IA) era desenhado como SVG. O corretor
# abaixo anula essa verificação em libcutefish-toolkit (4 bytes), com backup,
# e um gancho do apt o reaplica depois de cada atualização.
if [ "$FAZER_PNG" = 1 ]; then
    titulo "3. Cutefish abrindo PNG com C2PA"
    if ! dpkg -s cutefish-toolkit >/dev/null 2>&1; then
        amarelo "cutefish-toolkit não instalado: pulando"
    else
        cat > "$PATCHER" <<'PYEOF'
#!/usr/bin/python3 -I
"""Corrige o cutefish-toolkit para abrir PNG/JPEG com credenciais C2PA.

Defeito (cutefish-toolkit, src/ui/image_decoder.cpp, looksLikeSvg):
decodeImage() trata como SVG qualquer arquivo cujos primeiros 512 bytes
contenham "<svg". Os metadados C2PA de imagens geradas por IA embutem um
ícone SVG logo no início do PNG, então a imagem é desenhada como SVG (lixo).

Correção: anula o salto "achou <svg" dentro de decodeImage. Arquivos .svg e
.svgz continuam sendo reconhecidos pela extensão, que é testada antes.

Uso:  sudo cutefish-corrigir-png-c2pa            (corrige)
      cutefish-corrigir-png-c2pa --verificar     (só diz o estado)
      sudo cutefish-corrigir-png-c2pa --desfazer (volta ao original)
      cutefish-corrigir-png-c2pa --arquivo X ... (opera em outro arquivo)
"""
import os, shutil, struct, sys

LIB = "/usr/lib/x86_64-linux-gnu/libcutefish-toolkit.so.1.0"
BACKUP_DIR = "/var/backups"
# cmp dword [rax], "<svg" ; je rel32 (o je inteiro, 6 bytes, vira NOP)
ORIGINAL = b"\x81\x38<svg\x0f\x84"
NOP6 = b"\x66\x0f\x1f\x44\x00\x00"
PATCHED_PREFIX = b"\x81\x38<svg" + NOP6
FUNCAO = b"_ZN8cutefish2ui11decodeImageERKNS0_12ImageRequestE"


def funcao_decode_image(d):
    """Faixa de offsets de arquivo de cutefish::ui::decodeImage."""
    shoff, = struct.unpack_from("<Q", d, 0x28)
    shentsize, shnum = struct.unpack_from("<HH", d, 0x3A)
    secs = [struct.unpack_from("<IIQQQQIIQQ", d, shoff + i * shentsize) for i in range(shnum)]
    phoff, = struct.unpack_from("<Q", d, 0x20)
    phnum, = struct.unpack_from("<H", d, 0x38)
    phs = [struct.unpack_from("<IIQQQQQQ", d, phoff + i * 56) for i in range(phnum)]
    for s in secs:
        if s[1] not in (2, 11):
            continue
        strtab = secs[s[6]][4]
        for j in range(s[5] // 24):
            nm, info, _, _, val, size = struct.unpack_from("<IBBHQQ", d, s[4] + j * 24)
            if info & 0xF != 2 or not size:
                continue
            if d[strtab + nm:strtab + nm + len(FUNCAO) + 1] == FUNCAO + b"\0":
                for t, _, off, va, _, fs, _, _ in phs:
                    if t == 1 and va <= val < va + fs:
                        return val - va + off, val - va + off + size
    return None


def localizar(d, padrao):
    faixa = funcao_decode_image(d)
    if not faixa:
        return None, "função decodeImage não encontrada"
    a, b = faixa
    achados = []
    i = d.find(padrao, a, b)
    while i != -1:
        achados.append(i)
        i = d.find(padrao, i + 1, b)
    if len(achados) != 1:
        return None, f"{len(achados)} ocorrências em decodeImage (esperava 1)"
    return achados[0], None


def estado(d):
    if localizar(d, PATCHED_PREFIX)[0] is not None:
        return "corrigido"
    if localizar(d, ORIGINAL)[0] is not None:
        return "original"
    return "desconhecido"


def backup_de(caminho):
    if caminho == LIB:
        return os.path.join(BACKUP_DIR, os.path.basename(caminho) + ".original")
    return caminho + ".original"


def gravar(caminho, dados):
    st = os.stat(caminho)
    tmp = caminho + ".cutefish-c2pa.tmp"
    with open(tmp, "wb") as f:
        f.write(dados)
    os.chmod(tmp, st.st_mode & 0o7777)
    try:
        os.chown(tmp, st.st_uid, st.st_gid)
    except PermissionError:
        pass
    # Novo inode: programas que já usam a biblioteca continuam com a antiga.
    os.replace(tmp, caminho)


def main():
    args = sys.argv[1:]
    caminho = LIB
    if "--arquivo" in args:
        caminho = args[args.index("--arquivo") + 1]
    d = open(caminho, "rb").read()
    est = estado(d)

    if "--verificar" in args:
        print(f"{caminho}: {est}")
        return 0 if est != "desconhecido" else 2

    if "--desfazer" in args:
        if est != "corrigido":
            print(f"Nada a desfazer ({est}).")
            return 0
        backup = backup_de(caminho)
        if not os.path.exists(backup):
            print(f"Backup não encontrado: {backup}. Reinstale o pacote: sudo apt install --reinstall cutefish-toolkit")
            return 2
        b = open(backup, "rb").read()
        if estado(b) != "original" or len(b) != len(d):
            print("O backup não corresponde a esta versão. Reinstale: sudo apt install --reinstall cutefish-toolkit")
            return 2
        gravar(caminho, b)
        print("Correção desfeita (restaurado do backup).")
        return 0

    if est == "corrigido":
        print("Já está corrigido.")
        return 0
    pos, erro = localizar(d, ORIGINAL)
    if pos is None:
        print(f"Não apliquei: {erro}. A versão do Cutefish mudou; a correção precisa ser revista.")
        return 2
    nd = d[:pos] + PATCHED_PREFIX + d[pos + len(PATCHED_PREFIX):]
    assert len(nd) == len(d) and sum(a != b for a, b in zip(d, nd)) <= len(NOP6)
    os.makedirs(os.path.dirname(backup_de(caminho)), exist_ok=True)
    shutil.copy2(caminho, backup_de(caminho))
    gravar(caminho, nd)
    print(f"Corrigido ({caminho}, offset {pos}). Saia e entre na sessão para valer em tudo.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
PYEOF
        chmod 755 "$PATCHER"
        "$PATCHER"; rc=$?
        if [ $rc = 0 ]; then
            echo 'DPkg::Post-Invoke { "/usr/local/sbin/cutefish-corrigir-png-c2pa >/dev/null 2>&1 || true"; };' > "$APT_HOOK"
            verde "Gancho do apt instalado: $APT_HOOK"
        else
            vermelho "A correção não pôde ser aplicada nesta versão do Cutefish (veja a mensagem acima)."
            vermelho "Talvez o defeito já tenha sido corrigido pelo Cutefish, ou o código mudou. Veja o LEIAME.md."
            ERROS=1
        fi
    fi
fi

# ================================================ 4. Miniaturas (thumbs) =====
# Marcas de falha antigas impedem o Cutefish de tentar gerar a miniatura de novo.
if [ "$FAZER_MINIATURAS" = 1 ]; then
    titulo "4. Cache de miniaturas"
    if [ -d "$UHOME/.cache/thumbnails" ]; then
        rm -rf "$UHOME/.cache/thumbnails/fail" "$UHOME/.cache/thumbnails/normal" "$UHOME/.cache/thumbnails/large" \
               "$UHOME/.cache/thumbnails/x-large" "$UHOME/.cache/thumbnails/xx-large"
        verde "Cache de miniaturas limpo (será refeito sozinho)"
    else
        verde "Nada a limpar"
    fi
fi

# ========================================= 5. (opcional) Olho do GNOME =======
if [ "$FAZER_EOG" = 1 ]; then
    titulo "5. Olho do GNOME (visualizador reserva)"
    como_usuario flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
    if como_usuario flatpak install --user -y --noninteractive flathub org.gnome.eog; then
        verde "Olho do GNOME instalado (o padrão continua sendo o visualizador do Cutefish)"
    else
        vermelho "Falha ao instalar o Olho do GNOME"; ERROS=1
    fi
fi

# ======================================================== conclusão ==========
titulo "Concluído"
[ "$ERROS" = 0 ] && verde "Todas as correções escolhidas foram aplicadas." || amarelo "Terminou com avisos (veja acima)."
echo "Agora saia e entre de novo na sessão (ou reinicie) para tudo valer."
exit "$ERROS"
