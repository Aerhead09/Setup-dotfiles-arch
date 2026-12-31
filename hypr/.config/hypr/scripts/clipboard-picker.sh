#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Clipboard History Picker (Super+Shift+V) — cliphist + rofi
# ==============================================================================

SELECTED=$(cliphist list | rofi -dmenu -i -p "󰅌 Clipboard" -theme ~/.config/rofi/list.rasi)
[[ -z "${SELECTED:-}" ]] && exit 0

printf '%s' "$SELECTED" | cliphist decode | wl-copy
