#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Mode Artist / Netral (Super+Shift+N) — Sinkron dengan Quickshell Hub
# ==============================================================================

APPLY_SCRIPT="$HOME/.config/quickshell/wallpaper-hub/scripts/apply_wallpaper.sh"
if [[ -x "$APPLY_SCRIPT" ]]; then
    exec "$APPLY_SCRIPT" NEUTRAL scheme-neutral dark wipe
fi

mkdir -p "$HOME/.cache/matugen"
matugen color hex "#7f848e" -t scheme-neutral >/dev/null 2>&1
notify-send "Mode Artist (Netral)" "Palet UI dinetralkan (#7f848e) untuk akurasi warna."
