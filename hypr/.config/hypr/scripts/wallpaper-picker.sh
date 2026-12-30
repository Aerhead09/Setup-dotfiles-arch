#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Wallpaper Picker v2.0 (Super+W) — awww + mpvpaper + Auto-Matugen + Hyprlock
# ==============================================================================

# Cari folder wallpaper secara otomatis (bisa di-override lewat env WALLPAPER_DIR)
if [[ -n "${WALLPAPER_DIR:-}" && -d "$WALLPAPER_DIR" ]]; then
    SEARCH_DIR="$WALLPAPER_DIR"
elif [[ -d "$HOME/Pictures/Wallpapers" ]]; then
    SEARCH_DIR="$HOME/Pictures/Wallpapers"
elif [[ -d "$HOME/Wallpapers" ]]; then
    SEARCH_DIR="$HOME/Wallpapers"
elif [[ -d "$HOME/Pictures" ]]; then
    SEARCH_DIR="$HOME/Pictures"
else
    notify-send -u critical "Wallpaper Picker" "Folder ~/Pictures atau ~/Wallpapers tidak ditemukan."
    exit 1
fi

CACHE_DIR="$HOME/.cache"
CACHE_WALL="$CACHE_DIR/current_wallpaper.png"
VIDEO_STATE="$CACHE_DIR/current_video_wallpaper"
mkdir -p "$CACHE_DIR/matugen"

# Daftar gambar, GIF, dan video (maks. kedalaman 4, path relatif agar tidak bentrok)
SELECTED=$(
    find "$SEARCH_DIR" -maxdepth 4 -type f \( \
        -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o \
        -iname "*.webp" -o -iname "*.gif" -o \
        -iname "*.mp4" -o -iname "*.webm" -o -iname "*.mkv" \
    \) -printf '%P\n' | sort | rofi -dmenu -i -p "🖼️ Wallpaper"
)

[[ -z "${SELECTED:-}" ]] && exit 0

FULL_PATH="$SEARCH_DIR/$SELECTED"
EXT="${SELECTED##*.}"
EXT_LOWER="${EXT,,}"

# Pastikan awww-daemon aktif
if ! pgrep -x awww-daemon >/dev/null 2>&1; then
    awww-daemon >/dev/null 2>&1 &
    sleep 0.4
fi

case "$EXT_LOWER" in
    mp4|webm|mkv)
        # Ekstrak frame pertama untuk hyprlock, Matugen, dan fallback baterai
        ffmpeg -y -loglevel error -i "$FULL_PATH" -frames:v 1 "$CACHE_WALL"
        printf '%s\n' "$FULL_PATH" > "$VIDEO_STATE"

        AC_ONLINE=$(cat /sys/class/power_supply/ACAD/online 2>/dev/null || echo 1)
        pkill -x mpvpaper 2>/dev/null || true

        if [[ "$AC_ONLINE" == "1" ]]; then
            rm -f /tmp/mpvpaper-socket
            mpvpaper -f -o "no-audio --loop-file=inf --hwdec=auto --input-ipc-server=/tmp/mpvpaper-socket" "*" "$FULL_PATH" >/dev/null 2>&1 &
            MODE_MSG="Live Video (mpvpaper)"
        else
            awww img "$CACHE_WALL" --transition-type wipe --transition-step 90 --transition-angle 30 --transition-fps 144
            MODE_MSG="Mode Baterai (frame statis)"
        fi
        ;;
    gif)
        pkill -x mpvpaper 2>/dev/null || true
        rm -f "$VIDEO_STATE" /tmp/mpvpaper-socket
        magick "${FULL_PATH}[0]" "$CACHE_WALL"
        awww img "$FULL_PATH" --transition-type wipe --transition-step 90 --transition-angle 30 --transition-fps 144
        MODE_MSG="Animated GIF (awww)"
        ;;
    *)
        pkill -x mpvpaper 2>/dev/null || true
        rm -f "$VIDEO_STATE" /tmp/mpvpaper-socket
        if [[ "$EXT_LOWER" == "png" ]]; then
            cp -f "$FULL_PATH" "$CACHE_WALL"
        else
            magick "$FULL_PATH" "$CACHE_WALL"
        fi
        awww img "$FULL_PATH" --transition-type wipe --transition-step 90 --transition-angle 30 --transition-fps 144
        MODE_MSG="Static (awww)"
        ;;
esac

# Auto-Matugen: sinkronkan warna Hyprland, Hyprlock, Waybar, SwayNC, Wlogout, Rofi, Kitty
matugen image "$CACHE_WALL" --source-color-index 0 >/dev/null 2>&1 || true

notify-send "Wallpaper & Tema Diperbarui" "$SELECTED ($MODE_MSG)" -i "$CACHE_WALL"
