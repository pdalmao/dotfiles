#!/usr/bin/env python3
import glob
import json
import signal
import sys
import time

signal.signal(signal.SIGPIPE, signal.SIG_DFL)

BARS = [" ", "▂", "▃", "▄", "▅", "▆", "▇", "█"]
BUSY_PATHS = sorted(glob.glob("/sys/class/drm/card*/device/gpu_busy_percent"))
TEMP_PATHS = sorted(glob.glob("/sys/class/drm/card*/device/hwmon/hwmon*/temp1_input"))
VRAM_PATHS = sorted(glob.glob("/sys/class/drm/card*/device/mem_busy_percent"))


def read_int(path: str) -> int | None:
    try:
        with open(path, encoding="utf-8") as f:
            return int(f.read().strip())
    except Exception:
        return None


while True:
    gpu_pct = 0
    for path in BUSY_PATHS:
        val = read_int(path)
        if val is not None and val > gpu_pct:
            gpu_pct = val

    idx = min(len(BARS) - 1, max(0, int((gpu_pct / 100.0) * len(BARS))))
    bar_icon = BARS[idx]

    temp_c = 0
    for path in TEMP_PATHS:
        val = read_int(path)
        if val is not None:
            temp_c = val // 1000

    vram_pct = 0
    for path in VRAM_PATHS:
        val = read_int(path)
        if val is not None:
            vram_pct = val

    payload = {
        "text": f"󰢮 {bar_icon} {gpu_pct:>2}%",
        "tooltip": (
            f"AMD Radeon RX 9070 XT\n"
            f"GPU Usage: {gpu_pct}%\n"
            f"VRAM Usage: {vram_pct}%\n"
            f"Temperature: {temp_c}°C"
        ),
    }
    try:
        sys.stdout.write(json.dumps(payload) + "\n")
        sys.stdout.flush()
    except BrokenPipeError:
        sys.exit(0)

    time.sleep(2.0)
