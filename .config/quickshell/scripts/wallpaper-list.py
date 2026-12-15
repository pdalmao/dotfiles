#!/usr/bin/env python3
"""Scan wallpapers from waypaper config and emit cached thumbnail JSON."""
from __future__ import annotations

import configparser
import hashlib
import json
import subprocess
from pathlib import Path

CONFIG_INI = Path.home() / ".config" / "waypaper" / "config.ini"
CURRENT_CACHE = Path.home() / ".cache" / "hyprland-dotfiles" / "current_wallpaper"
THUMB_DIR = Path.home() / ".cache" / "quickshell" / "wall-thumbs"
IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".webp"}


def get_wallpaper_dir() -> Path:
    default_dir = Path.home() / "Pictures" / "wallpaper"
    if not CONFIG_INI.is_file():
        return default_dir
    cp = configparser.ConfigParser()
    try:
        cp.read(CONFIG_INI, encoding="utf-8")
        folder = cp.get("Settings", "folder", fallback="").strip()
        if folder:
            expanded = Path(folder).expanduser()
            if expanded.is_dir():
                return expanded
    except Exception:
        pass
    return default_dir


def get_current_wallpaper() -> str:
    try:
        raw = CURRENT_CACHE.read_text(encoding="utf-8").strip()
        if raw:
            return str(Path(raw).expanduser())
    except Exception:
        pass
    return ""


def ensure_thumb(img_path: Path, mtime: int) -> str:
    THUMB_DIR.mkdir(parents=True, exist_ok=True)
    key = hashlib.sha1(f"{img_path}:{mtime}".encode()).hexdigest()[:16]
    thumb_path = THUMB_DIR / f"{key}.jpg"
    if not thumb_path.exists():
        try:
            subprocess.run(
                [
                    "ffmpeg", "-y", "-v", "error",
                    "-i", str(img_path),
                    "-vf", "scale='min(280,iw)':-2",
                    "-frames:v", "1", "-q:v", "6",
                    str(thumb_path),
                ],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=8,
                check=False,
            )
        except Exception:
            pass
    return f"file://{thumb_path}" if thumb_path.exists() else f"file://{img_path}"


def main() -> None:
    root_dir = get_wallpaper_dir()
    current = get_current_wallpaper()
    items = []

    if root_dir.is_dir():
        found: list[tuple[str, Path, int]] = []
        for p in root_dir.rglob("*"):
            if p.is_file() and p.suffix.lower() in IMAGE_EXTS:
                try:
                    rel = p.relative_to(root_dir)
                    folder = str(rel.parent) if str(rel.parent) != "." else ""
                    found.append((str(rel).lower(), p, int(p.stat().st_mtime), folder))
                except OSError:
                    continue
        found.sort(key=lambda x: x[0])
        for _sort_key, p, mtime, folder in found:
            items.append({
                "path": str(p),
                "name": p.name,
                "folder": folder,
                "thumb": ensure_thumb(p, mtime),
            })

    print(json.dumps({"current": current, "dir": str(root_dir), "items": items}))


if __name__ == "__main__":
    main()
