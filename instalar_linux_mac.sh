#!/usr/bin/env bash
# Instalador do convert - Linux / macOS (instala ffmpeg automaticamente)

set -e

CYAN='\033[96m'; GREEN='\033[92m'; YELLOW='\033[93m'; RED='\033[91m'; BOLD='\033[1m'; R='\033[0m'

ok()   { echo -e "${GREEN}  [OK] $*${R}"; }
info() { echo -e "${CYAN}  [>>] $*${R}"; }
warn() { echo -e "${YELLOW}  [!!] $*${R}"; }
err()  { echo -e "${RED}  [ERRO] $*${R}"; }

echo -e "\n${CYAN}${BOLD}╔══════════════════════════════════════╗
║   🎵  AUDIO CONVERTER - INSTALADOR   ║
╚══════════════════════════════════════╝${R}\n"

# ── Python ────────────────────────────────────────────────────────────────────
if ! command -v python3 &>/dev/null; then
    err "python3 não encontrado."
    echo "  • macOS : brew install python"
    echo "  • Ubuntu: sudo apt install python3 python3-pip"
    exit 1
fi
ok "$(python3 --version)"

# ── Pasta de instalação ───────────────────────────────────────────────────────
INSTALL_DIR="$HOME/.local/bin"
SCRIPT_SRC="$(cd "$(dirname "$0")" && pwd)/conv.py"
mkdir -p "$INSTALL_DIR"

info "Copiando conv.py..."
cp "$SCRIPT_SRC" "$INSTALL_DIR/conv.py"
chmod +x "$INSTALL_DIR/conv.py"

info "Criando comando 'conv'..."
cat > "$INSTALL_DIR/conv" << 'WRAPPER'
#!/usr/bin/env bash
python3 "$HOME/.local/bin/conv.py" "$@"
WRAPPER
chmod +x "$INSTALL_DIR/conv"
ok "Comando 'conv' criado."

# ── PATH no shell rc ──────────────────────────────────────────────────────────
SHELL_RC=""
if [[ "$SHELL" == *"zsh"* ]];  then SHELL_RC="$HOME/.zshrc"
elif [[ "$SHELL" == *"bash"* ]]; then SHELL_RC="$HOME/.bashrc"; fi

if [[ -n "$SHELL_RC" ]]; then
    if ! grep -q 'HOME/.local/bin' "$SHELL_RC" 2>/dev/null; then
        echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$SHELL_RC"
        ok "PATH atualizado em $SHELL_RC"
    else
        ok "PATH já configurado."
    fi
fi

# ── yt-dlp ────────────────────────────────────────────────────────────────────
info "Instalando yt-dlp..."
pip3 install yt-dlp --quiet --upgrade --break-system-packages 2>/dev/null \
    || pip3 install yt-dlp --quiet --upgrade
ok "yt-dlp instalado."

# ── ffmpeg automático ─────────────────────────────────────────────────────────
if command -v ffmpeg &>/dev/null; then
    ok "ffmpeg já instalado: $(ffmpeg -version 2>&1 | head -1 | awk '{print $3}')"
else
    info "Instalando ffmpeg automaticamente..."

    # macOS
    if [[ "$(uname)" == "Darwin" ]]; then
        if command -v brew &>/dev/null; then
            brew install ffmpeg
            ok "ffmpeg instalado via Homebrew."
        else
            warn "Homebrew não encontrado. Instalando Homebrew primeiro..."
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
            brew install ffmpeg
            ok "ffmpeg instalado."
        fi

    # Linux - detecta gerenciador de pacotes
    elif command -v apt-get &>/dev/null; then
        sudo apt-get update -qq && sudo apt-get install -y ffmpeg
        ok "ffmpeg instalado via apt."
    elif command -v dnf &>/dev/null; then
        sudo dnf install -y ffmpeg
        ok "ffmpeg instalado via dnf."
    elif command -v pacman &>/dev/null; then
        sudo pacman -S --noconfirm ffmpeg
        ok "ffmpeg instalado via pacman."
    elif command -v zypper &>/dev/null; then
        sudo zypper install -y ffmpeg
        ok "ffmpeg instalado via zypper."
    else
        warn "Gerenciador de pacotes não reconhecido."
        warn "Instale manualmente: sudo apt install ffmpeg  (ou equivalente)"
    fi
fi

# ── Resultado ─────────────────────────────────────────────────────────────────
echo -e "\n${GREEN}${BOLD}  ✅  Instalação concluída!${R}"
echo -e "  Recarregue o terminal: ${BOLD}source $SHELL_RC${R}"
echo -e "\n  Uso:"
echo "    conv https://youtube.com/watch?v=..."
echo "    conv https://open.spotify.com/track/..."
echo "    conv https://soundcloud.com/artista/musica"
echo -e "\n  Arquivos salvos em: ~/Música/Converted\n"
