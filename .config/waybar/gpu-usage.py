#!/usr/bin/env python3
"""Persistent Waybar GPU telemetry module targeting the discrete AMD GPU."""

import glob
import json
import os
import re
import signal
import sys
import time

signal.signal(signal.SIGPIPE, signal.SIG_DFL)

BARS = [" ", "▂", "▃", "▄", "▅", "▆", "▇", "█"]
GIB = 1024**3


def read_int(path: str) -> int | None:
    """Read an integer sysfs attribute, returning None on error."""
    try:
        with open(path, encoding="utf-8") as f:
            return int(f.read().strip())
    except Exception:
        return None


def pick_gpu_device() -> str | None:
    """Select the discrete DRM card device with the largest VRAM capacity."""
    best_dev: str | None = None
    best_vram = -1
    for total_path in sorted(glob.glob("/sys/class/drm/card*/device/mem_info_vram_total")):
        total = read_int(total_path)
        if total is not None and total > best_vram:
            best_vram = total
            best_dev = os.path.dirname(total_path)
    if best_dev:
        return best_dev
    busy_paths = sorted(glob.glob("/sys/class/drm/card*/device/gpu_busy_percent"))
    return os.path.dirname(busy_paths[0]) if busy_paths else None


def first_existing(pattern: str) -> str | None:
    """Return the first sorted match for a glob pattern."""
    matches = sorted(glob.glob(pattern))
    return matches[0] if matches else None


def read_sclk_mhz(sclk_path: str) -> int | None:
    """Parse active core clock in MHz from pp_dpm_sclk."""
    try:
        with open(sclk_path, encoding="utf-8") as f:
            for line in f:
                if "*" in line:
                    m = re.search(r":\s*(\d+)\s*MHz", line, re.IGNORECASE)
                    if m:
                        return int(m.group(1))
    except Exception:
        pass
    return None


def main() -> None:
    """Stream JSON telemetry updates to Waybar when values change."""
    dev = pick_gpu_device()
    busy_path = f"{dev}/gpu_busy_percent" if dev else ""
    vram_used_path = f"{dev}/mem_info_vram_used" if dev else ""
    vram_total_path = f"{dev}/mem_info_vram_total" if dev else ""
    sclk_path = f"{dev}/pp_dpm_sclk" if dev else ""
    temp_path = first_existing(f"{dev}/hwmon/hwmon*/temp1_input") if dev else None
    power_path = (
        first_existing(f"{dev}/hwmon/hwmon*/power1_average")
        or first_existing(f"{dev}/hwmon/hwmon*/power1_input")
        if dev
        else None
    )

    last_payload = ""
    while True:
        gpu_pct = read_int(busy_path) or 0 if busy_path else 0
        idx = min(len(BARS) - 1, max(0, int((gpu_pct / 100.0) * len(BARS))))
        bar_icon = BARS[idx]

        sclk_mhz = read_sclk_mhz(sclk_path) if sclk_path else None
        usage_line = f"GPU Usage: {gpu_pct}%" + (f" ({sclk_mhz} MHz)" if sclk_mhz is not None else "")

        lines = ["AMD Radeon RX 9070 XT", usage_line]

        vram_used = read_int(vram_used_path) if vram_used_path else None
        vram_total = read_int(vram_total_path) if vram_total_path else None
        if vram_used is not None and vram_total:
            vram_pct = round(vram_used * 100 / vram_total)
            lines.append(f"VRAM: {vram_used / GIB:.1f} / {vram_total / GIB:.1f} GiB ({vram_pct}%)")

        power_uw = read_int(power_path) if power_path else None
        if power_uw is not None:
            lines.append(f"Power: {round(power_uw / 1_000_000)} W")

        temp_mdeg = read_int(temp_path) if temp_path else None
        if temp_mdeg is not None:
            lines.append(f"Temperature: {temp_mdeg // 1000}°C")

        lines.append("Left-click: LACT")

        payload = json.dumps({
            "text": f"󰢮 {bar_icon} {gpu_pct:>2}%",
            "tooltip": "\n".join(lines),
        })
        if payload != last_payload:
            last_payload = payload
            try:
                sys.stdout.write(payload + "\n")
                sys.stdout.flush()
            except BrokenPipeError:
                sys.exit(0)

        time.sleep(2.0)


if __name__ == "__main__":
    main()
