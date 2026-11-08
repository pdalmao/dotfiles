#!/usr/bin/env bash
# =============================================================================
# World of Warcraft / Battle.net Steam Wrapper
# - Launches Battle.net via Proton
# - Waits until Battle.net finishes auto-login (via Battle.net log)
# - Triggers `Battle.net.exe --exec="launch WoWF"` / `--exec="launch WoW"`
#   inside the same Wine container so WoW opens automatically
# - Automatically terminates lingering Agent.exe / Battle.net processes when
#   WoW (or Battle.net) closes so Steam never hangs on "Running".
# =============================================================================

PFX_DRIVE_C="/home/pda/.local/share/Steam/steamapps/compatdata/2788550920/pfx/drive_c"
BNET_LOG_DIR="${PFX_DRIVE_C}/users/steamuser/AppData/Local/Battle.net/Logs"
READY_FLAG="${PFX_DRIVE_C}/bnet-ready.flag"
BAT_FILE="${PFX_DRIVE_C}/launch-wow.bat"

cleanup_bnet_daemons() {
    rm -f "$READY_FLAG" 2>/dev/null || true
    pkill -9 -f "Agent\.exe" 2>/dev/null || true
    pkill -9 -f "BlizzardBrowser\.exe" 2>/dev/null || true
    pkill -9 -f "Battle\.net\.exe" 2>/dev/null || true
    pkill -9 -f "World of Warcraft Launcher\.exe" 2>/dev/null || true
}

rm -f "$READY_FLAG" 2>/dev/null || true

# Write helper batch file inside the Proton prefix so the second Battle.net.exe
# IPC call runs inside the exact same Wine server after login completes.
cat > "$BAT_FILE" << 'EOF'
@echo off
start "" "Z:\run\media\pda\NVME\Games\Battle.Net\World of Warcraft\World of Warcraft Launcher.exe"
:wait_login
C:\windows\system32\ping.exe -n 2 127.0.0.1 >nul
if not exist "C:\bnet-ready.flag" goto wait_login
del "C:\bnet-ready.flag" >nul 2>&1
"C:\Program Files (x86)\Battle.net\Battle.net.exe" --exec="launch WoWF"
C:\windows\system32\ping.exe -n 3 127.0.0.1 >nul
"C:\Program Files (x86)\Battle.net\Battle.net.exe" --exec="launch WoW"
EOF

# Replace the target .exe argument in Steam's %command% with C:\launch-wow.bat
ARGS=("$@")
LAST_IDX=$(( ${#ARGS[@]} - 1 ))
if [ "$LAST_IDX" -ge 0 ]; then
    ARGS[$LAST_IDX]='C:\launch-wow.bat'
fi

START_EPOCH=$(date +%s)

"${ARGS[@]}" &
MAIN_PID=$!

# Background watcher 1: detect when Battle.net finishes login & main window init
(
    for _ in $(seq 1 40); do
        if ! kill -0 "$MAIN_PID" 2>/dev/null; then
            exit 0
        fi
        NEWEST_LOG=$(ls -1t "${BNET_LOG_DIR}"/battle.net-*.log 2>/dev/null | head -n 1)
        if [ -n "$NEWEST_LOG" ]; then
            LOG_MTIME=$(stat -c %Y "$NEWEST_LOG" 2>/dev/null || echo 0)
            if [ "$LOG_MTIME" -ge $(( START_EPOCH - 2 )) ]; then
                if grep -q "Attempting to show main window" "$NEWEST_LOG" 2>/dev/null && \
                   grep -q "Subscription has been activated" "$NEWEST_LOG" 2>/dev/null; then
                    sleep 2
                    touch "$READY_FLAG"
                    exit 0
                fi
            fi
        fi
        sleep 1
    done
    # Fallback if log lines didn't match within 40s
    touch "$READY_FLAG" 2>/dev/null || true
) &
LOGIN_WATCHER_PID=$!

# Background watcher 2: wait for Battle.net or Wow.exe, then clean up Agent.exe on exit
(
    for _ in $(seq 1 45); do
        if pgrep -f "Wow\.exe|Battle\.net\.exe" >/dev/null 2>&1; then
            break
        fi
        sleep 1
    done

    WOW_SEEN=0
    while kill -0 "$MAIN_PID" 2>/dev/null; do
        if pgrep -f "Wow\.exe" >/dev/null 2>&1; then
            WOW_SEEN=1
        elif [ "$WOW_SEEN" -eq 1 ]; then
            sleep 1
            if ! pgrep -f "Wow\.exe" >/dev/null 2>&1; then
                cleanup_bnet_daemons
                break
            fi
        elif ! pgrep -f "Battle\.net\.exe|World of Warcraft Launcher\.exe" >/dev/null 2>&1; then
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
kill "$LOGIN_WATCHER_PID" "$WATCHDOG_PID" 2>/dev/null || true
cleanup_bnet_daemons
