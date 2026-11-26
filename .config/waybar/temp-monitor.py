#!/usr/bin/env python3
import glob
import json
import os

cpu_temp = 0
gpu_temp = 0
gpu_junc = 0
gpu_mem = 0

for p in glob.glob("/sys/class/hwmon/hwmon*"):
    name_path = f"{p}/name"
    if not os.path.exists(name_path):
        continue
    try:
        with open(name_path, encoding="utf-8") as f:
            name = f.read().strip()
    except Exception:
        continue

    if "k10temp" in name:
        for tf in glob.glob(f"{p}/temp*_input"):
            try:
                with open(tf, encoding="utf-8") as f:
                    cpu_temp = max(cpu_temp, int(f.read().strip()) // 1000)
            except Exception:
                pass
    elif "amdgpu" in name:
        for tf in glob.glob(f"{p}/temp*_input"):
            label_f = tf.replace("_input", "_label")
            label = ""
            if os.path.exists(label_f):
                try:
                    with open(label_f, encoding="utf-8") as f:
                        label = f.read().strip()
                except Exception:
                    pass
            try:
                with open(tf, encoding="utf-8") as f:
                    t = int(f.read().strip()) // 1000
                if "edge" in label or "temp1" in tf:
                    gpu_temp = t
                elif "junction" in label:
                    gpu_junc = t
                elif "mem" in label:
                    gpu_mem = t
            except Exception:
                pass

if cpu_temp >= 80:
    icon = ""
    cls = "critical"
elif cpu_temp >= 70:
    icon = ""
    cls = "warning"
elif cpu_temp >= 60:
    icon = ""
    cls = "normal"
else:
    icon = ""
    cls = "normal"

text = f"{icon} {cpu_temp}°C"
tooltip = (
    f"Temperatures:\n"
    f"CPU (Ryzen 7 9800X3D): {cpu_temp}°C\n"
    f"GPU Edge (RX 9070 XT): {gpu_temp}°C\n"
    f"GPU Junction: {gpu_junc}°C\n"
    f"GPU VRAM: {gpu_mem}°C"
)

print(json.dumps({"text": text, "tooltip": tooltip, "class": cls}))
