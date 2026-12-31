# Arch Linux Dotfiles v2.0 — Hyprland 0.57 Lua + Auto-Matugen Frosted Glass

Modular Arch Linux dotfiles for **ASUS TUF Gaming F15 (FX506HEB)** managed with **GNU Stow**, featuring native **Hyprland 0.57+ Lua** configuration, **Auto-Matugen ("Tinted Frosted Glass")** dynamic theming, and custom **Quickshell** on-demand hubs (0 MB RAM when closed).

## Stack Overview

| Component | Tool | Notes |
| :--- | :--- | :--- |
| **OS / Kernel** | Arch Linux (`linux-cachyos` + `nvidia-open`) | Intel i7-11600H + RTX 3050 Ti (RTD3) + 144Hz VRR |
| **Power / GPU** | `asusctl` + `supergfxctl` | 80% battery charge limit, fan profiles |
| **WM** | **Hyprland 0.57.2 (Native Lua)** | Modular `hyprland.lua` + `conf/*.lua` |
| **Login / Lock** | `greetd` autologin → `hyprlock` + `hypridle` | Single-lockscreen synced with wallpaper & Matugen |
| **Status Bar** | **Waybar** (Clean 3-Capsule Bar) | Floating frosted glass pills + live To-Do deadline badge |
| **Wallpaper & Theme Hub** | **Quickshell** (`Super + W`) | Static (`awww` 144fps), GIF, & live video (`mpvpaper` w/ auto-pause & battery fallback) + live Matugen scheme/mode/transition controls |
| **To-Do & Calendar Hub** | **Quickshell** (`Super + T` / Waybar clock click) | Interactive mini calendar with deadline dots + Waybar badge (`~/DOKUMEN/Note/todos.json`) |
| **Launcher** | **Rofi** | 5×3 frosted glass App Grid (`config.rasi`) + clean list theme (`list.rasi`) for `dmenu` scripts |
| **Notifications** | **SwayNC 0.12 (GTK4)** | Tinted frosted glass Control Center + MPRIS + volume |
| **Terminal & Shell** | **Kitty** + Bash + **Starship** + **Fastfetch** | Auto-Matugen glass background + true-hue Catppuccin Mocha ANSI |
| **Browser** | **Zen Browser** | Native Wayland frosted glass sidebar/toolbar (`userChrome.css` + Auto-Matugen) |
| **Editor** | **Neovim (LazyVim)** | Catppuccin Mocha Transparent + Hyprland LuaLS stubs (`.luarc.json`) |
| **IME & Clipboard** | `fcitx5` + `mozc`, `cliphist` + `wl-clipboard` | Japanese/Kanji (`Ctrl+Space`), clipboard picker (`Super+Shift+V`) |
| **Maintenance** | `systemd --user` Sunday timer + `arch-up` | Weekly `sudo pacman -Syu` reminder + safe cache pruning (`latest + 1` rollback) |

## Keybindings

| Shortcut | Action |
| :--- | :--- |
| `Super + Q` / `Super + Return` | Terminal (Kitty) |
| `Super + R` | Rofi App Grid Launcher |
| `Super + E` / `Super + Shift + E` | File Manager (`yazi` / `thunar`) |
| `Super + B` / `Ctrl + Shift + Esc` | System Monitor (`btop`) |
| `Super + W` | **Quickshell Wallpaper & Theme Hub** (Static / GIF / Video + Auto-Matugen) |
| `Super + Shift + W` | **Work Mode Picker** (Coding / Study / Artist / Gaming / Quiet) |
| `Super + T` | **Quickshell To-Do & Mini Calendar Drawer** |
| `Super + Shift + N` | **Mode Artist / Neutral** (`#7f848e` neutral UI for drawing/CSP) |
| `Super + Shift + V` | Clipboard History (`cliphist`) |
| `Super + N` | Toggle SwayNC Notification Center |
| `Super + L` / `Super + X` | Lock (`hyprlock`) / Power Menu (`wlogout`) |
| `Super + G` / `Super + Tab` | Toggle Window Group (Tab) & cycle tabs |
| `Super + S` / `Super + Shift + S` | Toggle / move to Scratchpad |
| `Print` / `Ctrl+Print` / `Shift+Print` / `Super+Print` | Area→Clipboard / Area→File / Full→File / Area→Satty |
| `Super + Shift + C` | Color Picker (`hyprpicker -a`) |
| `Ctrl + Space` | Toggle Japanese IME (`fcitx5` + `mozc`) |

## Quick Deploy (GNU Stow)

```bash
git clone -b v2 git@github.com:Aerhead09/Setup-dotfiles-arch.git ~/dotfiles
cd ~/dotfiles
stow -t ~ bash btop fastfetch fcitx5 hypr kitty maintenance matugen quickshell rofi starship swaync waybar wlogout
mkdir -p "$HOME/.config/zen/<your-profile>/chrome"
# Optionally stow zen after matching your Zen profile folder name
```

> **Note:** Previous v1 dotfiles (Manhattan Cafe theme) remain preserved on the original `main` branch.
