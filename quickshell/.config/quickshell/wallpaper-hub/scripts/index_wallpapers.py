#!/usr/bin/env python3
"""
Fast cached wallpaper & live-video indexer for Quickshell Wallpaper & Theme Hub.
Scans ~/Pictures/Wallpapers, ~/Wallpapers, ~/Videos/Wallpapers, and ~/Pictures
(excluding Screenshots), generates cached 16:9 JPEG thumbnails, and emits JSON.
"""
from __future__ import annotations

import concurrent.futures
import hashlib
import json
import os
import subprocess
from pathlib import Path

HOME = Path.home()
THUMB_DIR = HOME / ".cache" / "wall-thumbs"
STATE_FILE = HOME / ".cache" / "matugen" / "hub-state.json"

STATIC_EXTS = {".jpg", ".jpeg", ".png", ".webp"}
GIF_EXTS = {".gif"}
VIDEO_EXTS = {".mp4", ".webm", ".mkv", ".mov"}
ALL_EXTS = STATIC_EXTS | GIF_EXTS | VIDEO_EXTS

SEARCH_ROOTS = [
    HOME / "Pictures" / "Wallpapers",
    HOME / "Pictures" / "Wallpaper",
    HOME / "Pictures" / "wallpapers",
    HOME / "Pictures" / "wallpaper",
    HOME / "Videos" / "Wallpapers",
    HOME / "Videos" / "Wallpaper",
    HOME / "Videos" / "wallpapers",
    HOME / "Videos" / "wallpaper",
    HOME / "Wallpapers",
]

EXCLUDE_DIR_NAMES = {"Screenshots", ".git", ".cache", "node_modules", "__pycache__"}


def classify(ext: str) -> str:
    if ext in VIDEO_EXTS:
        return "video"
    if ext in GIF_EXTS:
        return "gif"
    return "static"


def make_thumb(entry: dict) -> dict:
    src = Path(entry["path"])
    kind = entry["kind"]
    sig = f"{src}:{entry['mtime']}:{entry['size']}"
    digest = hashlib.sha1(sig.encode("utf-8")).hexdigest()[:16]
    thumb = THUMB_DIR / f"{digest}.jpg"

    if not thumb.exists() or thumb.stat().st_size == 0:
        tmp = THUMB_DIR / f".{digest}.tmp.jpg"
        ok = False
        if kind == "video":
            for seek in ("00:00:01", "00:00:00"):
                res = subprocess.run(
                    [
                        "ffmpeg",
                        "-y",
                        "-loglevel",
                        "error",
                        "-ss",
                        seek,
                        "-i",
                        str(src),
                        "-frames:v",
                        "1",
                        "-vf",
                        "scale=384:216:force_original_aspect_ratio=increase,crop=384:216",
                        "-q:v",
                        "4",
                        str(tmp),
                    ],
                    stdout=subprocess.DEVNULL,
                    stderr=subprocess.DEVNULL,
                )
                if res.returncode == 0 and tmp.exists() and tmp.stat().st_size > 0:
                    ok = True
                    break
        else:
            src_arg = f"{src}[0]" if kind == "gif" else str(src)
            res = subprocess.run(
                [
                    "magick",
                    src_arg,
                    "-auto-orient",
                    "-thumbnail",
                    "384x216^",
                    "-gravity",
                    "center",
                    "-extent",
                    "384x216",
                    "-quality",
                    "84",
                    str(tmp),
                ],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
            )
            if res.returncode == 0 and tmp.exists() and tmp.stat().st_size > 0:
                ok = True

        if ok:
            tmp.replace(thumb)
        elif tmp.exists():
            tmp.unlink(missing_ok=True)

    entry["thumb"] = thumb.as_uri() if thumb.exists() else src.as_uri()
    return entry


def collect_files() -> list[dict]:
    seen_real: set[str] = set()
    items: list[dict] = []

    for root in SEARCH_ROOTS:
        if not root.is_dir():
            continue
        root_depth = len(root.parts)
        for dirpath, dirnames, filenames in os.walk(root):
            cur = Path(dirpath)
            depth = len(cur.parts) - root_depth
            dirnames[:] = [
                d
                for d in sorted(dirnames)
                if not d.startswith(".") and d not in EXCLUDE_DIR_NAMES and depth < 4
            ]
            for fname in sorted(filenames):
                if fname.startswith("."):
                    continue
                ext = Path(fname).suffix.lower()
                if ext not in ALL_EXTS:
                    continue
                full = cur / fname
                try:
                    real = str(full.resolve())
                    if real in seen_real:
                        continue
                    st = full.stat()
                    if st.st_size == 0:
                        continue
                    seen_real.add(real)
                    rel = str(full.relative_to(HOME))
                    items.append(
                        {
                            "name": full.stem,
                            "filename": fname,
                            "rel": rel,
                            "path": str(full),
                            "kind": classify(ext),
                            "mtime": int(st.st_mtime),
                            "size": st.st_size,
                        }
                    )
                except OSError:
                    continue

    # Prioritaskan video & wallpaper yang lebih baru dulu? Sort alfabetis rapi per folder/nama
    items.sort(key=lambda x: (x["kind"] != "video", x["name"].lower()))
    return items


def load_state() -> dict:
    default = {
        "activePath": "",
        "scheme": "scheme-tonal-spot",
        "mode": "dark",
        "transition": "wipe",
    }
    if STATE_FILE.is_file():
        try:
            data = json.loads(STATE_FILE.read_text(encoding="utf-8"))
            if isinstance(data, dict):
                default.update({k: v for k, v in data.items() if k in default and isinstance(v, str)})
        except Exception:
            pass
    return default


def main() -> None:
    THUMB_DIR.mkdir(parents=True, exist_ok=True)
    items = collect_files()
    with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:
        items = list(pool.map(make_thumb, items))

    # Strip field internal sebelum kirim ke QML
    cleaned = [
        {
            "name": it["name"],
            "filename": it["filename"],
            "rel": it["rel"],
            "path": it["path"],
            "thumb": it["thumb"],
            "kind": it["kind"],
        }
        for it in items
    ]
    print(json.dumps({"items": cleaned, "state": load_state()}, ensure_ascii=False))


if __name__ == "__main__":
    main()
