#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Mode Artist / Netral (Super+Shift+N)
# Menetralkan warna aksen UI (#7f848e) agar tidak mendistorsi persepsi warna
# saat menggambar / mewarnai di Clip Studio Paint.
# ==============================================================================

mkdir -p "$HOME/.cache/matugen"
matugen color hex "#7f848e" -t scheme-neutral >/dev/null 2>&1
notify-send "🎨 Mode Artist (Netral)" "Palet UI dinetralkan (#7f848e) untuk akurasi warna."
