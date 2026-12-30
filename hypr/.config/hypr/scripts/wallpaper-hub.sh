#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Toggle Quickshell Wallpaper & Theme Hub (Super+W)
# 0 MB RAM saat ditutup; langsung buka galeri kaca interaktif saat ditekan!
# ==============================================================================

HUB_DIR="$HOME/.config/quickshell/wallpaper-hub"

if pgrep -f "quickshell.*wallpaper-hub" >/dev/null 2>&1; then
    pkill -f "quickshell.*wallpaper-hub" 2>/dev/null || true
    exit 0
fi

if command -v quickshell >/dev/null 2>&1 && [[ -f "$HUB_DIR/shell.qml" ]]; then
    exec quickshell -p "$HUB_DIR"
else
    # Fallback ke Rofi picker jika quickshell belum terpasang
    exec "$HOME/.config/hypr/scripts/wallpaper-picker.sh"
fi
