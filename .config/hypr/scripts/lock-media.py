#!/usr/bin/env python3
import subprocess
import html

try:
    status = subprocess.check_output(
        ["playerctl", "status"],
        stderr=subprocess.DEVNULL
    ).decode().strip()

    if status in ["Playing", "Paused"]:
        title = subprocess.check_output(
            ["playerctl", "metadata", "title"],
            stderr=subprocess.DEVNULL
        ).decode().strip()
        artist = subprocess.check_output(
            ["playerctl", "metadata", "artist"],
            stderr=subprocess.DEVNULL
        ).decode().strip()

        if title:
            # Escape HTML/Pango characters (&, <, >)
            title = html.escape(title)
            artist = html.escape(artist)
            icon = "" if status == "Playing" else ""
            if artist:
                print(f"{icon}  {title} • {artist}")
            else:
                print(f"{icon}  {title}")
            exit(0)
except Exception:
    pass

# When nothing is playing, print a single space so hyprlock does NOT fall back to "Sample Text"
print(" ")
