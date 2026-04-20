# 🎵 Audio Converter — `convert <url>`

Baixa músicas do **YouTube**, **Spotify** e **SoundCloud** e salva como **MP3 + WAV**.

---

## 📦 Instalação

### Windows
1. Instale o [Python](https://www.python.org/downloads/) (marque **"Add to PATH"**)
2. Clique duas vezes em **`instalar_windows.bat`**
3. Feche e reabra o CMD

### Linux / macOS
```bash
chmod +x instalar_linux_mac.sh
./instalar_linux_mac.sh
source ~/.bashrc   # ou ~/.zshrc
```

---

## 🚀 Uso

```bash
convert https://www.youtube.com/watch?v=dQw4w9WgXcQ
convert https://open.spotify.com/track/4cOdK2wGLETKBW3PvgPWqT
convert https://soundcloud.com/artista/nome-da-musica
```

Os arquivos **.mp3** e **.wav** são salvos em:
- Windows: `C:\Users\<você>\Música\Converted\`
- Linux/macOS: `~/Música/Converted/`

---

## ⚙️ Dependências

| Ferramenta | O que faz | Instalação automática? |
|------------|-----------|------------------------|
| **yt-dlp** | Baixa áudio do YouTube e SoundCloud | ✅ Sim |
| **spotdl** | Baixa músicas do Spotify | ✅ Sim (sob demanda) |
| **ffmpeg** | Converte para MP3/WAV | ❌ Manual |

### Instalar ffmpeg manualmente:
- **Windows**: [ffmpeg.org/download.html](https://ffmpeg.org/download.html) → extraia e adicione `bin/` ao PATH
- **macOS**: `brew install ffmpeg`
- **Linux**: `sudo apt install ffmpeg`

---

## ℹ️ Notas

- **Spotify**: O spotdl busca a versão do YouTube Music da faixa, aplicando os metadados do Spotify.
- Sem ffmpeg, o áudio é baixado no formato original da plataforma (webm/m4a), sem conversão.
- Qualidade MP3: máxima disponível (320 kbps quando possível).
