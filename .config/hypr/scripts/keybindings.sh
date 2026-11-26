#!/usr/bin/env bash
# -----------------------------------------------------
# Show Keybindings from ~/.config/hypr/conf/keybinding.lua
# -----------------------------------------------------

config_file="$HOME/.config/hypr/conf/keybinding.lua"

keybinds=$(python3 - "$config_file" <<'PY'
import re
import sys

path = sys.argv[1]
entries = []

with open(path, encoding="utf-8") as f:
    lines = f.readlines()

for idx, raw in enumerate(lines):
    line = raw.strip()
    if not line.startswith("hl.bind("):
        continue

    body = line[len("hl.bind("):]
    if body.endswith(")"):
        body = body[:-1]

    # Split key expression from action expression at first comma outside quotes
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

    # Strip trailing bind option tables like `, { locked = true, repeating = true }`
    act = re.sub(r',\s*\{[^{}]*\}\s*$', "", act_expr).strip()

    m_exec = re.match(r'^hl\.dsp\.exec_cmd\("(.*)"\)$', act)
    if m_exec:
        desc = m_exec.group(1)
    elif act.startswith("hl.dsp.exec_cmd("):
        desc = act[len("hl.dsp.exec_cmd("):-1].replace('" .. i', "[1-9]").strip('"')
    elif act.startswith("function("):
        # Look ahead for comment or action hint
        prev_comment = lines[idx - 1].strip() if idx > 0 else ""
        if prev_comment.startswith("--"):
            desc = prev_comment.lstrip("- ").strip()
        elif "animations.enabled" in "".join(lines[idx:idx + 5]):
            desc = "Toggle animations"
        else:
            desc = "Custom Lua action"
    elif act.startswith("hl.dsp."):
        desc = act[len("hl.dsp."):]
    else:
        desc = act

    entries.append(f"{key}\r{desc}")

print("\n".join(entries))
PY
)

sleep 0.2
rofi -dmenu -i -eh 2 -replace -p "Keybinds" -config "$HOME/.config/rofi/config-compact.rasi" <<<"$keybinds"
