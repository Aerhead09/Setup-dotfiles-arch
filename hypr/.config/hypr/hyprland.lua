-- =============================================================================
-- Hyprland 0.57+ Modular Lua Config — ASUS TUF Gaming F15 (FX506HEB)
-- Dikelola via GNU Stow dari ~/dotfiles
-- =============================================================================

local conf_dir = os.getenv("HOME") .. "/.config/hypr/conf/"

dofile(conf_dir .. "monitors.lua")
dofile(conf_dir .. "env.lua")
dofile(conf_dir .. "autostart.lua")
dofile(conf_dir .. "look.lua")
dofile(conf_dir .. "keybinds.lua")
dofile(conf_dir .. "windowrules.lua")
