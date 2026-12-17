# ViskooOS — Atualizações

## 2026-12-15

- **Só Ubuntu:** a versão Cutefish foi removida do projeto, do README e do site. Os apps que existiam só
  nela agora estão no ViskooOS Apps do Ubuntu:
  - **Categoria IA:** Claude (repositório APT oficial da Anthropic), ChatGPT (`.deb` oficial da OpenAI),
    Claude Code e Codex CLI (instaladores oficiais, rodam como o usuário e instalam em `~/.local/bin`, sem `sudo`).
  - **GNOME Boxes** (Utilitários), ao lado do VirtualBox.
- **ViskooOS Apps em arm64:** cada `.deb` oficial só é tentado na arquitetura certa (VS Code, TeamViewer e
  ChatGPT ganharam o link arm64) e os apps sem versão para arm64 no Flathub são pulados com aviso.
- **Mais robusto:** o conserto do APT também detecta dependências faltando (`apt-get check`), e, se faltar
  GTK4/libadwaita para a interface gráfica, o instalador explica e oferece instalar em vez de cair no terminal.
  O status "instalado" agora aparece certo também para AnyDesk, OpenScreen e Claude.
## 2026-12-11 (2)

- **Cutefish descontinuado:** a pasta `ViskooOS-Cutefish` foi removida. O ViskooOS agora é só Ubuntu/GNOME, com o
  **Ubuntu LTS como padrão** (referência 26.04 LTS, GNOME 50); as versões intermediárias continuam funcionando.
- **ViskooOS Apps: sempre a versão mais nova, da fonte oficial.** A ordem das fontes de cada app agora começa pelo
  pacote oficial do fabricante; o APT do Ubuntu (versões antigas) ficou por último.
  - `.deb` do site oficial: Discord, Mailspring, DBeaver (novos), além de Chrome, VS Code, TeamViewer e ChatGPT.
  - Slack (`fn:slack`): pega o link do `.deb` mais recente na página de download do slack.com.
  - Repositório APT oficial: Spotify (`fn:spotify`, chave `5384CE82BA52C83A`) e VirtualBox (`fn:virtualbox`, Oracle,
    pacote `virtualbox-7.x` mais novo), além de AnyDesk e Claude.
  - Nova fonte `ppa:<dono/ppa>=<pacotes>`: OBS (`obsproject/obs-studio`), Inkscape (`inkscape.dev/stable`) e
    LibreOffice Fresh (`libreoffice/ppa`). Só usa o PPA se ele já tiver a versão do Ubuntu instalado.
  - Snap oficial na frente para Blender (Blender Foundation) e Postman.
- **OpenScreen:** o projeto mudou para `github.com/getopenscreen/openscreen` (site getopenscreen.com); o repositório
  antigo (`siddharthvaddem/openscreen`) parou na 1.5.0 e era de lá que o instalador baixava. Nova fonte
  `gh:<pacote>=<dono/repo>`: pega o `.deb` da última versão estável para a arquitetura da máquina e só baixa se for
  mais nova que a instalada.
- **Apps já instalados são atualizados, não pulados:** se o app veio de `.deb`, APT, PPA ou repositório oficial,
  marcá-lo de novo instala a última versão da fonte oficial (era por isso que o OpenScreen ficava na 1.5.0).
  Flatpak e Snap continuam sendo pulados, porque se atualizam sozinhos. *Atualizar o sistema* também confere os
  `.deb` das GitHub Releases.
- Landing page e página do pendrive: só Ubuntu (LTS como padrão), sem as abas do Cutefish; o catálogo mostra a
  fonte de cada app.

## 2026-12-11

- **Apps de IA no ViskooOS Apps** (categoria IA): Claude Desktop (`fn:claude-desktop`,
  repositório APT oficial), ChatGPT (`.deb` oficial amd64/arm64), Claude Code e Codex CLI. Novo tipo de fonte
  `user:<comando>`: roda como o usuário (`--worker-user`, junto com as extensões GNOME), baixa o instalador oficial
  para um arquivo antes de executar e confere o comando no PATH, em `~/.local/bin` e no Node do nvm.
- `.deb` de outra arquitetura não é mais baixado (o ChatGPT tem um link amd64 e outro arm64).
- Itens `fn` fora da categoria Sistema (AnyDesk, OpenScreen, Claude) agora mostram "Instalado" e não são
  reinstalados à toa.

## 2026-12-09

- **OpenScreen no ViskooOS Apps** (Multimídia): gravador de tela de código aberto (MIT) para demos, com zoom
  automático, fundos e anotações. Não está no Flathub: `fn:openscreen` consulta a última versão em
  github.com/siddharthvaddem/openscreen e instala o `.deb` oficial (só amd64; em outra arquitetura avisa e falha).

## 2026-11-03

- **Boot → login sem "pulo" para a direita (2 monitores).** O GDM não conhecia o arranjo das telas
  (ultrawide à esquerda + notebook à direita) e reorganizava os monitores ao assumir a tela, deslocando o
  último quadro do boot. O `install.sh` (passo 9b) agora copia o `~/.config/monitors.xml` para a tela de login;
  o `uninstall.sh` desfaz.
- **Sombra das janelas estilo macOS:** mais intensa, mais difusa e um pouco mais afastada (deslocada para baixo);
  mais suave nas janelas em segundo plano. Vale para apps GTK3, GTK4 e libadwaita.
- **Fontes do sistema = fontes do site viskoo.com.br:** **DM Sans** (interface, documentos, títulos) e
  **DM Mono** (terminal/código), com todas as variações (Thin a Black, itálicos). Ficam em
  `ViskooOS/fonts/` (licença OFL) e são aplicadas pelo passo 7b2 do `install.sh`; o `uninstall.sh` volta as originais.

- **ViskooOS Apps: instalador reescrito (mais robusto e com progresso real).**
  - **Compiz não instalava:** o download das extensões usava o `curl`, que não estava instalado
    (`curl: comando não encontrado`). Agora o download é feito pelo Python (sem depender do curl) e o
    preparo do sistema instala o curl se faltar. As duas extensões têm versão para o GNOME 51.
    Elas são instaladas pelo próprio GNOME Shell e **ativam na hora**, sem logout (com o .zip como reserva).
  - **Travas do APT:** o PackageKit pegava a trava no meio (`trava /var/lib/apt/lists/lock … packagekitd`).
    Agora ele fica pausado durante a instalação (`systemctl mask --runtime`, desfeito ao terminar), o instalador
    espera outros instaladores liberarem o APT e tenta de novo se a trava for pega no meio.
  - **Instalações interrompidas** (ex.: reiniciar no meio) são consertadas no início (`dpkg --configure -a`).
  - **Cada app isolado:** cada um roda no seu processo, com limite de tempo. Se der erro ou travar, só ele para
    (com recuperação do dpkg) e os próximos continuam. A interface pode **pular** o app atual ou **cancelar** o resto.
  - **Barra de progresso real:** APT (`APT::Status-Fd`), Flatpak, Snap e downloads `.deb` rodam num pseudo-terminal
    e a porcentagem vai para a interface. Antes, o Flatpak não mostrava nada e parecia travado.
  - **Interface nova** (`viskooos-apps.py`): ícones reais dos apps, filtro por categoria, card de progresso com o app atual
    e a barra geral, fila com status por item, "ver o que aconteceu" em cada falha, "tentar de novo as que falharam",
    confirmação ao fechar durante a instalação. Modos zenity/terminal também ganharam a barra.
  - Novos itens em **Efeitos**: *Gerenciador de Extensões* e *Ajustes do GNOME*.
  - Versões anteriores guardadas em `_tmp/install-apps.sh.bak3` e `_tmp/viskooos-apps.py.bak`.

- **Dock:** logo ViskooOS (botão *Mostrar aplicativos*) em **primeiro lugar** no dock
  (`install.sh` → `DOCK[show-apps-at-top]=true`).
- **Botões da janela à esquerda:** fechar, minimizar e maximizar alinhados à esquerda, estilo macOS
  (`install.sh` → `BUTTON_LAYOUT="close,minimize,maximize:"`; guardado no backup e restaurado pelo `uninstall.sh`).
- **Cores do macOS nos botões da janela:** fundos vermelho `#ff5f57` (fechar), amarelo `#febc2e` (minimizar)
  e verde `#28c840` (maximizar), em **bolinhas** com o ícone no centro.
  - `ViskooOS/viskooos-kit/build.py` → `BTN_CLOSE`, `BTN_MIN`, `BTN_MAX` e `titlebutton_css()`.
  - Já aplicado em `ViskooOS/_.themes/ViskooOS/gtk-3.0`, `gtk-4.0` (`gtk.css`, `gtk-dark.css`) e `gtk-4.0/libadwaita.css`.
  - Não afeta apps com barra de título própria (ex.: Chrome) nem janelas decoradas pelo próprio GNOME.
- **Tela de boot (Plymouth):** logo ViskooOS agora **sempre no centro exato** da tela e a barra de loading
  na **parte de baixo** (140 px acima da borda inferior, escalado em telas HiDPI).
  - Causa do logo fora do centro: as posições eram calculadas uma única vez, na resolução do firmware;
    quando o driver de vídeo assume a resolução nativa, o logo ficava nas coordenadas antigas.
    Agora `layout()` recalcula tudo sempre que a resolução muda.
  - `ViskooOS/plymouth/viskooos.script` e `preview.png`. Aplicado pelo passo 9 do `install.sh` (requer `update-initramfs`).
- **Zen Browser no ViskooOS Apps** (aba Apps → Internet), instalado via Flatpak `app.zen_browser.zen`, já com o design ViskooOS:
  - Interface **cinza chumbo** (`#1c1c1e`, tons do modo escuro do macOS), sem gradiente/granulação; as páginas dos sites não são alteradas.
  - **Barra de endereços fixa no topo**; só a barra lateral de abas se esconde (aparece ao encostar o mouse na borda esquerda). Ctrl+Alt+C liga/desliga.
  - Arquivos: `ViskooOS/zen/userChrome.css`, `ViskooOS/zen/user.js` (bloco `// >>> ViskooOS >>>`, preserva o resto do user.js)
    e `ViskooOS/zen/apply-zen-theme.sh` (aplica em todos os perfis; cria o perfil se o Zen nunca foi aberto).
  - Novo mecanismo no `install-apps.sh`: funções `user_post_<id>` rodam **como o usuário** depois da parte root
    (modo `--post-user`, chamado pela interface `viskooos-apps.py` e pelo fluxo zenity/terminal).
  - Favoritos **não** fazem parte do ViskooOS: ficam na conta Mozilla do usuário (Sincronização do Zen), quando ele quiser.
- **Zen:** campo de endereço com cantos **100% arredondados** (pílula); com as sugestões abertas vira painel com cantos de 20px.
  (`ViskooOS/zen/userChrome.css`)
