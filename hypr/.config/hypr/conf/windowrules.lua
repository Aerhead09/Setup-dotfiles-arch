-- =============================================================================
-- Window Rules & Layer Rules (Hyprland 0.57 Lua)
-- =============================================================================

hl.window_rule({
    name           = "suppress_maximize_events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "fix_xwayland_drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- Utility dialogs -> floating & centered
hl.window_rule({
    name   = "float_pavucontrol",
    match  = { class = "^(org\\.pulseaudio\\.pavucontrol|pavucontrol)$" },
    float  = true,
    center = true,
    size   = "820 520",
})

hl.window_rule({
    name   = "float_blueman",
    match  = { class = "^(blueman-manager)$" },
    float  = true,
    center = true,
    size   = "700 480",
})

hl.window_rule({
    name   = "float_nm_editor",
    match  = { class = "^(nm-connection-editor)$" },
    float  = true,
    center = true,
    size   = "720 500",
})

hl.window_rule({
    name   = "float_theming_tools",
    match  = { class = "^(nwg-look|qt6ct)$" },
    float  = true,
    center = true,
})

hl.window_rule({
    name   = "float_satty",
    match  = { class = "^(com\\.gabm\\.satty)$" },
    float  = true,
    center = true,
})

-- Zen Browser: paksa compositor Hyprland selalu aktifkan blur di area kaca transparan
-- (0.9999 menjaga halaman web & YouTube tetap 100% tajam tanpa memudar)
hl.window_rule({
    name    = "zen_frosted_blur",
    match   = { class = "^(zen|zen-browser|zen-alpha)$" },
    opacity = "0.9999 0.9999",
})

-- --- Layer Blur ("Tinted Frosted Glass") ---
local blur_layers = {
    { "blur_waybar",       "^(waybar)$" },
    { "blur_rofi",         "^(rofi)$" },
    { "blur_swaync_cc",    "^(swaync-control-center)$" },
    { "blur_swaync_notif", "^(swaync-notification-window)$" },
    { "blur_wlogout",      "^(logout_dialog)$" },
    { "blur_wallhub",      "^(quickshell-wallhub)$" },
    { "blur_todohub",      "^(quickshell-todohub)$" },
}

for _, item in ipairs(blur_layers) do
    hl.layer_rule({
        name         = item[1],
        match        = { namespace = item[2] },
        blur         = true,
        ignore_alpha = 0.2,
    })
end
