#!/usr/bin/env python3
import glob
import json

bars = [" ", "▂", "▃", "▄", "▅", "▆", "▇", "█"]

gpu_pct = 0
for path in glob.glob("/sys/class/drm/card*/device/gpu_busy_percent"):
    try:
        with open(path, encoding="utf-8") as f:
            gpu_pct = max(gpu_pct, int(f.read().strip()))
    except Exception:
        pass

idx = min(len(bars) - 1, max(0, int((gpu_pct / 100.0) * len(bars))))
bar_icon = bars[idx]

temp_c = 0
for path in glob.glob("/sys/class/drm/card*/device/hwmon/hwmon*/temp1_input"):
    try:
        with open(path, encoding="utf-8") as f:
            temp_c = int(f.read().strip()) // 1000
    except Exception:
        pass

vram_pct = 0
for path in glob.glob("/sys/class/drm/card*/device/mem_busy_percent"):
    try:
        with open(path, encoding="utf-8") as f:
            vram_pct = int(f.read().strip())
    except Exception:
        pass

text = f"󰢮 {bar_icon} {gpu_pct:>2}%"
tooltip = (
    f"AMD Radeon RX 9070 XT\n"
    f"GPU Usage: {gpu_pct}%\n"
    f"VRAM Usage: {vram_pct}%\n"
    f"Temperature: {temp_c}°C"
)

print(json.dumps({"text": text, "tooltip": tooltip}))
