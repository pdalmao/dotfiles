#!/usr/bin/env python3
# Fixed-width system telemetry for hyprlock to guarantee zero jitter or size jumping

# 1. Uptime: strictly formatted
try:
    with open("/proc/uptime") as f:
        up_secs = int(float(f.read().split()[0]))
        days = up_secs // 86400
        hours = (up_secs % 86400) // 3600
        mins = (up_secs % 3600) // 60
        if days > 0:
            up_val = f"{min(days, 99):>2d}d {hours:02d}h"
        else:
            up_val = f"{hours:>2d}h {mins:02d}m"
except Exception:
    up_val = " --h --m"

# 2. CPU 1m Load: strictly 5 chars for value
try:
    with open("/proc/loadavg") as f:
        l1 = float(f.read().split()[0])
        cpu_val = f"{min(l1, 99.99):>5.2f}"
except Exception:
    cpu_val = "  -- "

# 3. RAM Usage: strictly 4 chars for GB, 2 chars for %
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
        pct_capped = min(max(int(round(pct)), 0), 99)
        ram_val = f"{min(used, 99.9):>4.1f}G ({pct_capped:>2d}%)"
except Exception:
    ram_val = " --.-G ( --)"

# Each segment has identical character length, monospace font, and fixed padding:
print(f"  {up_val}   │     {cpu_val}   │     {ram_val}")
