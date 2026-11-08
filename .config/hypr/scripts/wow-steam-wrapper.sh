#!/usr/bin/env bash
# =============================================================================
# World of Warcraft / Battle.net Steam Wrapper
# - Passes --exec="launch WoW" to auto-launch WoW after Battle.net logs in
# - Automatically terminates lingering Agent.exe / Battle.net processes when
#   WoW (or Battle.net) closes so Steam never hangs on "Running".
# =============================================================================

cleanup_bnet_daemons() {
    pkill -9 -f "Agent\.exe" 2>/dev/null || true
    pkill -9 -f "BlizzardBrowser\.exe" 2>/dev/null || true
    pkill -9 -f "Battle\.net\.exe" 2>/dev/null || true
    pkill -9 -f "World of Warcraft Launcher\.exe" 2>/dev/null || true
}

# Launch the Proton command passed by Steam with --exec="launch WoW"
"$@" --exec="launch WoW" &
MAIN_PID=$!

# Background watchdog: wait for Battle.net or Wow.exe, then clean up Agent.exe on exit
(
    # Wait up to 45s for either Battle.net.exe or Wow.exe to appear
    for _ in $(seq 1 45); do
        if pgrep -f "Wow\.exe|Battle\.net\.exe" >/dev/null 2>&1; then
            break
        fi
        sleep 1
    done

    # Once running, monitor until neither Wow.exe nor Battle.net.exe is active
    WOW_SEEN=0
    while kill -0 "$MAIN_PID" 2>/dev/null; do
        if pgrep -f "Wow\.exe" >/dev/null 2>&1; then
            WOW_SEEN=1
        elif [ "$WOW_SEEN" -eq 1 ]; then
            # Wow.exe was running and has now closed -> kill lingering Battle.net / Agent.exe immediately
            sleep 1
            if ! pgrep -f "Wow\.exe" >/dev/null 2>&1; then
                cleanup_bnet_daemons
                break
            fi
        elif ! pgrep -f "Battle\.net\.exe|World of Warcraft Launcher\.exe" >/dev/null 2>&1; then
            # Battle.net was closed without launching Wow.exe -> wait 3s to be sure Wow isn't starting, then clean up
            sleep 3
            if ! pgrep -f "Wow\.exe|Battle\.net\.exe" >/dev/null 2>&1; then
                cleanup_bnet_daemons
                break
            fi
        fi
        sleep 2
    done
) &
WATCHDOG_PID=$!

wait "$MAIN_PID" 2>/dev/null || true
kill "$WATCHDOG_PID" 2>/dev/null || true
cleanup_bnet_daemons
