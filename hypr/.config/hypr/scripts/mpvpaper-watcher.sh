#!/usr/bin/env bash
set -u

# ==============================================================================
# mpvpaper Watcher — Auto-Pause saat Fullscreen & Fallback Statis saat Baterai
# Ringan: hanya bekerja aktif jika mpvpaper sedang berjalan.
# ==============================================================================

SOCKET="/tmp/mpvpaper-socket"
CACHE_WALL="$HOME/.cache/current_wallpaper.png"
LAST_PAUSED=""

mpv_set_pause() {
    local state="$1"
    [[ ! -S "$SOCKET" ]] && return 0
    python3 - "$SOCKET" "$state" <<'PY' 2>/dev/null || true
import json, socket, sys
sock_path, state = sys.argv[1], sys.argv[2] == "true"
with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
    s.settimeout(0.5)
    s.connect(sock_path)
    s.sendall((json.dumps({"command": ["set_property", "pause", state]}) + "\n").encode())
PY
}

while true; do
    if pgrep -x mpvpaper >/dev/null 2>&1; then
        # 1. Jika baterai dicabut dari charger -> matikan mpvpaper & pindah ke statis awww
        AC_ONLINE=$(cat /sys/class/power_supply/ACAD/online 2>/dev/null || echo 1)
        if [[ "$AC_ONLINE" == "0" ]]; then
            pkill -x mpvpaper 2>/dev/null || true
            rm -f "$SOCKET"
            if [[ -f "$CACHE_WALL" ]]; then
                awww img "$CACHE_WALL" --transition-type fade --transition-fps 144 >/dev/null 2>&1 || true
            fi
            notify-send "🔋 Mode Baterai" "Video wallpaper dimatikan otomatis untuk hemat daya." 2>/dev/null || true
            LAST_PAUSED=""
            sleep 3
            continue
        fi

        # 2. Auto-pause saat jendela aktif sedang fullscreen
        IS_FS=$(hyprctl activewindow -j 2>/dev/null | jq -r '.fullscreen // 0' 2>/dev/null || echo 0)
        if [[ "$IS_FS" != "0" && "$IS_FS" != "false" && "$IS_FS" != "null" ]]; then
            if [[ "$LAST_PAUSED" != "true" ]]; then
                mpv_set_pause "true"
                LAST_PAUSED="true"
            fi
        else
            if [[ "$LAST_PAUSED" != "false" ]]; then
                mpv_set_pause "false"
                LAST_PAUSED="false"
            fi
        fi
    else
        LAST_PAUSED=""
    fi

    sleep 2
done
