#!/usr/bin/env python3
import glob
import json

bars = [" ", "▂", "▃", "▄", "▅", "▆", "▇", "█"]

gpu_pct = 0
for path in glob.glob("/sys/class/drm/card*/device/gpu_busy_percent"):
    try:
        val = int(open(path).read().strip())
        gpu_pct = max(gpu_pct, val)
    except Exception:
        pass

idx = min(len(bars) - 1, max(0, int((gpu_pct / 100.0) * len(bars))))
bar_icon = bars[idx]

temp_c = 0
for path in glob.glob("/sys/class/drm/card*/device/hwmon/hwmon*/temp1_input"):
    try:
        temp_c = int(open(path).read().strip()) // 1000
    except Exception:
        pass

vram_pct = 0
for path in glob.glob("/sys/class/drm/card*/device/mem_busy_percent"):
    try:
        vram_pct = int(open(path).read().strip())
    except Exception:
        pass

text = f"󰢮 {bar_icon} {gpu_pct:>2}%"
tooltip = f"AMD Radeon RX 9070\nGPU Usage: {gpu_pct}%\nVRAM Usage: {vram_pct}%\nTemperature: {temp_c}°C"

print(json.dumps({"text": text, "tooltip": tooltip}))
