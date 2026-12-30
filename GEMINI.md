# Guardrails & Konteks Sistem (Arch Linux — ASUS TUF Gaming F15 FX506HEB)

Aturan ini **WAJIB DIPATUHI** oleh Antigravity setiap kali bekerja di repositori dotfiles maupun proyek di mesin ini.

## 1. Guardrails Keamanan Agen
1. **DILARANG `sudo` / `root`:** Jangan pernah menjalankan perintah dengan `sudo` atau hak `root` secara langsung. Jika perlu mengedit `/etc/`, `/boot/`, `/usr/`, mengelola service `systemd` sistem, atau menjalankan `pacman`, tuliskan perintahnya di chat agar Jean yang mengeksekusinya secara manual.
2. **Isolasi Ruang Kerja:** Hanya modifikasi file di dalam direktori user (`~/dotfiles`, `~/.config`, atau direktori proyek kerja yang sedang dikerjakan).
3. **Dilarang Perintah Hapus Destruktif:** Hindari `rm -rf` pada path dinamis/variabel.
4. **Git Checkpoint:** Selalu buat atau ingatkan *commit* Git di `~/dotfiles` sebelum melakukan perubahan besar pada konfigurasi Hyprland, Waybar/Quickshell, Rofi, Kitty, SwayNC, atau skrip tema Matugen.

## 2. Ringkasan Hardware & Stack Desktop
- **Laptop:** ASUS TUF Gaming F15 (`FX506HEB`) — Intel Core i7-11600H, Intel UHD + NVIDIA RTX 3050 Ti Laptop (4 GB VRAM), 16 GB RAM + ZRAM, 15.6" FHD **144Hz** (`eDP-1`).
- **OS & Kernel:** Arch Linux (`linux-cachyos` + `linux-cachyos-nvidia-open`), Btrfs (`@`, `@home`, `@log`, `@pkg`), `systemd-boot` (jaga fallback `\EFI\BOOT\BOOTX64.EFI`).
- **Manajemen Daya:** `asusctl` (`asusd`, baterai dibatasi 80%, `power-profiles-daemon` di-mask) + `supergfxctl`. **Jangan** pasang `tlp`.
- **Desktop & Ricing v2.0:** Hyprland-only (modular di `~/.config/hypr/conf.d/`), `greetd` autologin → `hyprlock` + `hypridle` (tanpa SDDM), `awww` + `mpvpaper`, `swaync` (tanpa `dunst`/`hyprpaper`), `rofi`, `kitty`, `fcitx5` + `mozc`, `cliphist`, `matugen` (*Tinted Frosted Glass* + Mode Artist Netral `Super+Shift+N`), `stow` untuk manajemen symlink dari `~/dotfiles`.
- **Storage Jembatan:** `/mnt/win_data` (`ntfs3`, SSD 512 GB `UUID=D0C8652CC86511D0`).
