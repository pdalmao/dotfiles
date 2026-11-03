#!/usr/bin/env python3
# Uptime
try:
    with open("/proc/uptime") as f:
        up_secs = int(float(f.read().split()[0]))
        h = up_secs // 3600
        m = (up_secs % 3600) // 60
        up_str = f" {h}h {m}m"
except Exception:
    up_str = " --"

# CPU Load (1m)
try:
    with open("/proc/loadavg") as f:
        l1 = f.read().split()[0]
        cpu_str = f" {l1}"
except Exception:
    cpu_str = " --"

# RAM
try:
    with open("/proc/meminfo") as f:
        mem = {}
        for line in f:
            parts = line.split(":")
            if len(parts) == 2:
                mem[parts[0].strip()] = int(parts[1].split()[0])
        total = mem.get("MemTotal", 0) / (1024 * 1024)
        avail = mem.get("MemAvailable", 0) / (1024 * 1024)
        used = total - avail
        pct = (used / total) * 100 if total > 0 else 0
        ram_str = f" {used:.1f}G ({pct:.0f}%)"
except Exception:
    ram_str = " --"

print(f"{up_str}   │   {cpu_str}   │   {ram_str}")
