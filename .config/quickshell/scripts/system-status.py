#!/usr/bin/env python3
"""On-demand status helper for Quickshell (backup, pacman updates, desktop tweaks)."""
from __future__ import annotations

import json
import re
import subprocess
import sys
from pathlib import Path

FEATURES_FILE = Path.home() / ".config" / "hypr" / "conf" / "features.lua"


def run_out(cmd: list[str], timeout: float = 4.0) -> tuple[int, str]:
    try:
        res = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, check=False)
        return res.returncode, res.stdout.strip()
    except Exception:
        return 1, ""


def backup_status() -> dict:
    _, svc_out = run_out([
        "systemctl", "--user", "show", "pc-backup.service",
        "--property=ActiveState,Result,ExecMainExitTimestamp",
    ])
    _, tmr_out = run_out([
        "systemctl", "--user", "show", "pc-backup.timer",
        "--property=ActiveState,NextElapseUSecRealtime",
    ])
    info = {}
    for line in (svc_out + "\n" + tmr_out).splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            info[k.strip()] = v.strip()

    # Keep separate keys where names collide
    svc_map = dict(line.split("=", 1) for line in svc_out.splitlines() if "=" in line)
    tmr_map = dict(line.split("=", 1) for line in tmr_out.splitlines() if "=" in line)

    return {
        "activeState": svc_map.get("ActiveState", "unknown"),
        "result": svc_map.get("Result", "unknown"),
        "lastRun": svc_map.get("ExecMainExitTimestamp", "") or "Unknown",
        "timerActive": tmr_map.get("ActiveState", "unknown") == "active",
        "nextRun": tmr_map.get("NextElapseUSecRealtime", "") or "Not scheduled",
    }


def updates_status() -> dict:
    rc, out = run_out(["checkupdates"], timeout=25.0)
    if rc == 2 or not out:
        return {"count": 0, "packages": []}
    lines = [ln.strip() for ln in out.splitlines() if ln.strip()]
    return {"count": len(lines), "packages": lines[:20]}


def tweaks_status() -> dict:
    feat: dict[str, object] = {}
    if FEATURES_FILE.is_file():
        src = FEATURES_FILE.read_text(encoding="utf-8")
        for m in re.finditer(r'^\s*([a-zA-Z0-9_]+)\s*=\s*([^,\n]+)', src, re.MULTILINE):
            key, raw = m.group(1), m.group(2).split("--", 1)[0].strip()
            if raw == "true":
                feat[key] = True
            elif raw == "false":
                feat[key] = False
            elif raw.startswith('"') and raw.endswith('"'):
                feat[key] = raw.strip('"')

    _, shader = run_out(["hyprshade", "current"], timeout=2.0)
    hdr_enabled = False
    _, mon_json = run_out(["hyprctl", "monitors", "-j"], timeout=2.0)
    if mon_json:
        try:
            for mon in json.loads(mon_json):
                if mon.get("name") == "DP-1":
                    hdr_enabled = mon.get("colorManagementPreset", "srgb") == "hdr"
                    break
        except Exception:
            pass

    return {
        "features": feat,
        "shader": shader.strip(),
        "dp1Hdr": hdr_enabled,
    }


def main() -> None:
    arg = sys.argv[1] if len(sys.argv) > 1 else "--tweaks"
    if arg == "--backup":
        print(json.dumps(backup_status()))
    elif arg == "--updates":
        print(json.dumps(updates_status()))
    else:
        print(json.dumps(tweaks_status()))


if __name__ == "__main__":
    main()
