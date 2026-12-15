#!/usr/bin/env python3
"""Scan recent screenshots/GIFs and GSR video clips, generating cached video thumbnails."""
from __future__ import annotations

import hashlib
import json
import os
import subprocess
from pathlib import Path

SHOTS_DIR = Path.home() / "Pictures" / "screenshots"
CLIPS_DIR = Path("/run/media/pda/HDD/videos/obs")
THUMB_DIR = Path.home() / ".cache" / "quickshell" / "clip-thumbs"
SHOT_EXTS = {".jpg", ".jpeg", ".png", ".gif", ".webp"}
CLIP_EXTS = {".mp4", ".mkv", ".webm", ".mov"}
LIMIT = 18


def human_size(n: int) -> str:
    val = float(n)
    for unit in ("B", "KB", "MB", "GB"):
        if val < 1024 or unit == "GB":
            return f"{val:.0f} {unit}" if unit in ("B", "KB") else f"{val:.1f} {unit}"
        val /= 1024.0
    return f"{n} B"


def ensure_clip_thumb(video_path: Path, mtime: int) -> str:
    THUMB_DIR.mkdir(parents=True, exist_ok=True)
    key = hashlib.sha1(f"{video_path}:{mtime}".encode()).hexdigest()[:16]
    thumb_path = THUMB_DIR / f"{key}.png"
    if not thumb_path.exists():
        try:
            subprocess.run(
                ["ffmpegthumbnailer", "-i", str(video_path), "-o", str(thumb_path), "-s", "240", "-q", "6"],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=6,
                check=False,
            )
        except Exception:
            pass
    return f"file://{thumb_path}" if thumb_path.exists() else ""


def collect_items(directory: Path, exts: set[str], is_video: bool) -> list[dict]:
    if not directory.is_dir():
        return []
    entries = []
    try:
        for p in directory.iterdir():
            if p.is_file() and p.suffix.lower() in exts:
                try:
                    st = p.stat()
                    entries.append((st.st_mtime, st.st_size, p))
                except OSError:
                    continue
    except OSError:
        return []

    entries.sort(key=lambda item: item[0], reverse=True)
    out = []
    for mtime, size, p in entries[:LIMIT]:
        thumb = ensure_clip_thumb(p, int(mtime)) if is_video else f"file://{p}"
        out.append({
            "path": str(p),
            "name": p.name,
            "thumb": thumb,
            "size": human_size(size),
            "mtime": int(mtime),
            "isGif": p.suffix.lower() == ".gif",
            "isVideo": is_video,
        })
    return out


def main() -> None:
    payload = {
        "shots": collect_items(SHOTS_DIR, SHOT_EXTS, is_video=False),
        "clips": collect_items(CLIPS_DIR, CLIP_EXTS, is_video=True),
    }
    print(json.dumps(payload))


if __name__ == "__main__":
    main()
