#!/usr/bin/env python3
# Fixed-width system telemetry for hyprlock to prevent label jitter / resizing

# Uptime (strictly 9 characters: e.g. "  0h 56m" or "  2d 04h")
try:
    with open("/proc/uptime") as f:
        up_secs = int(float(f.read().split()[0]))
        days = up_secs // 86400
        hours = (up_secs % 86400) // 3600
        mins = (up_secs % 3600) // 60
        if days > 0:
            up_str = f" {days:>2d}d {hours:02d}h"
        else:
            up_str = f" {hours:>2d}h {mins:02d}m"
except Exception:
    up_str = "  --h --"

# CPU Load 1m (strictly 7 characters: e.g. "  0.53")
try:
    with open("/proc/loadavg") as f:
        l1 = float(f.read().split()[0])
        cpu_str = f" {l1:>5.2f}"
except Exception:
    cpu_str = "  --  "

# RAM Usage (strictly 13 characters: e.g. "  7.7G (25%)")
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
        pct_capped = min(int(round(pct)), 99)
        ram_str = f" {used:>4.1f}G ({pct_capped:>2d}%)"
except Exception:
    ram_str = "   --G ( --)"

print(f"{up_str}   │   {cpu_str}   │   {ram_str}")
