#!/usr/bin/env python3
"""
convert <url>  —  Baixa áudio do YouTube, Spotify e SoundCloud como MP3 + WAV
"""

import sys
import os
import subprocess
import shutil
import ctypes
from pathlib import Path

# ── Ativar cores ANSI no Windows (necessário no CMD antigo) ───────────────────
def _enable_ansi_windows():
    """Ativa suporte a cores ANSI no terminal do Windows."""
    if os.name == "nt":
        try:
            kernel32 = ctypes.windll.kernel32
            # ENABLE_VIRTUAL_TERMINAL_PROCESSING = 0x0004
            kernel32.SetConsoleMode(kernel32.GetStdHandle(-11), 7)
        except Exception:
            pass

_enable_ansi_windows()

# ── Detecta se o terminal suporta cores ──────────────────────────────────────
def _supports_color():
    if os.environ.get("NO_COLOR"):
        return False
    if os.name == "nt":
        # Windows 10 1511+ suporta ANSI; versões antigas não
        try:
            ver = sys.getwindowsversion()
            return ver.major >= 10
        except Exception:
            return False
    return hasattr(sys.stdout, "isatty") and sys.stdout.isatty()

USE_COLOR = _supports_color()

def _c(code, text):
    return f"\033[{code}m{text}\033[0m" if USE_COLOR else text

def green(t):  return _c("92", t)
def yellow(t): return _c("93", t)
def red(t):    return _c("91", t)
def cyan(t):   return _c("96", t)
def bold(t):   return _c("1",  t)
def dim(t):    return _c("2",  t)

# ── Linha divisória ───────────────────────────────────────────────────────────
W = 52
LINE  = dim("─" * W)
LINE2 = dim("═" * W)

def banner():
    print()
    print(cyan(bold("  AUDIO CONVERTER")))
    print(dim("  YouTube  ·  Spotify  ·  SoundCloud"))
    print(dim("  " + "─" * 34))
    print()

def ok(msg):
    print(green("  [✓] ") + msg)

def info(msg):
    print(cyan("  [>] ") + msg)

def warn(msg):
    print(yellow("  [!] ") + msg)

def err(msg):
    print(red("  [x] ") + msg)

def section(title):
    print()
    print(dim("  ── ") + bold(title) + " " + dim("─" * max(0, W - len(title) - 6)))

# ── Verificar / instalar dependências ─────────────────────────────────────────
def check_dependencies():
    section("Verificando dependências")

    if not shutil.which("yt-dlp"):
        warn("yt-dlp não encontrado — instalando...")
        subprocess.run(
            [sys.executable, "-m", "pip", "install", "yt-dlp", "--quiet"],
            check=True
        )
        ok("yt-dlp instalado.")
    else:
        ok("yt-dlp")

    if not shutil.which("ffmpeg"):
        warn("ffmpeg não encontrado — conversão WAV indisponível.")
        return False
    else:
        ok("ffmpeg")
        return True

# ── Download ──────────────────────────────────────────────────────────────────
def download(url: str, has_ffmpeg: bool):
    out_dir = Path.home() / "Music" / "Converted"
    out_dir.mkdir(parents=True, exist_ok=True)

    url_lower = url.lower()
    if "spotify" in url_lower:
        platform = "Spotify"
    elif "youtu" in url_lower:
        platform = "YouTube"
    elif "soundcloud" in url_lower:
        platform = "SoundCloud"
    else:
        platform = "Desconhecido"

    section("Download")
    info(f"Plataforma : {bold(platform)}")
    info(f"Destino    : {out_dir}")
    print()

    if "spotify" in url_lower:
        _download_spotify(url, out_dir, has_ffmpeg)
    else:
        _download_ytdlp(url, out_dir, has_ffmpeg)

# ── yt-dlp ────────────────────────────────────────────────────────────────────
def _ytdlp_cmd():
    """Retorna o comando correto para chamar o yt-dlp."""
    if shutil.which("yt-dlp"):
        return ["yt-dlp"]
    return [sys.executable, "-m", "yt_dlp"]

def _download_ytdlp(url: str, out_dir: Path, has_ffmpeg: bool):
    template = str(out_dir / "%(title)s.%(ext)s")
    base = _ytdlp_cmd()

    if has_ffmpeg:
        info("Baixando e convertendo para MP3...")
        print()
        result = subprocess.run(base + [
            "--extract-audio",
            "--audio-format", "mp3",
            "--audio-quality", "0",
            "--embed-thumbnail",
            "--add-metadata",
            "--no-playlist",
            "-o", template,
            url,
        ])
        print()
        if result.returncode != 0:
            err("Erro ao baixar. Verifique o link e tente novamente.")
            sys.exit(1)
        ok("MP3 salvo.")
        _mp3_to_wav(out_dir)
    else:
        warn("Sem ffmpeg — baixando no formato original (sem conversão).")
        print()
        subprocess.run(base + [
            "--extract-audio", "--no-playlist",
            "-o", template, url
        ], check=True)
        print()
        ok("Áudio salvo (formato original).")

# ── Spotify ───────────────────────────────────────────────────────────────────
def _download_spotify(url: str, out_dir: Path, has_ffmpeg: bool):
    if not shutil.which("spotdl"):
        warn("spotdl não encontrado — instalando...")
        subprocess.run(
            [sys.executable, "-m", "pip", "install", "spotdl", "--quiet"],
            check=True
        )
        ok("spotdl instalado.")

    if not has_ffmpeg:
        err("Spotify requer ffmpeg. Instale e tente novamente.")
        sys.exit(1)

    info("Baixando do Spotify...")
    print()
    result = subprocess.run([
        "spotdl",
        "--output", str(out_dir / "{title}"),
        "--format", "mp3",
        url,
    ])
    print()
    if result.returncode != 0:
        err("Erro ao baixar do Spotify.")
        sys.exit(1)
    ok("MP3 salvo.")
    _mp3_to_wav(out_dir)

# ── MP3 → WAV ─────────────────────────────────────────────────────────────────
def _mp3_to_wav(out_dir: Path):
    mp3_files = [f for f in out_dir.glob("*.mp3") if not f.with_suffix(".wav").exists()]
    if not mp3_files:
        return

    section("Convertendo para WAV")
    for mp3 in mp3_files:
        wav = mp3.with_suffix(".wav")
        info(f"{mp3.name}")
        result = subprocess.run(
            ["ffmpeg", "-y", "-i", str(mp3), "-ar", "44100", "-ac", "2", str(wav)],
            capture_output=True
        )
        if result.returncode == 0:
            ok(f"{wav.name}")
        else:
            warn(f"Não foi possível converter: {mp3.name}")

# ── Ajuda ─────────────────────────────────────────────────────────────────────
def show_help():
    banner()
    print(bold("  Uso:"))
    print("    convert <url>\n")
    print(bold("  Exemplos:"))
    print(dim("    # YouTube"))
    print("    convert https://youtube.com/watch?v=dQw4w9WgXcQ\n")
    print(dim("    # Spotify"))
    print("    convert https://open.spotify.com/track/4cOdK2wGLETKBW3PvgPWqT\n")
    print(dim("    # SoundCloud"))
    print("    convert https://soundcloud.com/artista/musica\n")
    print(dim("  Os arquivos MP3 e WAV são salvos em:"))
    print(f"    {Path.home() / 'Music' / 'Converted'}\n")

# ── Main ──────────────────────────────────────────────────────────────────────
def main():
    banner()

    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help", "help"):
        show_help()
        sys.exit(0)

    url = sys.argv[1].strip()
    if not url.startswith("http"):
        err(f"URL inválida: {url}")
        print(f"\n  Use: {bold('convert <url>')}\n")
        sys.exit(1)

    has_ffmpeg = check_dependencies()
    download(url, has_ffmpeg)

    section("Concluído")
    ok(bold("Tudo pronto!"))
    print(dim(f"\n  Pasta: {Path.home() / 'Music' / 'Converted'}"))
    print()

if __name__ == "__main__":
    main()
