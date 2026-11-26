#!/usr/bin/env python3
import html
import subprocess

try:
    out = subprocess.check_output(
        ["playerctl", "metadata", "--format", "{{status}}\t{{title}}\t{{artist}}"],
        stderr=subprocess.DEVNULL,
    ).decode("utf-8", errors="replace").rstrip("\r\n")

    parts = out.split("\t")
    if len(parts) >= 2 and parts[0] in ("Playing", "Paused"):
        status = parts[0]
        title = parts[1].strip()
        artist = parts[2].strip() if len(parts) >= 3 else ""

        if title:
            title = html.escape(title)
            artist = html.escape(artist)
            icon = "" if status == "Playing" else ""
            if artist:
                print(f"{icon}  {title} • {artist}")
            else:
                print(f"{icon}  {title}")
            raise SystemExit(0)
except SystemExit:
    raise
except Exception:
    pass

# When nothing is playing, print a single space so hyprlock does NOT fall back to "Sample Text"
print(" ")
