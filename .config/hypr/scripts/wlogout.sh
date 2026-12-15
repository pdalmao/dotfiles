#!/usr/bin/env bash
# -----------------------------------------------------
# Launch wlogout with proportional margins for any aspect ratio / rotation
# -----------------------------------------------------

if pgrep -x quickshell >/dev/null 2>&1; then
    quickshell ipc call shell togglePowerMenu >/dev/null 2>&1 || true
    exit 0
fi

if pgrep -x wlogout >/dev/null; then
    pkill -x wlogout
    exit 0
fi

read -r v_margin h_margin < <(
    hyprctl -j monitors | jq -r '
        .[] | select(.focused == true) |
        (if (.transform % 2 == 1) then (.height / .scale) else (.width / .scale) end) as $w |
        (if (.transform % 2 == 1) then (.width / .scale) else (.height / .scale) end) as $h |
        (if ($w < $h) then (($h - ($w * 0.24)) / 2) else ($h * 0.35) end | floor) as $vm |
        ((if ($w / $h) > 2.0 then ($w * 0.22) elif ($w < $h) then ($w * 0.04) else ($w * 0.12) end) | floor) as $hm |
        "\($vm) \($hm)"
    '
)

wlogout -n -C "$HOME/.config/wlogout/style.css" -l "$HOME/.config/wlogout/layout" -b 5 -T "$v_margin" -B "$v_margin" -L "$h_margin" -R "$h_margin" &
