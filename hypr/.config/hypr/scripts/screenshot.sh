#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Smart Screenshot Helper — grim + slurp + wl-copy + satty
# ==============================================================================

OUT_DIR="$HOME/Pictures/Screenshots"
mkdir -p "$OUT_DIR"
STAMP=$(date +'%Y%m%d_%H%M%S')

case "${1:-area-clip}" in
    area-clip)
        GEOM=$(slurp) || exit 0
        [[ -z "$GEOM" ]] && exit 0
        grim -g "$GEOM" - | wl-copy
        notify-send "📸 Screenshot" "Area disalin ke clipboard."
        ;;
    area-file)
        GEOM=$(slurp) || exit 0
        [[ -z "$GEOM" ]] && exit 0
        FILE="$OUT_DIR/${STAMP}_area.png"
        grim -g "$GEOM" "$FILE"
        notify-send "📸 Screenshot Disimpan" "$FILE" -i "$FILE"
        ;;
    full-file)
        FILE="$OUT_DIR/${STAMP}_full.png"
        grim "$FILE"
        notify-send "📸 Full Screenshot Disimpan" "$FILE" -i "$FILE"
        ;;
    area-satty)
        GEOM=$(slurp) || exit 0
        [[ -z "$GEOM" ]] && exit 0
        FILE="$OUT_DIR/${STAMP}_annotated.png"
        grim -g "$GEOM" - | satty --filename - --output-filename "$FILE" --copy-command wl-copy
        ;;
    *)
        exit 1
        ;;
esac
