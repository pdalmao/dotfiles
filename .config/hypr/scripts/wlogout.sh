#!/usr/bin/env bash
# -----------------------------------------------------
# Launch wlogout with proportional margins for any aspect ratio / rotation
# -----------------------------------------------------

if pgrep -x wlogout >/dev/null; then
    pkill -x wlogout
    exit 0
fi

read -r v_margin h_margin < <(
    hyprctl -j monitors | jq -r '
        .[] | select(.focused == true) |
        (if (.transform % 2 == 1) then (.height / .scale) else (.width / .scale) end) as $w |
        (if (.transform % 2 == 1) then (.width / .scale) else (.height / .scale) end) as $h |
        (($h * 0.35) | floor) as $vm |
        ((if ($w / $h) > 2.0 then ($w * 0.22) elif ($w / $h) < 1.0 then ($w * 0.05) else ($w * 0.12) end) | floor) as $hm |
        "\($vm) \($hm)"
    '
)

wlogout -C "$HOME/.config/wlogout/style.css" -l "$HOME/.config/wlogout/layout" -b 5 -T "$v_margin" -B "$v_margin" -L "$h_margin" -R "$h_margin" &
