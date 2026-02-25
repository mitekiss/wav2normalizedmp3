# wav2mp3

A Mac drag-and-drop bash script that converts WAV files to 320kbps MP3, with automatic peak normalization.

## What it does

1. Scans the WAV for its true peak level using `ffmpeg`
2. Calculates the exact gain needed to bring the peak to **-0.02 dB**
3. Applies the gain and encodes to **320kbps MP3**
4. Saves the MP3 next to the original WAV — no folders touched, no originals modified

The normalization step means your MP3s will always be as loud as they can be without clipping, regardless of how hot or quiet the source WAV is.

## Requirements

- macOS
- ffmpeg (`brew install ffmpeg`)

## Usage

### Terminal

```bash
bash wav2mp3.sh track.wav
bash wav2mp3.sh *.wav   # batch
```

### Finder drag-and-drop

1. Open **Automator** → New Document → **Application**
2. Add a **Run Shell Script** action
3. Set **Pass input** to `as arguments`
4. Enter: `bash /path/to/wav2mp3.sh "$@"`
5. Save as `wav2mp3.app` — drag WAVs onto it in Finder

> If your WAVs live in Dropbox or iCloud, grant `wav2mp3.app` **Full Disk Access** in System Settings → Privacy & Security.
