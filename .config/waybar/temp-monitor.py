#!/usr/bin/env python3
import os
import glob
import json

cpu_temp = 0
for p in glob.glob("/sys/class/hwmon/hwmon*"):
    name = open(f"{p}/name").read().strip() if os.path.exists(f"{p}/name") else ""
    if "k10temp" in name:
        for tf in glob.glob(f"{p}/temp*_input"):
            try:
                t = int(open(tf).read().strip()) // 1000
                cpu_temp = max(cpu_temp, t)
            except Exception:
                pass

gpu_temp = 0
gpu_junc = 0
gpu_mem = 0
for p in glob.glob("/sys/class/hwmon/hwmon*"):
    name = open(f"{p}/name").read().strip() if os.path.exists(f"{p}/name") else ""
    if "amdgpu" in name:
        for tf in glob.glob(f"{p}/temp*_input"):
            label_f = tf.replace("_input", "_label")
            label = open(label_f).read().strip() if os.path.exists(label_f) else ""
            try:
                t = int(open(tf).read().strip()) // 1000
                if "edge" in label or "temp1" in tf:
                    gpu_temp = t
                elif "junction" in label:
                    gpu_junc = t
                elif "mem" in label:
                    gpu_mem = t
            except Exception:
                pass

# Choose thermometer icon based on temp
if cpu_temp >= 80:
    icon = ""
elif cpu_temp >= 70:
    icon = ""
elif cpu_temp >= 60:
    icon = ""
else:
    icon = ""

text = f"{icon} {cpu_temp}°C"
tooltip = (
    f"Temperatures:\n"
    f"CPU (Ryzen 7 9800X3D): {cpu_temp}°C\n"
    f"GPU Edge (RX 9070): {gpu_temp}°C\n"
    f"GPU Junction: {gpu_junc}°C\n"
    f"GPU VRAM: {gpu_mem}°C"
)

# Return class critical/warning for style.css
cls = "normal"
if cpu_temp >= 80:
    cls = "critical"
elif cpu_temp >= 70:
    cls = "warning"

print(json.dumps({"text": text, "tooltip": tooltip, "class": cls}))
