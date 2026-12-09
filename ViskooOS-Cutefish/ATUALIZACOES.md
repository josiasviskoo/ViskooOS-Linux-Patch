# ViskooOS para Cutefish — Atualizações

## 2026-12-09

- **OpenScreen no ViskooOS Apps** (Multimídia): gravador de tela de código aberto (MIT) para demos, com zoom
  automático, fundos e anotações. Não está no Flathub: `fn:openscreen` consulta a última versão em
  github.com/siddharthvaddem/openscreen e instala o `.deb` oficial (só amd64; em outra arquitetura avisa e falha).
- **Apps de IA no ViskooOS Apps** (categoria IA): Claude Desktop (`fn:claude-desktop`, repositório APT oficial),
  ChatGPT (`.deb` oficial amd64/arm64), Claude Code e Codex CLI. Novo tipo de fonte `user:<comando>`: roda como o
  usuário (`--worker-user`), baixa o instalador oficial para um arquivo antes de executar e confere o comando no PATH,
  em `~/.local/bin` e no Node do nvm.
- Itens `fn` fora da categoria Sistema (AnyDesk, Claude) agora mostram "Instalado" e não são reinstalados à toa.
- **Instalação mais robusta:** o `install.sh` conserta pacotes pela metade (`dpkg --configure -a` + `apt-get -f install`)
  antes de instalar; se o APT ainda falhar, avisa e aplica o visual mesmo assim. O `install-apps.sh` oferece instalar o
  GTK4/libadwaita quando falta (antes caía calado no menu do terminal) e a preparação também detecta dependências
  faltando (`apt-get check`).
- **Catálogo revisado para o Debian 13:** tiradas as fontes APT que não existem (`pinta`, `telegram-desktop`);
  VS Code e TeamViewer ganharam o `.deb` oficial arm64; no arm64, Flatpaks que o Flathub não tem para a arquitetura
  são pulados com aviso.
- **Primeira versão para o Cutefish** (Debian 13, desktop Cutefish sobre Wayland), adaptada da pasta `ViskooOS-Ubuntu`.
  - As configurações vão pelos serviços da sessão (`org.cutefish.Services` e `org.cutefish.Dock`, via `busctl`)
    e aplicam na hora. Funções comuns em `ViskooOS/cutefish.sh`.
  - **Visual:** modo escuro fixo, destaque laranja (índice 5), botões coloridos das janelas, ícones `ViskooOS`
    (pastas laranja, herdando os ícones do Cutefish), cursor `ViskooOS`, fontes DM Sans/DM Mono.
  - **Apps GTK:** o Cutefish força `Adwaita-dark`; as cores ViskooOS entram por `@import … /* ViskooOS */` no
    `gtk.css` do usuário (GTK3: `gtk-3.0/gtk-dark.css`; GTK4/libadwaita: `gtk-4.0/libadwaita.css`).
  - **Papéis de parede:** pasta adicionada em Configurações e padrão aplicado; a tela de login segue sozinha.
  - **Dock:** embaixo, flutuante, 56 px, ocultar inteligente.
  - **Boot:** tema Plymouth ViskooOS via `plymouth-set-default-theme`; initramfs de todos os kernels.
  - **Sobre:** `/usr/share/cutefish-settings/images/logo.svg` trocado por `ViskooOS/branding/about-logo.svg` (`dpkg-divert`).
  - **Fora (não existem no Cutefish):** tema do GNOME Shell, extensões/Compiz, Kvantum, Plank, `monitors.xml` do GDM.
  - `uninstall.sh` e `DesViskar-OS.sh` adaptados; `install-apps.sh`/`viskooos-apps.py` sem itens do GNOME,
    sem Snap obrigatório, com suporte a arm64 e ArtCraft via Flatpak primeiro.
