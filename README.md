# ViskooOS Linux Patch

Kits de personalização que transformam uma instalação recém-feita do **Ubuntu GNOME** ou do **Cutefish** no visual **ViskooOS**: modo escuro com destaque laranja `#ea7320`, botões das janelas coloridos (estilo macOS), ícones com pastas laranja, cursor preto/laranja, fontes DM Sans/DM Mono, papéis de parede próprios, dock flutuante e logo ViskooOS na tela de boot.

Tudo é instalado por script, com backup das configurações originais, e **pode ser desfeito** com `uninstall.sh`.

<p align="center">
  <img src="ViskooOS-Ubuntu/ViskooOS/plymouth/preview.png" alt="Tela de boot ViskooOS" width="600">
</p>

---

## Versões

| Pasta | Sistema | Base |
|---|---|---|
| [`ViskooOS-Ubuntu`](ViskooOS-Ubuntu/INSTALACAO.md) | Ubuntu GNOME | Testado no Ubuntu 26.10, GNOME Shell 51, Wayland |
| [`ViskooOS-Cutefish`](ViskooOS-Cutefish/INSTALACAO.md) | Cutefish atual (cutefish.org) | Debian 13 "trixie", Wayland, `amd64` e `arm64` |

> A versão Cutefish **não serve** para o CutefishOS antigo (2021–2022, Qt/QML + KWin).

**Requisitos (as duas):** instalação limpa do sistema, internet, terminal aberto dentro da sessão gráfica e usuário comum (não root; o script pede `sudo`). Outras versões do Ubuntu além da 26.10 não foram verificadas.

**Diferenças entre as edições:**

| | Ubuntu | Cutefish |
|---|---|---|
| Tema | GTK 3/4 e GNOME Shell (painel, menus, dock e login) | Modo escuro e destaque laranja do próprio Cutefish; cores nos apps GTK via `gtk.css` |
| Aplicação | `gsettings` + extensão User Themes; precisa sair e entrar na sessão | Serviços D-Bus da sessão; aplica na hora |
| Extras | Kvantum (apps Qt); tema do Plank é copiado, mas o Ubuntu usa o próprio dock | Sem Kvantum, Plank nem tema de painel |
| Apps | App Center (Snap), Compiz, Ajustes do GNOME, Vectr, VirtualBox | Categoria IA; GNOME Boxes no lugar do VirtualBox; sem Snap por padrão |
| arm64 | Sem suporte declarado | Suportado (alguns apps são pulados) |

---

## Recursos

- **Tema ViskooOS**: GTK 3/4 e libadwaita em modo escuro com laranja fixo; no Ubuntu, também o tema do GNOME Shell (painel, menus, dock e login).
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
cd ViskooOS-Linux-Patch/ViskooOS-Ubuntu     # ou: cd ViskooOS-Linux-Patch/ViskooOS-Cutefish
bash install.sh
```

Depois, reinicie a sessão (ou o computador, para ver a tela de boot).

### Opções do instalador

As escolhas padrão podem ser trocadas por variáveis de ambiente:

```bash
WALLPAPER="liberdade-na-estrada-ao-por-do-sol.png" bash install.sh
SKIP_BOOT=1 bash install.sh        # não mexe na tela de boot
SKIP_BRANDING=1 bash install.sh    # não troca os logos do sistema
SKIP_APT=1 bash install.sh         # não instala pacotes
```

| Versão | Variáveis |
|---|---|
| Ubuntu | `GTK_THEME`, `SHELL_THEME`, `ICON_THEME`, `CURSOR_THEME`, `WALLPAPER`, `SKIP_APT`, `SKIP_BOOT`, `SKIP_BRANDING` |
| Cutefish | `ICON_THEME`, `CURSOR_THEME`, `ACCENT`, `WALLPAPER`, `FONT`, `FIXED_FONT`, `DOCK_ICON_SIZE`, `DOCK_VISIBILITY`, `SKIP_APT`, `SKIP_BOOT`, `SKIP_BRANDING` |

O passo a passo completo de cada versão está no `INSTALACAO.md` da pasta correspondente.

---

## Scripts

Cada versão tem os mesmos scripts:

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
| Efeitos (só Ubuntu) | Compiz Magic Lamp, Compiz Liquid, Gerenciador de Extensões, Ajustes do GNOME |
| Internet | Google Chrome, Zen Browser, FileZilla |
| Comunicação | Discord, Slack, Telegram |
| Multimídia | OBS Studio, OpenScreen, Kdenlive, Pitivi, VLC, Spotify |
| Design | Blender, GIMP, Inkscape, Krita, Pinta, Vectr |
| Desenvolvimento | VS Code, DBeaver, Postman |
| Escritório | LibreOffice, Mailspring |
| Acesso remoto | AnyDesk, TeamViewer |
| Utilitários | Bottles, VirtualBox (Ubuntu) ou GNOME Boxes (Cutefish) |
| IA (só Cutefish) | Claude, Claude Code, ChatGPT, Codex CLI |
| ArtCraft | ArtCraft Launcher e os apps da suíte (PhotoCraft, VectorCraft, FilmCraft, SoundCraft e outros) |

Cada app tenta suas fontes em ordem (por exemplo Flatpak → APT → Snap) e confere se ficou instalado. Cada um roda isolado: se um falhar ou travar, só ele para e a fila continua. Antes de começar, o instalador pausa o PackageKit, espera o APT ficar livre e conserta instalações interrompidas (`dpkg --configure -a`).

O OpenScreen só tem `.deb` para amd64. Para adicionar ou remover apps, edite o bloco `CATALOG` no início do `install-apps.sh`.

O log fica em `~/.local/share/viskooos/install-apps.log`.

---

## Estrutura do repositório

```
ViskooOS-Linux-Patch/
├── ViskooOS-Ubuntu/
│   ├── INSTALACAO.md        guia completo
│   ├── ATUALIZACOES.md      histórico de mudanças
│   ├── install.sh · uninstall.sh · DesViskar-OS.sh
│   ├── install-apps.sh · viskooos-apps.py
│   └── ViskooOS/
│       ├── _.themes/          temas GTK, GNOME Shell, Kvantum e Plank  → ~/.themes
│       ├── _.icons/           ícones e cursores                        → ~/.icons
│       ├── viskooos-kit/      build.py: gera o kit ViskooOS (cor, dock, botões)
│       ├── branding/          logos que substituem os da distribuição
│       ├── fonts/             DM Sans e DM Mono
│       ├── wallpapers/        papéis de parede
│       ├── plymouth/          tela de boot
│       └── zen/               tema do Zen Browser
└── ViskooOS-Cutefish/
    ├── (mesmos scripts e documentos)
    └── ViskooOS/
        ├── cutefish.sh        funções comuns (D-Bus do Cutefish, backup, gtk.css)
        └── _.themes · _.icons · fonts · wallpapers · plymouth · branding · zen
```

### Mudar a cor ou refazer o kit (Ubuntu)

O tema, os ícones e o cursor ViskooOS são gerados por `ViskooOS-Ubuntu/ViskooOS/viskooos-kit/build.py`. Lá dá para trocar o tom de laranja, as cores dos botões das janelas (`BTN_CLOSE`, `BTN_MIN`, `BTN_MAX`) e o tamanho do logo no dock (`DOCK_LOGO_SCALE`).

---

## Histórico de mudanças

- [Ubuntu: `ATUALIZACOES.md`](ViskooOS-Ubuntu/ATUALIZACOES.md)
- [Cutefish: `ATUALIZACOES.md`](ViskooOS-Cutefish/ATUALIZACOES.md)

---

## Créditos e licenças

Os temas, ícones e cursores de terceiros incluídos em `_.themes/` e `_.icons/` (macOS-Dark, La Capitaine, Bibata, McOS-MJV, Macos-sierra-CT, Gn-OSX-HSierra e outros) pertencem aos seus autores e seguem as licenças que acompanham cada pasta. As fontes DM Sans e DM Mono são distribuídas sob a SIL Open Font License (`fonts/OFL-DMSans-DMMono.txt`).
