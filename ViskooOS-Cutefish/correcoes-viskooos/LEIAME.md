# Correções pós-instalação do ViskooOS / Cutefish

Correções feitas em 10/12/2026 num computador com **Debian 13 (trixie) + Cutefish nightly**, sessão **Wayland**, placa **NVIDIA RTX 3050** com driver livre **nouveau** e teclado **Logitech ABNT2**.

O script `corrigir-cutefish.sh`, nesta mesma pasta, refaz todas elas numa instalação limpa.

O script `destravar-janela-arquivo.sh` destrava na hora um app preso por uma janela de arquivos invisível (item 5). Ele não precisa de sudo.

---

## Como usar

```bash
cd ~/Documents/correcoes-viskooos
sudo bash corrigir-cutefish.sh          # aplica tudo
bash corrigir-cutefish.sh --verificar   # só mostra o estado, não muda nada
```

Depois de rodar, **saia e entre de novo na sessão** (ou reinicie o computador).

| Opção | O que faz |
|---|---|
| `--sem-chrome` | não mexe no Chrome |
| `--sem-teclado` | não muda o teclado |
| `--sem-png` | não aplica a correção de PNG do Cutefish |
| `--sem-miniaturas` | não limpa o cache de miniaturas |
| `--com-eog` | instala também o Olho do GNOME (visualizador reserva, via Flathub) |
| `--verificar` | mostra o estado atual sem alterar nada |

Você pode rodar o script quantas vezes quiser: antes de mudar algo, cada etapa confere o que já está feito.

> **Dica:** digite o comando numa linha só. Se colar um comando longo, o terminal pode quebrar a linha e o `sudo` acaba ficando sozinho, como aconteceu uma vez.

---

## 1. Chrome travando e não abrindo

**Sintoma:** o Chrome não abria, ou abria e congelava.

**Causa:** o Chrome rodava direto no Wayland, e o compositor do Cutefish não devolvia os quadros da janela para ele. O log mostrava:

```
ERROR: CompositorAnimationObserver is active for too long
```

Além disso, um processo travado do Chrome continuava aberto em segundo plano, então clicar no ícone não abria uma janela nova.

**Correção:** fazer o Chrome rodar pelo X11 (XWayland).

- Chrome instalado por `.deb`: o script cria `~/.local/share/applications/google-chrome.desktop`, uma cópia do atalho original com `--ozone-platform=x11`.
- Chrome por Flatpak: o script coloca `--ozone-platform=x11` em `~/.var/app/com.google.Chrome/config/chrome-flags.conf`.

Para abrir pelo terminal, use `google-chrome --ozone-platform=x11`.

**Se ele travar mesmo assim:** feche os processos com `pkill -x chrome` e abra de novo.

> **Não tire o `--ozone-platform=x11`** para tentar resolver outros travamentos (como o do item 5): no Wayland direto, o Chrome volta a congelar.

---

## 2. Teclado brasileiro (ABNT2)

**Sintoma:** o teclado estava como americano (`us`). O `ç` e os acentos saíam errados.

**Correção:**

- `localectl set-x11-keymap br abnt2`, a configuração geral do sistema.
- `/etc/default/keyboard` com `XKBLAYOUT="br"` e `XKBMODEL="abnt2"`, usado no terminal de texto e na inicialização.
- `~/.config/environment.d/90-teclado-br.conf` com `XKB_DEFAULT_LAYOUT=br`. É de onde o compositor do Cutefish lê o layout ao iniciar a sessão.

Só vale depois de sair e entrar na sessão.

**Teclado sem a tecla Ç** (modelo americano): troque `br`/`abnt2` por `us` com a variante `intl` (EUA Internacional com acentos).

---

## 3. Cutefish não abrindo PNG (o problema principal)

**Sintomas:**

- No visualizador do Cutefish, a imagem aparecia preta ou como um desenho estranho (`1001010101010 motocic...`).
- O papel de parede não trocava.
- Os ícones das imagens ficavam sem miniatura.

### Investigação (o que foi descartado)

| Suspeita | Resultado |
|---|---|
| Arquivos corrompidos | Não: os PNG estavam íntegros, com todas as verificações de integridade (CRC e zlib) corretas |
| Driver de vídeo (nouveau) | Não: sem usar a placa (`LIBGL_ALWAYS_SOFTWARE=1`) o erro continuava |
| Falta de biblioteca ou programa | Não: `libpng` instalada e íntegra (`dpkg -V`) |
| Tipo de arquivo detectado errado | Não: o sistema detecta `image/png` corretamente |
| PNG simples gerado do zero | **Abria** |
| O mesmo papel de parede sem o bloco `caBX` | **Abria** |
| O papel de parede original | **Não abria** |

### Causa

As imagens geradas por IA (ChatGPT e outros) trazem as **credenciais de conteúdo C2PA**, um bloco `caBX` com cerca de 23 KB que fica logo no começo do PNG. Dentro desse bloco há um **ícone SVG**, então o texto `<svg` aparece por volta do byte 305 do arquivo.

O código do Cutefish (`cutefish-toolkit`, arquivo `src/ui/image_decoder.cpp`) tem esta verificação:

```cpp
static bool looksLikeSvg(const std::string& data, const std::string& path)
{
    if (path.ends_with(".svg") || path.ends_with(".svgz"))
        return true;
    const std::string head = data.substr(0, 512);
    return head.find("<svg") != std::string::npos;   // <- o defeito
}
```

Em `decodeImage()`, esse teste acontece **antes** de o arquivo ser enviado ao leitor de PNG (Skia). O PNG com C2PA era então desenhado como SVG, e saía lixo na tela. O código mais recente no GitHub (commit `3889473`, 07/12/2026) ainda tem o mesmo defeito.

### Correção

O corretor `/usr/local/sbin/cutefish-corrigir-png-c2pa` (escrito em Python e embutido no `.sh`) altera **4 bytes** em `/usr/lib/x86_64-linux-gnu/libcutefish-toolkit.so.1.0`:

- Ele localiza a função `cutefish::ui::decodeImage` pela tabela de símbolos da biblioteca.
- Dentro dela, procura a instrução `cmp dword [rax], "<svg"` seguida de `je`. Ela precisa aparecer **exatamente uma vez**, senão o corretor não aplica nada.
- Troca o salto `je` (6 bytes) por um NOP, ou seja, a verificação por conteúdo deixa de funcionar.
- Arquivos `.svg` e `.svgz` continuam abrindo, porque são reconhecidos pela extensão antes desse ponto.
- Salva o original em `/var/backups/libcutefish-toolkit.so.1.0.original`.
- Grava a biblioteca nova num arquivo novo e depois o renomeia por cima da antiga. Assim os programas que já estão abertos não travam durante a troca.

Um **gancho do apt** (`/etc/apt/apt.conf.d/99cutefish-png-c2pa`) roda o corretor depois de cada `apt upgrade`. Se uma atualização trouxer de volta a biblioteca original, ela é corrigida de novo sozinha.

Comandos úteis:

```bash
cutefish-corrigir-png-c2pa --verificar       # original | corrigido | desconhecido
sudo cutefish-corrigir-png-c2pa --desfazer   # volta ao original (a partir do backup)
sudo apt install --reinstall cutefish-toolkit   # outra forma de voltar ao original
```

**Se uma versão nova do Cutefish mudar esse trecho**, o corretor mostra "Não apliquei" e não mexe em nada, então não tem risco de estragar uma versão nova. Nesse caso:

1. Teste se o defeito continua: abra um PNG gerado por IA no visualizador do Cutefish.
2. Se abrir normalmente, o Cutefish corrigiu o defeito, e você pode apagar o corretor e o gancho:
   ```bash
   sudo rm /usr/local/sbin/cutefish-corrigir-png-c2pa /etc/apt/apt.conf.d/99cutefish-png-c2pa
   ```
3. Se não abrir, o corretor precisa ser revisto para a versão nova.

**A correção definitiva** é o Cutefish mudar a ordem no `decodeImage()`: testar a assinatura PNG/JPEG antes do `looksLikeSvg()`, ou só procurar `<svg` em arquivos que comecem como texto. Vale abrir um relatório em https://github.com/cutefishos/cutefish-toolkit.

---

## 4. Miniaturas (thumbs) não aparecendo

**Causa:** enquanto o defeito existia, o Cutefish tentava gerar a miniatura de cada imagem com C2PA, falhava e anotava a imagem como falha em `~/.cache/thumbnails/fail/cutefish/`. Depois disso ele não tentava de novo.

**Correção:** limpar o cache de miniaturas (`~/.cache/thumbnails`). Ele serve só para isso e se refaz sozinho. Depois, feche e abra de novo o gerenciador de arquivos.

---

## 5. Janela de escolher arquivo some e o app trava

**Sintoma:** num site, a janela de escolher arquivo abriu. Depois de um clique fora dela, a janela sumiu e o Chrome parou de responder. Ela também não aparecia no Alt+Tab, na visão geral de janelas (Super), nem ao minimizar o Chrome.

**Causa provável:** quem desenha essa janela não é o Chrome, e sim o **portal** do sistema (`xdg-desktop-portal-cutefish` ou `xdg-desktop-portal-gtk`). Enquanto ela estiver aberta, o Chrome bloqueia a janela principal. Como o Chrome roda pelo X11 (item 1), o compositor do Cutefish pode não prender a janela de arquivos à do Chrome. Com um clique fora, ela fica escondida e não volta mais para a tela, mas continua aberta.

**Correção (destravar na hora):** encerrar os processos do portal. A janela invisível fecha, o Chrome volta a responder, e você não perde abas nem dados. Os processos se reiniciam sozinhos na próxima vez que algum app pedir para abrir um arquivo.

```bash
bash destravar-janela-arquivo.sh     # nesta pasta, sem sudo
```

Ou, direto no terminal:

```bash
pkill -f xdg-desktop-portal-cutefish; pkill -f xdg-desktop-portal-gtk
```

Se mesmo assim continuar travado: `pkill -x chrome`, abra o Chrome de novo e use **Ctrl+Shift+T** para recuperar as abas.

**Para evitar:** com a janela de escolher arquivo aberta, não clique fora dela. Escolha o arquivo ou feche com **Esc** / **Cancelar**.

**Não adianta tirar o modo X11 do Chrome:** isso traz de volta o congelamento do item 1.

**Ainda sem correção definitiva:** o certo seria o compositor do Cutefish manter a janela do portal por cima da janela que a abriu. Vale reportar em https://github.com/cutefishos.

---

## Soluções temporárias usadas durante o diagnóstico (não fazem parte do script)

Ficam registradas aqui porque ainda podem ser úteis:

- **Olho do GNOME** (`org.gnome.eog`, Flatpak): um visualizador que não depende do Cutefish. Foi o padrão de imagens por um tempo. O script só o instala com `--com-eog` e **não** muda o visualizador padrão. Para torná-lo padrão:
  ```bash
  xdg-mime default org.gnome.eog.desktop image/png image/jpeg image/webp
  ```
  Para voltar ao do Cutefish:
  ```bash
  xdg-mime default cutefish-preview.desktop image/png image/jpeg image/webp
  ```
- **`~/.local/bin/remover-c2pa-png`**: um script que tira o bloco `caBX` dos PNG. Deixou de ser necessário com a correção do item 3. Os papéis de parede de `~/.local/share/backgrounds` já tinham sido limpos por ele, e isso não tem problema nenhum: a imagem é a mesma, só sem o selo de IA.
- **Conversão para JPG:** foi feita e depois desfeita. Os papéis de parede voltaram a ser PNG.

---

## Outras observações deste computador

- **Placa de vídeo:** a RTX 3050 está com o driver livre **nouveau**, que tem suporte 3D limitado. Instalar o driver oficial da NVIDIA (`nvidia-driver`, do repositório `non-free`) deve deixar o sistema mais rápido, mas exige reiniciar e pode afetar o Wayland do Cutefish. Faça com calma.
- **Repositório do ArtCraft:** o `apt update` mostra um aviso por falta da chave `568DC1F68F8FAECC797F3C7B006DAF6BB0EF334E`. Não tem relação com essas correções.
- **Projeto ViskooOS:** os papéis de parede em `ViskooOS-Linux-Patch/ViskooOS-Cutefish/ViskooOS/wallpapers/` têm o bloco C2PA. Com a correção do item 3 eles abrem normalmente. Ainda assim, se o projeto for distribuído para outras pessoas, vale incluir a correção no `cutefish.sh` do projeto ou tirar o C2PA dos arquivos.
