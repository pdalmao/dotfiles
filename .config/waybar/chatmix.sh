#!/usr/bin/env bash
# Waybar ChatMix indicator & software dial controller for Game / Chat sinks.

STEP=5

get_vol() {
    pactl get-sink-volume "$1" 2>/dev/null | grep -oE '[0-9]+%' | head -n1 | tr -d '%'
}

set_vol() {
    pactl set-sink-volume "$1" "${2}%" 2>/dev/null
}

emit_json() {
    local game_vol chat_vol cls
    game_vol=$(get_vol "Game")
    chat_vol=$(get_vol "Chat")

    if [[ -z "$game_vol" || -z "$chat_vol" ]]; then
        printf '{"text": " -- | -- ", "tooltip": "ChatMix: Game/Chat sinks inactive\\nLeft-click: enable via linuxmix • Right-click: pavucontrol", "class": "offline"}\n'
        return
    fi

    if (( game_vol > chat_vol )); then
        cls="game-focus"
    elif (( chat_vol > game_vol )); then
        cls="chat-focus"
    else
        cls="balanced"
    fi

    printf '{"text": " %s%% | %s%% ", "tooltip": "ChatMix Balance\\nGame: %s%% | Chat: %s%%\\nScroll: adjust mix • Left-click: reset 100%% • Right-click: pavucontrol", "class": "%s"}\n' \
        "$game_vol" "$chat_vol" "$game_vol" "$chat_vol" "$cls"
}

game_vol=$(get_vol "Game")
chat_vol=$(get_vol "Chat")

case "${1:-}" in
    --watch)
        while true; do
            emit_json
            pactl subscribe 2>/dev/null | grep --line-buffered -E "Event '(new|change|remove)' on sink " | while IFS= read -r _; do
                emit_json
            done
            sleep 1
        done
        ;;
    game)
        if [[ -n "$game_vol" && -n "$chat_vol" ]]; then
            if (( game_vol < 100 )); then
                new_game=$(( game_vol + STEP ))
                (( new_game > 100 )) && new_game=100
                set_vol "Game" "$new_game"
            else
                new_chat=$(( chat_vol - STEP ))
                (( new_chat < 0 )) && new_chat=0
                set_vol "Chat" "$new_chat"
            fi
        fi
        exit 0
        ;;
    chat)
        if [[ -n "$game_vol" && -n "$chat_vol" ]]; then
            if (( chat_vol < 100 )); then
                new_chat=$(( chat_vol + STEP ))
                (( new_chat > 100 )) && new_chat=100
                set_vol "Chat" "$new_chat"
            else
                new_game=$(( game_vol - STEP ))
                (( new_game < 0 )) && new_game=0
                set_vol "Game" "$new_game"
            fi
        fi
        exit 0
        ;;
    reset)
        if [[ -z "$game_vol" || -z "$chat_vol" ]]; then
            /usr/bin/linuxmixctl -e >/dev/null 2>&1 || true
        else
            set_vol "Game" 100
            set_vol "Chat" 100
        fi
        exit 0
        ;;
    *)
        emit_json
        ;;
esac
