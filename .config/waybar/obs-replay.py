#!/usr/bin/env python3
"""Persistent OBS Replay Buffer status indicator for Waybar.

Polls OBS Studio's WebSocket via `obs-cmd replay status` every 5 seconds.
Signals:
  SIGUSR1 -> Flash a 2.5s "Saved!" confirmation pill after Replay Buffer save.
  SIGUSR2 -> Trigger an immediate status refresh (e.g. after toggle click).
"""

from __future__ import annotations

import ctypes
import json
import os
import signal
import subprocess
import sys
import threading
import time

POLL_INTERVAL = 5.0
FLASH_DURATION = 2.5
REPLAY_CTL = os.path.expanduser("~/.config/hypr/scripts/replay-ctl.sh")
GSR_PATTERN = r"^(/usr/bin/)?gpu-screen-recorder([[:space:]]|$)"

wake_event = threading.Event()
flash_until = 0.0
last_payload = ""


def _on_usr1(_signum: int, _frame: object) -> None:
    global flash_until
    flash_until = time.monotonic() + FLASH_DURATION
    wake_event.set()


def _on_usr2(_signum: int, _frame: object) -> None:
    wake_event.set()


def emit(text: str, tooltip: str, cls: str) -> None:
    global last_payload
    payload = json.dumps({"text": text, "tooltip": tooltip, "class": cls})
    if payload != last_payload:
        last_payload = payload
        try:
            sys.stdout.write(payload + "\n")
            sys.stdout.flush()
        except BrokenPipeError:
            sys.exit(0)


def get_backend() -> str:
    try:
        res = subprocess.run(
            [REPLAY_CTL, "backend"],
            capture_output=True,
            text=True,
            timeout=1.5,
        )
        b = res.stdout.strip()
        if b in ("gsr", "obs"):
            return b
    except Exception:
        pass
    return "obs"


def check_replay_state() -> tuple[str, str, str]:
    if get_backend() == "gsr":
        try:
            pg = subprocess.run(
                ["pgrep", "-f", GSR_PATTERN],
                stdout=subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                timeout=1.5,
            )
            if pg.returncode == 0:
                return (
                    "",
                    "GPU Screen Recorder active (Scroll Lock to save 2m clip, click to toggle)",
                    "active",
                )
            return (
                " off",
                "GPU Screen Recorder paused (click to start 2m replay buffer)",
                "inactive",
            )
        except Exception:
            return (" ?", "GPU Screen Recorder status check failed", "inactive")

    try:
        pg = subprocess.run(
            ["pgrep", "-x", "obs"],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            timeout=1.5,
        )
        if pg.returncode != 0:
            return (
                " !",
                "OBS Studio is not running — replay clips are not armed",
                "offline",
            )
    except Exception:
        return (" !", "OBS status check failed", "offline")

    try:
        res = subprocess.run(
            ["obs-cmd", "replay", "status"],
            capture_output=True,
            text=True,
            timeout=2.0,
        )
        out = (res.stdout + "\n" + res.stderr).lower()
        if res.returncode == 0 and "running" in out and "not running" not in out:
            return (
                "",
                "OBS Replay Buffer active (Scroll Lock to save 2m clip, click to toggle)",
                "active",
            )
        if res.returncode == 0:
            return (
                " off",
                "OBS is running, but Replay Buffer is paused (click to start)",
                "inactive",
            )
        return (
            " ?",
            "OBS running (WebSocket unavailable — check Tools -> WebSocket Server)",
            "inactive",
        )
    except Exception:
        return (" ?", "Timed out querying OBS WebSocket", "inactive")


def main() -> None:
    try:
        ctypes.CDLL("libc.so.6").prctl(1, signal.SIGTERM)
    except Exception:
        pass
    signal.signal(signal.SIGPIPE, signal.SIG_DFL)
    signal.signal(signal.SIGUSR1, _on_usr1)
    signal.signal(signal.SIGUSR2, _on_usr2)

    while True:
        now = time.monotonic()
        if now < flash_until:
            emit(
                " Saved!",
                "Replay Buffer clip saved to /run/media/pda/HDD/videos/obs",
                "saved",
            )
            timeout = min(POLL_INTERVAL, max(0.1, flash_until - now))
        else:
            text, tooltip, cls = check_replay_state()
            emit(text, tooltip, cls)
            timeout = POLL_INTERVAL

        wake_event.wait(timeout=timeout)
        wake_event.clear()


if __name__ == "__main__":
    main()
