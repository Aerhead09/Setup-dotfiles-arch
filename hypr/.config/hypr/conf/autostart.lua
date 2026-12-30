-- =============================================================================
-- Autostart (Tanpa SDDM, Tanpa hyprpaper, Tanpa dunst)
-- =============================================================================

hl.on("hyprland.start", function()
    -- Sinkronkan env Wayland ke systemd/D-Bus (wajib untuk swaync, portal, OBS)
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")

    -- Lockscreen tunggal via greetd autologin
    hl.exec_cmd("hyprlock")

    -- Polkit Agent
    hl.exec_cmd("/usr/lib/polkit-kde-authentication-agent-1")

    -- Wallpaper engine (awww) + watcher video mpvpaper (fullscreen/baterai)
    hl.exec_cmd("awww-daemon")
    hl.exec_cmd("~/.config/hypr/scripts/mpvpaper-watcher.sh")

    -- Status bar & Notification Center
    hl.exec_cmd("waybar")
    hl.exec_cmd("swaync")

    -- Idle & Auto-lock daemon
    hl.exec_cmd("hypridle")

    -- Clipboard history (teks + gambar)
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")

    -- IME Jepang (fcitx5 + mozc)
    hl.exec_cmd("fcitx5 -d --replace")

    -- System tray applets
    hl.exec_cmd("nm-applet --indicator")
    hl.exec_cmd("blueman-applet")
end)
