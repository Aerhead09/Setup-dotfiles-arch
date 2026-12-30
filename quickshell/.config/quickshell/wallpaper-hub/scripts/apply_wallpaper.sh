#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Apply Wallpaper & Theme (Static awww / GIF awww / Video mpvpaper + Auto-Matugen)
# Usage: apply_wallpaper.sh <PATH|CURRENT|NEUTRAL> [scheme] [mode] [transition]
# ==============================================================================

TARGET="${1:-CURRENT}"
SCHEME="${2:-scheme-tonal-spot}"
MODE="${3:-dark}"
TRANSITION="${4:-wipe}"

CACHE_DIR="$HOME/.cache"
CACHE_WALL="$CACHE_DIR/current_wallpaper.png"
VIDEO_STATE="$CACHE_DIR/current_video_wallpaper"
STATE_JSON="$CACHE_DIR/matugen/hub-state.json"
mkdir -p "$CACHE_DIR/matugen"

# Baca activePath sebelumnya jika hanya ubah scheme/mode
PREV_PATH=""
if [[ -f "$STATE_JSON" ]]; then
    PREV_PATH=$(jq -r '.activePath // ""' "$STATE_JSON" 2>/dev/null || echo "")
fi

ACTIVE_PATH="$PREV_PATH"
NOTIFY_TITLE="Theme Updated"
NOTIFY_BODY="$SCHEME · $MODE"

apply_awww() {
    local img_path="$1"
    if ! pgrep -x awww-daemon >/dev/null 2>&1; then
        awww-daemon >/dev/null 2>&1 &
        sleep 0.4
    fi
    awww img "$img_path" \
        --transition-type "$TRANSITION" \
        --transition-step 90 \
        --transition-angle 30 \
        --transition-fps 144 \
        --transition-duration 0.9
}

if [[ "$TARGET" != "CURRENT" && "$TARGET" != "NEUTRAL" && -f "$TARGET" ]]; then
    ACTIVE_PATH="$TARGET"
    BASENAME=$(basename "$TARGET")
    EXT="${TARGET##*.}"
    EXT_LOWER="${EXT,,}"

    case "$EXT_LOWER" in
        mp4|webm|mkv|mov)
            ffmpeg -y -loglevel error -ss 00:00:01 -i "$TARGET" -frames:v 1 "$CACHE_WALL" \
                || ffmpeg -y -loglevel error -i "$TARGET" -frames:v 1 "$CACHE_WALL"
            printf '%s\n' "$TARGET" > "$VIDEO_STATE"

            AC_ONLINE=$(cat /sys/class/power_supply/ACAD/online 2>/dev/null || echo 1)
            pkill -x mpvpaper 2>/dev/null || true

            if [[ "$AC_ONLINE" == "1" ]]; then
                rm -f /tmp/mpvpaper-socket
                mpvpaper -f -o "no-audio --loop-file=inf --hwdec=auto --input-ipc-server=/tmp/mpvpaper-socket" "*" "$TARGET" >/dev/null 2>&1 &
                NOTIFY_TITLE="Live Video Wallpaper"
                NOTIFY_BODY="$BASENAME (mpvpaper · $SCHEME)"
            else
                apply_awww "$CACHE_WALL"
                NOTIFY_TITLE="Wallpaper (Battery Mode)"
                NOTIFY_BODY="$BASENAME (frame statis · hemat baterai)"
            fi
            ;;
        gif)
            pkill -x mpvpaper 2>/dev/null || true
            rm -f "$VIDEO_STATE" /tmp/mpvpaper-socket
            magick "${TARGET}[0]" "$CACHE_WALL"
            apply_awww "$TARGET"
            NOTIFY_TITLE="GIF Wallpaper"
            NOTIFY_BODY="$BASENAME ($SCHEME)"
            ;;
        *)
            pkill -x mpvpaper 2>/dev/null || true
            rm -f "$VIDEO_STATE" /tmp/mpvpaper-socket
            if [[ "$EXT_LOWER" == "png" ]]; then
                cp -f "$TARGET" "$CACHE_WALL"
            else
                magick "$TARGET" "$CACHE_WALL"
            fi
            apply_awww "$TARGET"
            NOTIFY_TITLE="Wallpaper Updated"
            NOTIFY_BODY="$BASENAME ($SCHEME)"
            ;;
    esac
fi

# Simpan state terbaru untuk Quickshell Hub
jq -n \
    --arg activePath "$ACTIVE_PATH" \
    --arg scheme "$SCHEME" \
    --arg mode "$MODE" \
    --arg transition "$TRANSITION" \
    '{activePath: $activePath, scheme: $scheme, mode: $mode, transition: $transition}' \
    > "$STATE_JSON"

# Jalankan Matugen v4.2
if [[ "$TARGET" == "NEUTRAL" || "$SCHEME" == "scheme-neutral" ]]; then
    matugen color hex "#7f848e" -t scheme-neutral -m "$MODE" >/dev/null 2>&1 || true
    NOTIFY_TITLE="Mode Artist (Neutral)"
    NOTIFY_BODY="Palet dinetralkan (#7f848e · $MODE)"
elif [[ -f "$CACHE_WALL" ]]; then
    matugen image "$CACHE_WALL" -t "$SCHEME" -m "$MODE" --source-color-index 0 >/dev/null 2>&1 || true
fi

if [[ -f "$CACHE_WALL" ]]; then
    notify-send "$NOTIFY_TITLE" "$NOTIFY_BODY" -i "$CACHE_WALL" 2>/dev/null || true
else
    notify-send "$NOTIFY_TITLE" "$NOTIFY_BODY" 2>/dev/null || true
fi
