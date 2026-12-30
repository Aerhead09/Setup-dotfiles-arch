-- =============================================================================
-- Monitors — ASUS TUF Gaming F15 (FX506HEB)
-- =============================================================================

-- Layar internal 15.6" FHD IPS 144Hz
hl.monitor({
    output   = "eDP-1",
    mode     = "1920x1080@144",
    position = "0x0",
    scale    = 1,
})

-- Monitor eksternal (HDMI 2.0b / USB-C DP Alt Mode / XP-Pen Artist 12)
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})
