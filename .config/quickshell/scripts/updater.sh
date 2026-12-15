#!/usr/bin/env bash
set -uo pipefail

if [[ "${1:-}" == "--run" ]]; then
    CYAN='\033[1;36m'
    GREEN='\033[1;32m'
    RED='\033[1;31m'
    RESET='\033[0m'

    printf '%b::%b Updating system packages (Paru / Pacman / AUR)...\n' "$CYAN" "$RESET"
    if command -v paru >/dev/null 2>&1; then
        paru -Syu --skipreview
        rc=$?
    else
        sudo pacman -Syu
        rc=$?
    fi

    if [[ $rc -eq 0 ]] && command -v flatpak >/dev/null 2>&1; then
        printf '\n%b::%b Updating Flatpak applications & runtimes...\n' "$CYAN" "$RESET"
        flatpak update -y
        rc=$?
    fi

    quickshell ipc call shell refreshUpdates >/dev/null 2>&1 || true

    printf '\n'
    if [[ $rc -eq 0 ]]; then
        printf '%b✔%b All packages and repositories are fully up to date.\n' "$GREEN" "$RESET"
    else
        printf '%b✖%b Update exited with status %d.\n' "$RED" "$RESET" "$rc"
    fi

    printf '\nPress any key to close… '
    read -r -n 1 -s _
    printf '\n'
    exit "$rc"
fi

existing_addr="$(hyprctl clients -j 2>/dev/null | jq -r '.[] | select(.class == "quickshell-updater") | .address' | head -n 1 || true)"
if [[ -n "$existing_addr" && "$existing_addr" != "null" ]]; then
    hyprctl dispatch "hl.dsp.focus({ window = \"address:${existing_addr}\" })" >/dev/null 2>&1 || true
    exit 0
fi

exec kitty \
    --class quickshell-updater \
    --title "System Update" \
    -o background_opacity=0.72 \
    -o window_padding_width=14 \
    -o confirm_os_window_close=0 \
    -e "$0" --run
