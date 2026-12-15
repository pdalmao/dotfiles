#!/usr/bin/env bash
# Toggle or revert experimental Hyprland UI/workflow features cleanly.
set -euo pipefail

FEATURES_FILE="$HOME/.config/hypr/conf/features.lua"

cmd="${1:-status}"
val="${2:-toggle}"

python3 - "$FEATURES_FILE" "$cmd" "$val" <<'PY'
import re
import sys

path, cmd, val = sys.argv[1], sys.argv[2].lower(), sys.argv[3].lower()

with open(path, "r", encoding="utf-8") as f:
    text = f.read()

KEYS = {
    "springs": ("spring_animations", "bool", True),
    "spring_animations": ("spring_animations", "bool", True),
    "blur": ("blur_variant", "str", "acrylic"),
    "blur_variant": ("blur_variant", "str", "acrylic"),
    "glow": ("window_glow", "bool", True),
    "window_glow": ("window_glow", "bool", True),
    "wobble": ("window_wobble", "bool", True),
    "window_wobble": ("window_wobble", "bool", True),
    "dim": ("dim_around_popups", "bool", True),
    "dim_around": ("dim_around_popups", "bool", True),
    "dim_around_popups": ("dim_around_popups", "bool", True),
    "launcher": ("launcher", "str", "vicinae"),
    "notifications": ("notifications", "str", "swaync"),
    "notify": ("notifications", "str", "swaync"),
    "recorder": ("recorder", "str", "gsr"),
    "replay": ("recorder", "str", "gsr"),
    "shell": ("shell", "str", "quickshell"),
    "qs": ("shell", "str", "quickshell"),
    "scroll4": ("scrolling_ws4", "bool", True),
    "scrolling_ws4": ("scrolling_ws4", "bool", True),
    "snap": ("floating_snap", "bool", True),
    "floating_snap": ("floating_snap", "bool", True),
}

DEFAULTS_CLASSIC = {
    "spring_animations": "false",
    "blur_variant": '"kawase"',
    "window_glow": "false",
    "window_wobble": "false",
    "dim_around_popups": "false",
    "launcher": '"rofi"',
    "notifications": '"mako"',
    "recorder": '"obs"',
    "shell": '"waybar"',
    "scrolling_ws4": "false",
    "floating_snap": "false",
}

DEFAULTS_ALL_ON = {
    "spring_animations": "true",
    "blur_variant": '"acrylic"',
    "window_glow": "true",
    "window_wobble": "true",
    "dim_around_popups": "true",
    "launcher": '"vicinae"',
    "notifications": '"swaync"',
    "recorder": '"gsr"',
    "shell": '"waybar"',
    "scrolling_ws4": "true",
    "floating_snap": "true",
}


def get_value(key: str) -> str:
    m = re.search(rf"^\s*{re.escape(key)}\s*=\s*([^,\n]+)", text, re.MULTILINE)
    return m.group(1).strip() if m else ""


def set_value(src: str, key: str, new_raw: str) -> str:
    return re.sub(
        rf"^(\s*{re.escape(key)}\s*=\s*)([^,\n]+)",
        lambda m: f"{m.group(1)}{new_raw}",
        src,
        count=1,
        flags=re.MULTILINE,
    )


def print_status(src: str) -> None:
    text_ref = src
    order = [
        ("springs", "spring_animations"),
        ("blur", "blur_variant"),
        ("glow", "window_glow"),
        ("wobble", "window_wobble"),
        ("dim", "dim_around_popups"),
        ("launcher", "launcher"),
        ("notifications", "notifications"),
        ("recorder", "recorder"),
        ("shell", "shell"),
        ("scroll4", "scrolling_ws4"),
        ("snap", "floating_snap"),
    ]
    print("Hyprland feature toggles:")
    for alias, key in order:
        m = re.search(rf"^\s*{re.escape(key)}\s*=\s*([^,\n]+)", text_ref, re.MULTILINE)
        cur = m.group(1).strip() if m else "?"
        print(f"  {alias:10s} ({key:17s}) = {cur}")


if cmd in ("status", "list"):
    print_status(text)
    sys.exit(0)

if cmd in ("revert-all", "classic", "off"):
    for k, v in DEFAULTS_CLASSIC.items():
        text = set_value(text, k, v)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    print("Reverted all experimental features to classic defaults.")
    print_status(text)
    sys.exit(0)

if cmd in ("enable-all", "on"):
    for k, v in DEFAULTS_ALL_ON.items():
        text = set_value(text, k, v)
    with open(path, "w", encoding="utf-8") as f:
        f.write(text)
    print("Enabled all experimental features.")
    print_status(text)
    sys.exit(0)

if cmd not in KEYS:
    print(
        "Usage: hypr-features [status | revert-all | enable-all | "
        "springs|blur|glow|wobble|dim|launcher|notifications|recorder|shell|scroll4|snap [on|off|toggle|acrylic|kawase|vicinae|rofi|swaync|mako|gsr|obs|quickshell|waybar]]",
        file=sys.stderr,
    )
    sys.exit(1)

lua_key, kind, _ = KEYS[cmd]
cur = get_value(lua_key)

if kind == "bool":
    if val in ("on", "true", "1", "yes"):
        new_raw = "true"
    elif val in ("off", "false", "0", "no"):
        new_raw = "false"
    else:
        new_raw = "false" if cur == "true" else "true"
elif lua_key == "blur_variant":
    if val in ("acrylic", "on"):
        new_raw = '"acrylic"'
    elif val in ("kawase", "classic", "off"):
        new_raw = '"kawase"'
    else:
        new_raw = '"kawase"' if cur.strip('"') == "acrylic" else '"acrylic"'
elif lua_key == "launcher":
    if val in ("vicinae", "on"):
        new_raw = '"vicinae"'
    elif val in ("rofi", "classic", "off"):
        new_raw = '"rofi"'
    else:
        new_raw = '"rofi"' if cur.strip('"') == "vicinae" else '"vicinae"'
elif lua_key == "notifications":
    if val in ("swaync", "on"):
        new_raw = '"swaync"'
    elif val in ("mako", "classic", "off"):
        new_raw = '"mako"'
    else:
        new_raw = '"mako"' if cur.strip('"') == "swaync" else '"swaync"'
elif lua_key == "recorder":
    if val in ("gsr", "on"):
        new_raw = '"gsr"'
    elif val in ("obs", "classic", "off"):
        new_raw = '"obs"'
    else:
        new_raw = '"obs"' if cur.strip('"') == "gsr" else '"gsr"'
elif lua_key == "shell":
    if val in ("quickshell", "qs", "on"):
        new_raw = '"quickshell"'
    elif val in ("waybar", "classic", "off"):
        new_raw = '"waybar"'
    else:
        new_raw = '"waybar"' if cur.strip('"') == "quickshell" else '"quickshell"'

text = set_value(text, lua_key, new_raw)
with open(path, "w", encoding="utf-8") as f:
    f.write(text)
print(f"Updated {lua_key} -> {new_raw}")
PY

if [[ "$cmd" != "status" && "$cmd" != "list" ]]; then
    if command -v hyprctl >/dev/null 2>&1; then
        hyprctl reload >/dev/null
    fi
    if [[ "$cmd" == "notifications" || "$cmd" == "notify" || "$cmd" == "revert-all" || "$cmd" == "classic" || "$cmd" == "off" || "$cmd" == "enable-all" || "$cmd" == "on" ]]; then
        if [[ -x "$HOME/.config/hypr/scripts/notify-ctl.sh" ]]; then
            "$HOME/.config/hypr/scripts/notify-ctl.sh" start || true
        fi
    fi
    if [[ "$cmd" == "recorder" || "$cmd" == "replay" || "$cmd" == "revert-all" || "$cmd" == "classic" || "$cmd" == "off" || "$cmd" == "enable-all" || "$cmd" == "on" ]]; then
        if [[ -x "$HOME/.config/hypr/scripts/replay-ctl.sh" ]]; then
            "$HOME/.config/hypr/scripts/replay-ctl.sh" switch || true
        fi
    fi
    if [[ "$cmd" == "shell" || "$cmd" == "qs" || "$cmd" == "revert-all" || "$cmd" == "classic" || "$cmd" == "off" ]]; then
        if [[ -x "$HOME/.config/hypr/scripts/shell-ctl.sh" ]]; then
            "$HOME/.config/hypr/scripts/shell-ctl.sh" start || true
        fi
    fi
fi
