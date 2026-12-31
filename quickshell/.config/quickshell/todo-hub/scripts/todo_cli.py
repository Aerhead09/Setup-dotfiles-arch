#!/usr/bin/env python3
"""
To-Do & Deadline CLI backend for Quickshell To-Do/Calendar Hub & Waybar badge.
Stores tasks cleanly in ~/DOKUMEN/Note/todos.json (atomic writes, stdlib only).
"""
from __future__ import annotations

import datetime as dt
import json
import os
import subprocess
import sys
import uuid
from pathlib import Path

DATA_DIR = Path.home() / "DOKUMEN" / "Note"
DATA_FILE = DATA_DIR / "todos.json"


def today_date() -> dt.date:
    return dt.date.today()


def load_tasks() -> list[dict]:
    if not DATA_FILE.is_file():
        return []
    try:
        raw = json.loads(DATA_FILE.read_text(encoding="utf-8"))
        if isinstance(raw, list):
            return raw
    except Exception:
        pass
    return []


def save_tasks(tasks: list[dict]) -> None:
    DATA_DIR.mkdir(parents=True, exist_ok=True)
    tmp = DATA_DIR / ".todos.json.tmp"
    tmp.write_text(json.dumps(tasks, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    os.replace(tmp, DATA_FILE)
    # Refresh Waybar custom/todo badge instantly (signal 8)
    subprocess.run(
        ["pkill", "-SIGRTMIN+8", "waybar"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
    )


def enrich_task(t: dict, ref: dt.date) -> dict:
    due = str(t.get("due") or "").strip()
    done = bool(t.get("done", False))
    status = "nodate"
    badge = "No date"
    sort_key = (1 if done else 0, "9999-99-99", t.get("created", ""))

    if due:
        try:
            d = dt.date.fromisoformat(due)
            delta = (d - ref).days
            sort_key = (1 if done else 0, due, t.get("created", ""))
            if done:
                status = "done"
                badge = d.strftime("%d %b")
            elif delta < 0:
                status = "overdue"
                badge = f"Telat {abs(delta)}h ({d.strftime('%d %b')})"
            elif delta == 0:
                status = "today"
                badge = "Hari ini"
            elif delta == 1:
                status = "soon"
                badge = "Besok"
            elif delta <= 7:
                status = "soon"
                badge = f"H-{delta} · {d.strftime('%d %b')}"
            else:
                status = "upcoming"
                badge = d.strftime("%d %b %Y") if d.year != ref.year else d.strftime("%d %b")
        except ValueError:
            pass
    elif done:
        status = "done"
        badge = "Selesai"

    return {
        "id": str(t.get("id") or ""),
        "title": str(t.get("title") or ""),
        "due": due,
        "done": done,
        "status": status,
        "badge": badge,
        "created": str(t.get("created") or ""),
        "_sort": sort_key,
    }


def cmd_list() -> None:
    ref = today_date()
    tasks = [enrich_task(t, ref) for t in load_tasks()]
    tasks.sort(key=lambda x: x["_sort"])
    for t in tasks:
        t.pop("_sort", None)

    overdue = sum(1 for t in tasks if not t["done"] and t["status"] == "overdue")
    due_today = sum(1 for t in tasks if not t["done"] and t["status"] == "today")
    open_total = sum(1 for t in tasks if not t["done"])

    print(
        json.dumps(
            {
                "today": ref.isoformat(),
                "overdue": overdue,
                "dueToday": due_today,
                "openTotal": open_total,
                "tasks": tasks,
            },
            ensure_ascii=False,
        )
    )


def cmd_add(title: str, due: str) -> None:
    title = title.strip()
    due = due.strip()
    if not title:
        cmd_list()
        return
    if due:
        try:
            dt.date.fromisoformat(due)
        except ValueError:
            due = ""
    tasks = load_tasks()
    tasks.append(
        {
            "id": uuid.uuid4().hex[:10],
            "title": title,
            "due": due,
            "done": False,
            "created": dt.datetime.now().isoformat(timespec="seconds"),
        }
    )
    save_tasks(tasks)
    cmd_list()


def cmd_toggle(task_id: str) -> None:
    tasks = load_tasks()
    for t in tasks:
        if t.get("id") == task_id:
            t["done"] = not bool(t.get("done", False))
            break
    save_tasks(tasks)
    cmd_list()


def cmd_delete(task_id: str) -> None:
    tasks = [t for t in load_tasks() if t.get("id") != task_id]
    save_tasks(tasks)
    cmd_list()


def cmd_clear_done() -> None:
    tasks = [t for t in load_tasks() if not bool(t.get("done", False))]
    save_tasks(tasks)
    cmd_list()


def cmd_waybar() -> None:
    ref = today_date()
    tasks = [enrich_task(t, ref) for t in load_tasks()]
    open_tasks = [t for t in tasks if not t["done"]]
    open_tasks.sort(key=lambda x: x["_sort"])

    overdue = [t for t in open_tasks if t["status"] == "overdue"]
    today_list = [t for t in open_tasks if t["status"] == "today"]
    urgent_count = len(overdue) + len(today_list)

    if overdue:
        cls = "overdue"
        text = f"󰄲 {urgent_count}"
    elif today_list:
        cls = "due"
        text = f"󰄲 {urgent_count}"
    elif open_tasks:
        cls = "normal"
        text = f"󰄲 {len(open_tasks)}"
    else:
        cls = "empty"
        text = "󰄳 0"

    if not open_tasks:
        tooltip = "Tidak ada tugas aktif\nKlik atau tekan Super+T untuk tambah tugas"
    else:
        lines = [f"Tasks aktif: {len(open_tasks)} (Hari ini/Telat: {urgent_count})", ""]
        for t in open_tasks[:8]:
            lines.append(f"• [{t['badge']}] {t['title']}")
        if len(open_tasks) > 8:
            lines.append(f"  +{len(open_tasks) - 8} tugas lainnya...")
        lines.append("\nKlik / Super+T untuk buka kalender & to-do")
        tooltip = "\n".join(lines)

    print(json.dumps({"text": text, "tooltip": tooltip, "class": cls}, ensure_ascii=False))


def main() -> None:
    args = sys.argv[1:]
    cmd = args[0] if args else "list"
    if cmd == "list":
        cmd_list()
    elif cmd == "add":
        title = args[1] if len(args) > 1 else ""
        due = args[2] if len(args) > 2 else ""
        cmd_add(title, due)
    elif cmd == "toggle" and len(args) > 1:
        cmd_toggle(args[1])
    elif cmd == "delete" and len(args) > 1:
        cmd_delete(args[1])
    elif cmd == "clear-done":
        cmd_clear_done()
    elif cmd == "waybar":
        cmd_waybar()
    else:
        cmd_list()


if __name__ == "__main__":
    main()
