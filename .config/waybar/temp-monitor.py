#!/usr/bin/env python3
import glob
import json
import os
import signal
import sys
import time

signal.signal(signal.SIGPIPE, signal.SIG_DFL)

K10_INPUTS: list[str] = []
AMDGPU_INPUTS: list[tuple[str, str]] = []

for p in sorted(glob.glob("/sys/class/hwmon/hwmon*")):
    name_path = f"{p}/name"
    if not os.path.exists(name_path):
        continue
    try:
        with open(name_path, encoding="utf-8") as f:
            name = f.read().strip()
    except Exception:
        continue

    if "k10temp" in name:
        K10_INPUTS.extend(sorted(glob.glob(f"{p}/temp*_input")))
    elif "amdgpu" in name:
        for tf in sorted(glob.glob(f"{p}/temp*_input")):
            label_f = tf.replace("_input", "_label")
            label = ""
            if os.path.exists(label_f):
                try:
                    with open(label_f, encoding="utf-8") as f:
                        label = f.read().strip()
                except Exception:
                    pass
            AMDGPU_INPUTS.append((tf, label))


def read_millideg(path: str) -> int | None:
    try:
        with open(path, encoding="utf-8") as f:
            return int(f.read().strip()) // 1000
    except Exception:
        return None


while True:
    cpu_temp = 0
    for tf in K10_INPUTS:
        val = read_millideg(tf)
        if val is not None and val > cpu_temp:
            cpu_temp = val

    gpu_temp = 0
    gpu_junc = 0
    gpu_mem = 0
    for tf, label in AMDGPU_INPUTS:
        val = read_millideg(tf)
        if val is None:
            continue
        if "edge" in label or "temp1" in tf:
            gpu_temp = val
        elif "junction" in label:
            gpu_junc = val
        elif "mem" in label:
            gpu_mem = val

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

    payload = {
        "text": f"{icon} {cpu_temp}°C",
        "tooltip": (
            f"Temperatures:\n"
            f"CPU (Ryzen 7 9800X3D): {cpu_temp}°C\n"
            f"GPU Edge (RX 9070 XT): {gpu_temp}°C\n"
            f"GPU Junction: {gpu_junc}°C\n"
            f"GPU VRAM: {gpu_mem}°C"
        ),
        "class": cls,
    }
    try:
        sys.stdout.write(json.dumps(payload) + "\n")
        sys.stdout.flush()
    except BrokenPipeError:
        sys.exit(0)

    time.sleep(2.0)
