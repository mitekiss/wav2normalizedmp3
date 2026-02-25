#!/bin/bash
# wav2mp3.sh — Normalize WAV peak to -0.02 dB and encode to 320kbps MP3
#
# USAGE:
#   ./wav2mp3.sh file.wav [file2.wav ...]
#
# FINDER DROPLET SETUP (drag-and-drop in Finder):
#   1. Open Automator → New Document → Application
#   2. Search for "Run Shell Script" and drag it into the workflow
#   3. Set "Pass input:" to "as arguments"
#   4. In the script box enter exactly:
#        /path/to/wav2mp3.sh "$@"
#      (replace /path/to/ with the actual path to this script)
#   5. Save as wav2mp3.app — drag WAV files onto it in Finder

# Automator runs with a stripped PATH — add Homebrew locations explicitly
export PATH="/opt/homebrew/bin:/usr/local/bin:$PATH"

if ! command -v ffmpeg &>/dev/null; then
    osascript -e 'display alert "ffmpeg not found" message "Install it with: brew install ffmpeg"' 2>/dev/null
    echo "Error: ffmpeg not found. Install with: brew install ffmpeg" >&2
    exit 1
fi

if [[ $# -eq 0 ]]; then
    osascript -e 'display alert "wav2mp3" message "Drag one or more WAV files onto this script (or the Automator app)."' 2>/dev/null
    echo "Usage: wav2mp3.sh <file.wav> [file2.wav ...]" >&2
    exit 1
fi

TARGET_DB=-0.02
SUCCESS=0
FAIL=0

for INPUT in "$@"; do
    # ── validate input ──────────────────────────────────────────────────────
    if [[ ! -f "$INPUT" ]]; then
        echo "Skipping (not a file): $INPUT" >&2
        (( FAIL++ ))
        continue
    fi

    EXT="${INPUT##*.}"
    if [[ "$(echo "$EXT" | tr '[:upper:]' '[:lower:]')" != "wav" ]]; then
        echo "Skipping (not a WAV): $INPUT" >&2
        (( FAIL++ ))
        continue
    fi

    OUTPUT="${INPUT%.*}.mp3"
    BASENAME=$(basename "$INPUT")
    echo "▶  $BASENAME"

    # ── detect peak ─────────────────────────────────────────────────────────
    DETECT=$(ffmpeg -i "$INPUT" -af "volumedetect" -vn -sn -dn -f null /dev/null 2>&1)
    PEAK=$(echo "$DETECT" | grep "max_volume" | awk '{print $5}')

    if [[ -z "$PEAK" ]]; then
        echo "   Error: could not detect peak level" >&2
        (( FAIL++ ))
        continue
    fi

    echo "   Peak:  ${PEAK} dB"

    # ── calculate gain (target − peak) ──────────────────────────────────────
    GAIN=$(echo "scale=4; $TARGET_DB - ($PEAK)" | bc)
    echo "   Gain:  ${GAIN} dB  →  target ${TARGET_DB} dB"

    # ── encode ──────────────────────────────────────────────────────────────
    ffmpeg -hide_banner -loglevel error \
        -i "$INPUT" \
        -af "volume=${GAIN}dB" \
        -c:a libmp3lame -b:a 320k \
        -y "$OUTPUT"

    if [[ $? -eq 0 ]]; then
        echo "   Saved: $(basename "$OUTPUT")"
        (( SUCCESS++ ))
    else
        echo "   Error encoding $BASENAME" >&2
        (( FAIL++ ))
    fi
done

# ── summary notification (visible when run from Finder droplet) ─────────────
TOTAL=$(( SUCCESS + FAIL ))
if [[ $TOTAL -gt 0 ]]; then
    if [[ $FAIL -eq 0 ]]; then
        MSG="Converted $SUCCESS file(s) to 320kbps MP3."
    else
        MSG="Done: $SUCCESS converted, $FAIL failed."
    fi
    echo ""
    echo "$MSG"
    osascript -e "display notification \"$MSG\" with title \"wav2mp3\"" 2>/dev/null
fi
