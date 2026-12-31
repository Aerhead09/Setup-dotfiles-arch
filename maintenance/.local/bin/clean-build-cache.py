#!/usr/bin/env python3
"""
Safe AUR / Paru compile leftover cleaner (~/.cache/paru/clone).
- Removes leftover raw compile directories (src/, pkg/) after builds.
- Keeps the 2 newest built packages (*.pkg.tar.*) per AUR package
  (latest + 1 version before latest for safe rollback).
- Keeps the 2 newest source archives per package.
"""
from __future__ import annotations

import shutil
import sys
from pathlib import Path

KEEP_VERSIONS = 2  # latest + 1 versi sebelum latest
CACHE_ROOT = (Path.home() / ".cache" / "paru" / "clone").resolve()
ARCHIVE_SUFFIXES = (".tar.gz", ".tar.xz", ".tar.zst", ".tar.bz2", ".zip", ".deb", ".rpm", ".AppImage")


def dir_size(path: Path) -> int:
    total = 0
    if path.is_file() or path.is_symlink():
        try:
            return path.lstat().st_size
        except OSError:
            return 0
    for p in path.rglob("*"):
        try:
            if p.is_file() and not p.is_symlink():
                total += p.stat().st_size
        except OSError:
            pass
    return total


def is_built_pkg(p: Path) -> bool:
    name = p.name
    return ".pkg.tar." in name and not name.endswith(".sig")


def is_source_archive(p: Path) -> bool:
    name = p.name
    if ".pkg.tar." in name:
        return False
    return any(name.endswith(suf) for suf in ARCHIVE_SUFFIXES)


def human_bytes(n: int) -> str:
    val = float(n)
    for unit in ("B", "KiB", "MiB", "GiB"):
        if val < 1024 or unit == "GiB":
            return f"{val:.1f} {unit}" if unit != "B" else f"{int(val)} B"
        val /= 1024.0
    return f"{val:.1f} GiB"


def clean_paru_cache(dry_run: bool = False) -> tuple[int, int]:
    if not CACHE_ROOT.is_dir():
        return 0, 0

    freed = 0
    removed_items = 0

    for pkg_dir in sorted(CACHE_ROOT.iterdir()):
        if not pkg_dir.is_dir() or pkg_dir.is_symlink():
            continue
        if pkg_dir.resolve().parent != CACHE_ROOT:
            continue

        # 1. Hapus folder mentah bekas compile (src/ & pkg/)
        for build_sub in ("src", "pkg"):
            target = pkg_dir / build_sub
            if target.is_dir() and not target.is_symlink() and target.resolve().parent == pkg_dir.resolve():
                sz = dir_size(target)
                if not dry_run:
                    shutil.rmtree(target, ignore_errors=True)
                freed += sz
                removed_items += 1

        # 2. Sisakan 2 file paket build terbaru (latest + 1 sebelum latest)
        built_pkgs = sorted(
            [p for p in pkg_dir.iterdir() if p.is_file() and is_built_pkg(p)],
            key=lambda p: p.stat().st_mtime,
            reverse=True,
        )
        for old_pkg in built_pkgs[KEEP_VERSIONS:]:
            sz = dir_size(old_pkg)
            if not dry_run:
                old_pkg.unlink(missing_ok=True)
            freed += sz
            removed_items += 1
            sig = pkg_dir / (old_pkg.name + ".sig")
            if sig.is_file():
                sz_sig = dir_size(sig)
                if not dry_run:
                    sig.unlink(missing_ok=True)
                freed += sz_sig

        # 3. Sisakan 2 arsip source terbaru
        archives = sorted(
            [p for p in pkg_dir.iterdir() if p.is_file() and is_source_archive(p)],
            key=lambda p: p.stat().st_mtime,
            reverse=True,
        )
        for old_arc in archives[KEEP_VERSIONS:]:
            sz = dir_size(old_arc)
            if not dry_run:
                old_arc.unlink(missing_ok=True)
            freed += sz
            removed_items += 1

    return removed_items, freed


def main() -> None:
    dry_run = "--dry-run" in sys.argv[1:]
    count, freed = clean_paru_cache(dry_run=dry_run)
    prefix = "[dry-run] " if dry_run else ""
    if count > 0:
        print(f"{prefix}AUR build cache dibersihkan: {count} item dihapus, hemat {human_bytes(freed)} (menyisakan {KEEP_VERSIONS} versi terakhir).")
    else:
        print(f"{prefix}AUR build cache sudah bersih (menyisakan maks. {KEEP_VERSIONS} versi terakhir per paket).")


if __name__ == "__main__":
    main()
