#!/usr/bin/env bash
# =============================================================================
# Emoji Picker (rofi-emoji) - Cursor-Positioned Compact Grid
# =============================================================================

# Toggle off if rofi is already open
if pgrep -x "rofi" >/dev/null; then
    pkill -x rofi
    exit 0
fi

# Ensure AT-SPI accessibility bus is enabled so apps report text caret coordinates
gdbus call --session \
    --dest org.a11y.Bus \
    --object-path /org/a11y/bus \
    --method org.freedesktop.DBus.Properties.Set \
    org.a11y.Status IsEnabled "<true>" >/dev/null 2>&1 &

# Calculate x-offset and y-offset near the typing cursor (with fallback to mouse cursor)
THEME_POS=$(python3 - <<'PY' 2>/dev/null
import json
import signal
import subprocess
import sys

PICKER_W = 310
PICKER_H = 265

def run_json(cmd):
    out = subprocess.check_output(cmd, timeout=0.2, stderr=subprocess.DEVNULL)
    return json.loads(out.decode("utf-8", errors="ignore"))

def get_atspi_caret(win):
    if not win:
        return None
    win_pid = win.get("pid", -1)
    win_class = (win.get("class") or "").lower()
    win_title = (win.get("title") or "").lower()
    win_x, win_y = win.get("at", [0, 0])
    win_w, win_h = win.get("size", [0, 0])
    if win_w <= 0 or win_h <= 0:
        return None

    def timeout_handler(signum, frame):
        raise TimeoutError()

    signal.signal(signal.SIGALRM, timeout_handler)
    signal.setitimer(signal.ITIMER_REAL, 0.18)
    try:
        import gi
        gi.require_version("Atspi", "2.0")
        from gi.repository import Atspi

        Atspi.set_timeout(120, 120)
        desktop = Atspi.get_desktop(0)
        n_apps = desktop.get_child_count()

        candidates = []
        for i in range(n_apps):
            app = desktop.get_child_at_index(i)
            if not app:
                continue
            try:
                pid = app.get_process_id()
            except Exception:
                pid = -1
            app_name = (app.get_name() or "").lower()
            if pid == win_pid and win_pid > 0:
                candidates.insert(0, app)
            elif win_class and (win_class in app_name or app_name in win_class):
                candidates.append(app)
            elif "zen" in win_class and ("zen" in app_name or "firefox" in app_name):
                candidates.append(app)

        state_set = Atspi.StateSet.new([Atspi.StateType.FOCUSED])
        rule = Atspi.MatchRule.new(
            state_set,
            Atspi.CollectionMatchType.ALL,
            {},
            Atspi.CollectionMatchType.ALL,
            [],
            Atspi.CollectionMatchType.ALL,
            [],
            Atspi.CollectionMatchType.ALL,
            False,
        )

        focused_objs = []
        for app in candidates:
            try:
                coll = app.get_collection_iface()
                if coll:
                    matches = coll.get_matches(rule, Atspi.CollectionSortOrder.CANONICAL, 5, True)
                    if matches:
                        focused_objs.extend(matches)
                        break
            except Exception:
                pass

            # Shallow BFS fallback if Collection interface is unavailable
            queue = [app]
            visited = 0
            while queue and visited < 120:
                node = queue.pop(0)
                visited += 1
                try:
                    ss = node.get_state_set()
                    if ss and ss.contains(Atspi.StateType.FOCUSED):
                        focused_objs.append(node)
                        break
                    count = min(node.get_child_count(), 25)
                    for c_idx in range(count):
                        ch = node.get_child_at_index(c_idx)
                        if ch:
                            queue.append(ch)
                except Exception:
                    continue
            if focused_objs:
                break

        for obj in focused_objs:
            try:
                text_iface = obj.get_text_iface()
                if text_iface:
                    caret = text_iface.get_caret_offset()
                    if caret >= 0:
                        ext = text_iface.get_character_extents(caret, Atspi.CoordType.WINDOW)
                        cx, cy, cw, ch = ext.x, ext.y, ext.width, ext.height
                        if cx <= 0 and cy <= 0 and caret > 0:
                            prev = text_iface.get_character_extents(caret - 1, Atspi.CoordType.WINDOW)
                            if prev.x > 0 or prev.y > 0:
                                cx = prev.x + max(prev.width, 0)
                                cy = prev.y
                                ch = prev.height
                        if cx > 0 or cy > 0:
                            if 0 <= cx <= win_w and 0 <= cy <= win_h:
                                return (win_x + cx, win_y + cy, max(ch, 18))
                            return (cx, cy, max(ch, 18))
            except Exception:
                pass

            try:
                comp = obj.get_component_iface()
                if comp:
                    cext = comp.get_extents(Atspi.CoordType.WINDOW)
                    if cext.width > 0 and cext.height > 0 and cext.width < win_w * 0.95:
                        cx = cext.x + 12
                        cy = cext.y + min(cext.height, 28)
                        if 0 <= cx <= win_w and 0 <= cy <= win_h:
                            return (win_x + cx, win_y + cy, 10)
                        return (cx, cy, 10)
            except Exception:
                pass
    except Exception:
        pass
    finally:
        signal.setitimer(signal.ITIMER_REAL, 0)
    return None

try:
    monitors = run_json(["hyprctl", "monitors", "-j"])
    cursor = run_json(["hyprctl", "cursorpos", "-j"])
    try:
        active_win = run_json(["hyprctl", "activewindow", "-j"])
    except Exception:
        active_win = None

    caret = get_atspi_caret(active_win)
    if caret:
        tx, ty, line_h = caret
    else:
        tx = cursor.get("x", 0)
        ty = cursor.get("y", 0)
        line_h = 16

    target_mon = None
    for m in monitors:
        if m.get("focused"):
            target_mon = m
            break
    if not target_mon and monitors:
        target_mon = monitors[0]

    if target_mon:
        mx = target_mon.get("x", 0)
        my = target_mon.get("y", 0)
        mw = target_mon.get("width", 1920)
        mh = target_mon.get("height", 1080)
        scale = target_mon.get("scale", 1.0) or 1.0
        transform = target_mon.get("transform", 0)
        if transform in (1, 3, 5, 7):
            mw, mh = mh, mw
        lw = int(mw / scale)
        lh = int(mh / scale)

        res = target_mon.get("reserved", [0, 0, 0, 0])
        res_l, res_t, res_r, res_b = (res + [0, 0, 0, 0])[:4]

        ux = mx + res_l
        uy = my + res_t
        uw = lw - res_l - res_r
        uh = lh - res_t - res_b

        rel_x = int(tx - ux)
        rel_y = int(ty - uy + line_h + 6)

        # Flip above the cursor if too close to the bottom edge
        if rel_y + PICKER_H > uh - 10:
            rel_y = int(ty - uy - PICKER_H - 8)

        rel_x = max(10, min(rel_x, uw - PICKER_W - 10))
        rel_y = max(10, min(rel_y, uh - PICKER_H - 10))

        print(f"window {{ location: northwest; anchor: northwest; x-offset: {rel_x}px; y-offset: {rel_y}px; }}")
except Exception:
    pass
PY
)

# Use direct insertion + clipboard copy if wtype is installed; otherwise copy to clipboard
if command -v wtype >/dev/null 2>&1; then
    EMOJI_MODE="insert"
else
    EMOJI_MODE="copy"
fi

if [ -n "$THEME_POS" ]; then
    rofi -modi emoji \
        -show emoji \
        -emoji-mode "$EMOJI_MODE" \
        -emoji-format '{emoji}' \
        -theme-str "$THEME_POS" \
        -replace \
        -i \
        -config ~/.config/rofi/config-emoji.rasi
else
    rofi -modi emoji \
        -show emoji \
        -emoji-mode "$EMOJI_MODE" \
        -emoji-format '{emoji}' \
        -replace \
        -i \
        -config ~/.config/rofi/config-emoji.rasi
fi
