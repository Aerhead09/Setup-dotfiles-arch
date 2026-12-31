#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Pengingat Mingguan Update Arch (Setiap Minggu via systemd --user timer)
# - Otomatis membersihkan bekas compile AUR (menyisakan latest + 1 sebelum latest)
# - Mengecek jumlah update resmi & AUR tanpa sudo
# - Mengirim notifikasi rapi ke SwayNC untuk menjalankan `arch-up` (sudo pacman -Syu)
# ==============================================================================

CLEAN_MSG=""
if [[ -x "$HOME/.local/bin/clean-build-cache.py" ]]; then
    CLEAN_MSG=$(python3 "$HOME/.local/bin/clean-build-cache.py" 2>/dev/null || true)
fi

OFFICIAL_COUNT=0
if command -v checkupdates >/dev/null 2>&1; then
    # checkupdates exit 2 jika tidak ada update; aman & tidak ubah DB pacman
    OUT=$(checkupdates 2>/dev/null || true)
    if [[ -n "$OUT" ]]; then
        OFFICIAL_COUNT=$(printf '%s\n' "$OUT" | wc -l)
    fi
fi

AUR_COUNT=0
if command -v paru >/dev/null 2>&1; then
    AUR_OUT=$(paru -Qua 2>/dev/null || true)
    if [[ -n "$AUR_OUT" ]]; then
        AUR_COUNT=$(printf '%s\n' "$AUR_OUT" | wc -l)
    fi
fi

PKG_CACHE_SIZE=$( (du -sh /var/cache/pacman/pkg 2>/dev/null || true) | awk 'NR==1{print $1}' )
[[ -z "$PKG_CACHE_SIZE" ]] && PKG_CACHE_SIZE="?"

TITLE="󰣇 Waktunya Update Mingguan Arch!"
BODY="Update tersedia: ${OFFICIAL_COUNT} resmi · ${AUR_COUNT} AUR
Cache pacman: ${PKG_CACHE_SIZE}
Jalankan di terminal: arch-up  (sudo pacman -Syu + paccache -rk2)"

if [[ -n "$CLEAN_MSG" ]]; then
    BODY="${BODY}
${CLEAN_MSG}"
fi

notify-send -u normal -a "Arch Weekly Maintenance" "$TITLE" "$BODY"
