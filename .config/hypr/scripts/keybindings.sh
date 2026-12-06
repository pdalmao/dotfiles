#!/usr/bin/env bash
# -----------------------------------------------------
# Live Keybindings Command Palette (Hyprland Lua)
# Displays active binds from ~/.config/hypr/conf/keybinding.lua & hyprctl binds -j,
# and executes the selected action on Enter.
# -----------------------------------------------------

config_file="$HOME/.config/hypr/conf/keybinding.lua"
features_file="$HOME/.config/hypr/conf/features.lua"

python3 - "$config_file" "$features_file" <<'PY'
import json
import os
import re
import subprocess
import sys

kb_path, feat_path = sys.argv[1], sys.argv[2]

with open(kb_path, encoding="utf-8") as f:
    lines = f.readlines()

features = {"launcher": "vicinae"}
if os.path.exists(feat_path):
    ft = open(feat_path, encoding="utf-8").read()
    m = re.search(r'launcher\s*=\s*"([^"]+)"', ft)
    if m:
        features["launcher"] = m.group(1)

launcher_cmd = (
    "hyprctl eval '_G.set_vicinae_mode(\"launcher\")' >/dev/null 2>&1; command -v vicinae >/dev/null 2>&1 && vicinae toggle || (pkill rofi || rofi -show drun -replace -i)"
    if features["launcher"] == "vicinae"
    else "pkill rofi || rofi -show drun -replace -i"
)
clipboard_cmd = (
    "hyprctl eval '_G.set_vicinae_mode(\"clipboard\")' >/dev/null 2>&1; command -v vicinae >/dev/null 2>&1 && vicinae cmd launch clipboard:history || ~/.config/hypr/scripts/cliphist.sh"
    if features["launcher"] == "vicinae"
    else "~/.config/hypr/scripts/cliphist.sh"
)
emoji_cmd = (
    "hyprctl eval '_G.set_vicinae_mode(\"emoji\")' >/dev/null 2>&1; command -v vicinae >/dev/null 2>&1 && vicinae cmd launch core:search-emojis || ~/.config/hypr/scripts/emoji.sh"
    if features["launcher"] == "vicinae"
    else "~/.config/hypr/scripts/emoji.sh"
)

live_keys = set()
try:
    binds = json.loads(subprocess.check_output(["hyprctl", "binds", "-j"], text=True, timeout=1.5))
    mod_bits = [(64, "SUPER"), (4, "CTRL"), (8, "ALT"), (1, "SHIFT")]
    for b in binds:
        mods = [name for bit, name in mod_bits if b.get("modmask", 0) & bit]
        k = b.get("key") or f"code:{b.get('keycode', 0)}"
        live_keys.add("+".join([*mods, k]).upper())
except Exception:
    pass

entries = []
for idx, raw in enumerate(lines):
    line = raw.strip()
    if not line.startswith("hl.bind("):
        continue

    body = line[len("hl.bind("):]
    if body.endswith(")"):
        body = body[:-1]

    in_str = False
    split_pos = -1
    for pos, ch in enumerate(body):
        if ch == '"' and (pos == 0 or body[pos - 1] != "\\"):
            in_str = not in_str
        elif ch == "," and not in_str:
            split_pos = pos
            break
    if split_pos == -1:
        continue

    key_expr = body[:split_pos].strip()
    act_expr = body[split_pos + 1:].strip()

    key = key_expr.replace("mainMod", '"SUPER"')
    key = re.sub(r'"\s*\.\.\s*"', "", key)
    key = re.sub(r'"\s*\.\.\s*i', "[1-9]", key)
    key = key.strip('"')

    act = re.sub(r',\s*\{[^{}]*\}\s*$', "", act_expr).strip()

    # Resolve run payload for Rofi command-palette execution
    run_kind = ""
    run_payload = ""
    m_exec = re.match(r'^hl\.dsp\.exec_cmd\((.*)\)$', act)
    if m_exec:
        inner = m_exec.group(1).strip()
        if inner == "launcher_cmd":
            desc = "App Launcher (" + features["launcher"] + ")"
            run_kind, run_payload = "sh", launcher_cmd
        elif inner == "clipboard_cmd":
            desc = "Clipboard History (" + features["launcher"] + ")"
            run_kind, run_payload = "sh", clipboard_cmd
        elif '" .. i' in inner:
            cmd_tmpl = inner.replace('" .. i', "1").strip('"')
            desc = inner.replace('" .. i', "[1-9]").strip('"')
            run_kind, run_payload = "sh", cmd_tmpl
        else:
            cmd = inner.strip('"')
            desc = cmd
            run_kind, run_payload = "sh", cmd
    elif act.startswith("function("):
        prev_comment = lines[idx - 1].strip() if idx > 0 else ""
        if prev_comment.startswith("--"):
            desc = prev_comment.lstrip("- ").strip()
        elif "animations.enabled" in "".join(lines[idx:idx + 5]):
            desc = "Toggle animations"
            run_kind, run_payload = "eval", 'hl.config({ animations = { enabled = not hl.get_config("animations.enabled") } })'
        else:
            desc = "Custom Lua action"
        if "Little Zen" in desc:
            run_kind, run_payload = "eval", 'hl.dispatch(hl.dsp.send_shortcut({ mods = "ALT", key = "l", window = "class:^(zen)$" }))'
        elif "Game Mode" in desc:
            run_kind, run_payload = "eval", 'local a = hl.get_config("animations.enabled"); _G.hypr_manual_gamemode = a; _G.set_gamemode(a); hl.exec_cmd("~/.config/hypr/scripts/notify-ctl.sh " .. (a and "dnd-on" or "dnd-off"))'
        elif "App Launcher" in desc:
            run_kind, run_payload = "sh", launcher_cmd
        elif "Clipboard History" in desc:
            run_kind, run_payload = "sh", clipboard_cmd
        elif "Emoji Picker" in desc:
            run_kind, run_payload = "sh", emoji_cmd
    elif act.startswith("hl.dsp."):
        desc = act[len("hl.dsp."):]
        if ".. i" not in act:
            run_kind, run_payload = "eval", f"hl.dispatch({act})"
    else:
        desc = act

    live_tag = "" if not live_keys or "[1-9]" in key or "mouse" in key.lower() or key.replace(" ", "").upper() in live_keys else " [inactive]"
    entries.append((f"{key}{live_tag}\r{desc}", f"{run_kind}\t{run_payload}"))

# Launch Rofi and execute the selected binding if runnable
rofi_input = "\n".join(label for label, _ in entries)
proc = subprocess.run(
    ["rofi", "-dmenu", "-i", "-eh", "2", "-format", "i", "-replace", "-p", "Command Palette", "-config", os.path.expanduser("~/.config/rofi/config-compact.rasi")],
    input=rofi_input,
    text=True,
    capture_output=True,
)
if proc.returncode != 0 or not proc.stdout.strip():
    sys.exit(0)

choice_idx = int(proc.stdout.strip())
run_kind, run_payload = entries[choice_idx][1].split("\t", 1)
if run_kind == "sh" and run_payload:
    subprocess.Popen(["setsid", "-f", "bash", "-lc", run_payload], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
elif run_kind == "eval" and run_payload:
    subprocess.run(["hyprctl", "eval", run_payload], capture_output=True)
PY
