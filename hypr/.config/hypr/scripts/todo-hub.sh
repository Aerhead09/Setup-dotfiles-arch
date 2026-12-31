#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Toggle Quickshell To-Do & Mini Calendar Drawer (Super+T / Klik Jam Waybar)
# 0 MB RAM saat ditutup!
# ==============================================================================

HUB_DIR="$HOME/.config/quickshell/todo-hub"

if pgrep -f "quickshell.*todo-hub" >/dev/null 2>&1; then
    pkill -f "quickshell.*todo-hub" 2>/dev/null || true
    exit 0
fi

exec quickshell -p "$HUB_DIR"
