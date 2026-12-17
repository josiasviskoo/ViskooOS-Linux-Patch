# ViskooOS Linux Patch

Kit de personalização que transforma uma instalação recém-feita do **Ubuntu GNOME** no visual **ViskooOS**: modo escuro com destaque laranja `#ea7320`, botões das janelas coloridos (estilo macOS), ícones com pastas laranja, cursor preto/laranja, fontes DM Sans/DM Mono, papéis de parede próprios, dock flutuante e logo ViskooOS na tela de boot.

Tudo é instalado por script, com backup das configurações originais, e **pode ser desfeito** com `uninstall.sh`.

<p align="center">
  <img src="ViskooOS-Ubuntu/ViskooOS/plymouth/preview.png" alt="Tela de boot ViskooOS" width="600">
</p>

---

## Requisitos

| Pasta | Sistema | Base |
|---|---|---|
| [`ViskooOS-Ubuntu`](ViskooOS-Ubuntu/INSTALACAO.md) | Ubuntu com GNOME | **Padrão: Ubuntu LTS** (referência: 26.04 LTS, GNOME Shell 50, Wayland). Funciona também nas versões intermediárias (testado no 26.10, GNOME Shell 51). |

> A versão para Cutefish foi descontinuada em 11/12/2026: o projeto agora é só Ubuntu/GNOME.

Instalação limpa do Ubuntu, internet, terminal aberto dentro da sessão gráfica e usuário comum (não root; o script pede `sudo`). O ViskooOS Apps também funciona em `arm64`: os apps que não existem para essa arquitetura são pulados.

---

## Recursos

- **Tema ViskooOS**: GTK 3/4 e libadwaita em modo escuro com laranja fixo, e o tema do GNOME Shell (painel, menus, dock e login).
- **Janelas estilo macOS**: botões fechar/minimizar/maximizar à esquerda, em bolinhas vermelha, amarela e verde, e sombra mais difusa.
- **Ícones e cursor**: pastas laranja, logo ViskooOS no botão de aplicativos do dock e cursor DMZ preto com contorno laranja (alternativa: Bibata Oil).
- **Fontes**: DM Sans (interface) e DM Mono (terminal e código), licença OFL.
- **Papéis de parede**: 12 imagens próprias. O padrão é *Motocicleta Custom em Garagem Industrial*.
- **Dock**: embaixo, flutuante, ícones de 56 px e ocultar inteligente.
- **Tela de boot (Plymouth)**: estilo Apple, com o logo centralizado e uma barra de progresso fina.
- **Marca ViskooOS**: o logo substitui o da distribuição em *Configurações → Sobre*, nos pixmaps e no boot, via `dpkg-divert` (as atualizações do sistema não trazem o logo original de volta).
- **Zen Browser**: tema ViskooOS cinza chumbo, com a barra de endereços fixa no topo.
- **ViskooOS Apps**: instalador gráfico de aplicativos (veja abaixo).

---

## Instalação rápida

Abra o terminal **dentro da sessão gráfica**, como usuário comum (não como root; o script pede `sudo` quando precisa):

```bash
git clone https://github.com/josiasviskoo/ViskooOS-Linux-Patch.git
cd ViskooOS-Linux-Patch/ViskooOS-Ubuntu
bash install.sh
```

Depois, reinicie a sessão (ou o computador, para ver a tela de boot).

### Opções do instalador

As escolhas padrão podem ser trocadas por variáveis de ambiente (`GTK_THEME`, `SHELL_THEME`, `ICON_THEME`, `CURSOR_THEME`, `WALLPAPER`, `SKIP_APT`, `SKIP_BOOT`, `SKIP_BRANDING`):

```bash
WALLPAPER="liberdade-na-estrada-ao-por-do-sol.png" bash install.sh
SKIP_BOOT=1 bash install.sh        # não mexe na tela de boot
SKIP_BRANDING=1 bash install.sh    # não troca os logos do sistema
SKIP_APT=1 bash install.sh         # não instala pacotes
```

Variáveis aceitas: `GTK_THEME`, `SHELL_THEME`, `ICON_THEME`, `CURSOR_THEME`, `WALLPAPER`, `SKIP_APT`, `SKIP_BOOT`, `SKIP_BRANDING`.

O passo a passo completo está em [`ViskooOS-Ubuntu/INSTALACAO.md`](ViskooOS-Ubuntu/INSTALACAO.md).

---

## Scripts

Os scripts ficam em `ViskooOS-Ubuntu/`:

| Script | O que faz |
|---|---|
| `install.sh` | Instala o visual ViskooOS completo. Salva as configurações originais em `~/.local/share/viskooos/` na primeira execução. |
| `uninstall.sh` | Desfaz tudo e volta o sistema como estava, a partir do backup. `REMOVE_APT=1` ou `REMOVE_APT=0` decide se remove os pacotes instalados. |
| `DesViskar-OS.sh` | Tira só a **marca** ViskooOS (logos do boot, login, dock, *Sobre* e os papéis de parede) e mantém o resto do visual. Os temas são renomeados (padrão `Laranja`; escolha outro nome com `NOVO_NOME=MeuTema`). |
| `install-apps.sh` | **ViskooOS Apps**: instalador de aplicativos. |
| `viskooos-apps.py` | Interface gráfica (GTK4 + libadwaita) do ViskooOS Apps. |

---

## ViskooOS Apps

Instalador de aplicativos com interface gráfica, fila com status de cada item e barra de progresso real.

```bash
bash install-apps.sh             # interface gráfica (GTK4/libadwaita)
bash install-apps.sh --zenity    # interface simples (zenity)
bash install-apps.sh --tui       # menu no terminal (whiptail)
bash install-apps.sh --dry-run   # simula tudo, sem instalar nada
bash install-apps.sh --list      # lista o catálogo e o que já está instalado
```

O catálogo:

| Categoria | Aplicativos |
|---|---|
| Sistema | Atualizar o sistema, Flatpak + Flathub, Reparar pacotes, App Center (Snap Store) |
| Efeitos | Compiz Magic Lamp, Compiz Liquid, Gerenciador de Extensões, Ajustes do GNOME |
| Internet | Google Chrome, Zen Browser, FileZilla |
| Comunicação | Discord, Slack, Telegram |
| Multimídia | OBS Studio, OpenScreen, Kdenlive, Pitivi, VLC, Spotify |
| Design | Blender, GIMP, Inkscape, Krita, Pinta, Vectr |
| Desenvolvimento | VS Code, DBeaver, Postman |
| Escritório | LibreOffice, Mailspring |
| Acesso remoto | AnyDesk, TeamViewer |
| Utilitários | Bottles, VirtualBox, GNOME Boxes |
| IA | Claude, Claude Code, ChatGPT, Codex CLI |
| ArtCraft | ArtCraft Launcher e os apps da suíte (PhotoCraft, VectorCraft, FilmCraft, SoundCraft e outros) |

Cada app vem primeiro do **pacote oficial de quem o faz**, na versão mais recente: o `.deb` do site (Chrome, VS Code, Discord, Slack, Mailspring, DBeaver, TeamViewer, ChatGPT), o `.deb` da última versão nas GitHub Releases oficiais (OpenScreen), o repositório APT do fabricante (Spotify, AnyDesk, Claude, VirtualBox) ou o PPA do projeto (OBS, Inkscape, LibreOffice). Quando o próprio projeto publica no Flathub ou na Snap Store (GIMP, Krita, Kdenlive, VLC, Blender…), essa é a fonte. O APT do Ubuntu, que costuma ter versões antigas, fica por último. Se uma fonte falhar, o app tenta a próxima e confere se ficou instalado.

Marcar um app que já está instalado por `.deb`/APT/PPA **atualiza** para a última versão oficial. Cada um roda isolado: se um falhar ou travar, só ele para e a fila continua. Antes de começar, o instalador pausa o PackageKit, espera o APT ficar livre e conserta instalações interrompidas (`dpkg --configure -a`).

Claude Code e Codex CLI usam os instaladores oficiais e ficam na sua pasta pessoal (`~/.local/bin`), sem `sudo`. Em `arm64`, os apps sem versão para essa arquitetura são pulados (OpenScreen, Chrome e alguns do Flathub, como Spotify e Discord). Para adicionar ou remover apps, edite o bloco `CATALOG` no início do `install-apps.sh`.

O log fica em `~/.local/share/viskooos/install-apps.log`.

---

## Estrutura do repositório

```
ViskooOS-Linux-Patch/
├── docs/                    site do projeto (GitHub Pages: os.viskoo.com.br)
└── ViskooOS-Ubuntu/
    ├── INSTALACAO.md        guia completo
    ├── ATUALIZACOES.md      histórico de mudanças
    ├── install.sh · uninstall.sh · DesViskar-OS.sh
    ├── install-apps.sh · viskooos-apps.py
    └── ViskooOS/
        ├── _.themes/          temas GTK, GNOME Shell, Kvantum e Plank  → ~/.themes
        ├── _.icons/           ícones e cursores                        → ~/.icons
        ├── viskooos-kit/      build.py: gera o kit ViskooOS (cor, dock, botões)
        ├── branding/          logos que substituem os da distribuição
        ├── fonts/             DM Sans e DM Mono
        ├── wallpapers/        papéis de parede
        ├── plymouth/          tela de boot
        └── zen/               tema do Zen Browser
```

### Mudar a cor ou refazer o kit

O tema, os ícones e o cursor ViskooOS são gerados por `ViskooOS-Ubuntu/ViskooOS/viskooos-kit/build.py`. Lá dá para trocar o tom de laranja, as cores dos botões das janelas (`BTN_CLOSE`, `BTN_MIN`, `BTN_MAX`) e o tamanho do logo no dock (`DOCK_LOGO_SCALE`).

---

## Histórico de mudanças

- [`ViskooOS-Ubuntu/ATUALIZACOES.md`](ViskooOS-Ubuntu/ATUALIZACOES.md)

---

## Créditos e licenças

Os temas, ícones e cursores de terceiros incluídos em `_.themes/` e `_.icons/` (macOS-Dark, La Capitaine, Bibata, McOS-MJV, Macos-sierra-CT, Gn-OSX-HSierra e outros) pertencem aos seus autores e seguem as licenças que acompanham cada pasta. As fontes DM Sans e DM Mono são distribuídas sob a SIL Open Font License (`fonts/OFL-DMSans-DMMono.txt`).
