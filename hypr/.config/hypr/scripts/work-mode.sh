#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Work Mode Picker (Super+Shift+W) — Preset Workspace On-Demand (0 MB RAM saat boot!)
# ==============================================================================

CHOICE=$(printf '%s\n' \
    "󰨞  Coding Mode        (WS 2: Kitty + Neovim)" \
    "󰈙  Study & Nihongo    (WS 3: Anki + Notes Terminal)" \
    "󰏘  Artist Mode        (WS 4: Neutral #7f848e + Statis)" \
    "󰓓  Gaming / Perf      (WS 5: Stop Video Wall + Perf Fan)" \
    "󰌪  Chill / Quiet      (Stop Video Wall + Quiet Fan)" \
    | rofi -dmenu -i -p "󱓞 Work Mode" -theme ~/.config/rofi/list.rasi)

[[ -z "${CHOICE:-}" ]] && exit 0

stop_video_wall() {
    if pgrep -x mpvpaper >/dev/null 2>&1; then
        pkill -x mpvpaper 2>/dev/null || true
        rm -f /tmp/mpvpaper-socket
        if [[ -f "$HOME/.cache/current_wallpaper.png" ]]; then
            awww img "$HOME/.cache/current_wallpaper.png" --transition-type fade --transition-fps 144 >/dev/null 2>&1 || true
        fi
    fi
}

case "$CHOICE" in
    *"Coding Mode"*)
        hyprctl dispatch 'hl.dsp.focus({ workspace = 2 })'
        hyprctl dispatch 'hl.dsp.exec_cmd("kitty")'
        notify-send "Coding Mode" "Siap ngoding di Workspace 2 (ketik nvim)."
        ;;
    *"Study & Nihongo"*)
        hyprctl dispatch 'hl.dsp.focus({ workspace = 3 })'
        pgrep -x anki >/dev/null 2>&1 || hyprctl dispatch 'hl.dsp.exec_cmd("anki")'
        hyprctl dispatch 'hl.dsp.exec_cmd("kitty --directory ~/DOKUMEN/Note")'
        notify-send "Study & Nihongo Mode" "Anki + folder catatan siap di Workspace 3."
        ;;
    *"Artist Mode"*)
        stop_video_wall
        "$HOME/.config/hypr/scripts/artist-mode.sh" >/dev/null 2>&1 || true
        hyprctl dispatch 'hl.dsp.focus({ workspace = 4 })'
        notify-send "Artist Mode" "Palet dinetralkan (#7f848e) di Workspace 4."
        ;;
    *"Gaming / Perf"*)
        stop_video_wall
        command -v asusctl >/dev/null 2>&1 && asusctl profile set Performance >/dev/null 2>&1 || true
        hyprctl dispatch 'hl.dsp.focus({ workspace = 5 })'
        notify-send "Gaming / Performance Mode" "Video wallpaper dimatikan & profil kipas diset Performance (WS 5)."
        ;;
    *"Chill / Quiet"*)
        stop_video_wall
        command -v asusctl >/dev/null 2>&1 && asusctl profile set Quiet >/dev/null 2>&1 || true
        notify-send "Chill / Quiet Mode" "Video wallpaper dimatikan & profil kipas diset Quiet."
        ;;
esac
