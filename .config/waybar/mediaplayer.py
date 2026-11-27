#!/usr/bin/env python3
"""
Event-driven Waybar MPRIS module with car-stereo marquee scrolling for long track titles.
Uses libplayerctl GObject introspection with zero subprocesses and 0% idle CPU when static.
"""
import html
import json
import signal
import sys
import unicodedata
import gi

gi.require_version("Playerctl", "2.0")
from gi.repository import GLib, Playerctl  # noqa: E402

MAX_WIDTH = 40          # Fixed display width in monospace columns when scrolling
SCROLL_INTERVAL_MS = 180  # ~5.5 columns/sec smooth car-radio scroll speed
HOLD_TICKS = 12         # ~2.2s pause at start of title before each scroll pass
LOOP_SEP = "   •   "    # Separator between end of artist and start of title

PLAYER_ICONS = {
    "spotify": "\uf1bc ",
    "spotifast": "\uf1bc ",
    "firefox": "\udb80\ude39 ",
    "zen": "\udb80\ude39 ",
    "default": "\uf001 ",
}
PAUSED_ICON = "\uf04c "


def char_cols(ch: str) -> int:
    if unicodedata.category(ch) in ("Mn", "Me", "Cf"):
        return 0
    if unicodedata.east_asian_width(ch) in ("W", "F"):
        return 2
    return 1


def str_cols(s: str) -> int:
    return sum(char_cols(ch) for ch in s)


def truncate_cols(s: str, max_cols: int, ellipsis: str = "…") -> str:
    if str_cols(s) <= max_cols:
        return s
    ell_w = str_cols(ellipsis)
    limit = max(0, max_cols - ell_w)
    out = []
    cols = 0
    for ch in s:
        w = char_cols(ch)
        if cols + w > limit:
            break
        out.append(ch)
        cols += w
    return "".join(out) + ellipsis


def slice_circular_window(loop_str: str, total_cols: int, start_col: int, width: int) -> str:
    """Extract an exact `width`-column slice starting at `start_col` from `loop_str`."""
    if total_cols <= 0:
        return ""
    start_col %= total_cols

    # Build character column spans once per call
    doubled = loop_str + loop_str
    out = []
    cur_col = 0
    written_cols = 0

    for ch in doubled:
        w = char_cols(ch)
        if w == 0:
            if written_cols > 0 and written_cols < width:
                out.append(ch)
            continue

        next_col = cur_col + w
        if next_col <= start_col:
            cur_col = next_col
            continue

        # If start_col lands mid-wide-character, pad the split column with a space
        if cur_col < start_col and written_cols == 0:
            out.append(" ")
            written_cols += 1
            cur_col = next_col
            if written_cols >= width:
                break
            continue

        if written_cols + w > width:
            # Wide char would overflow the right edge; pad final column with a space
            out.append(" " * (width - written_cols))
            written_cols = width
            break

        out.append(ch)
        written_cols += w
        cur_col = next_col
        if written_cols >= width:
            break

    if written_cols < width:
        out.append(" " * (width - written_cols))
    return "".join(out)


class MarqueeMediaPlayer:
    def __init__(self) -> None:
        self.manager = Playerctl.PlayerManager()
        self.loop = GLib.MainLoop()

        self.timer_id: int | None = None
        self.scroll_col = 0
        self.hold_remaining = HOLD_TICKS
        self.current_track_key = ""
        self.last_emitted = None

        self.manager.connect("name-appeared", self.on_name_appeared)
        self.manager.connect("player-vanished", self.on_player_vanished)

        for name in self.manager.props.player_names:
            self.init_player(name)

        self.refresh_state(reset_scroll=True)

    def init_player(self, name) -> None:
        try:
            player = Playerctl.Player.new_from_name(name)
            player.connect("playback-status", self.on_player_event)
            player.connect("metadata", self.on_player_event)
            self.manager.manage_player(player)
        except Exception:
            pass

    def on_name_appeared(self, _manager, name) -> None:
        self.init_player(name)
        self.refresh_state(reset_scroll=False)

    def on_player_vanished(self, _manager, _player) -> None:
        self.refresh_state(reset_scroll=True)

    def on_player_event(self, *_args) -> None:
        self.refresh_state(reset_scroll=False)

    def pick_active_player(self):
        players = list(self.manager.props.players)
        if not players:
            return None
        for p in reversed(players):
            if p.props.status == "Playing":
                return p
        for p in reversed(players):
            if p.props.status == "Paused":
                return p
        return None

    def stop_timer(self) -> None:
        if self.timer_id is not None:
            GLib.source_remove(self.timer_id)
            self.timer_id = None

    def ensure_timer(self) -> None:
        if self.timer_id is None:
            self.timer_id = GLib.timeout_add(SCROLL_INTERVAL_MS, self.on_tick)

    def emit(self, payload: dict) -> None:
        encoded = json.dumps(payload, ensure_ascii=False)
        if encoded != self.last_emitted:
            self.last_emitted = encoded
            sys.stdout.write(encoded + "\n")
            sys.stdout.flush()

    def build_track_strings(self, player) -> tuple[str, str, str, str]:
        pname = (player.props.player_name or "").lower()
        status = player.props.status or "Stopped"
        title = (player.get_title() or "").strip()
        artist = (player.get_artist() or "").strip()
        album = (player.get_album() or "").strip()

        try:
            meta = player.props.metadata
            if pname == "spotify" and meta and "mpris:trackid" in meta.keys():
                if ":ad:" in str(meta["mpris:trackid"]):
                    title, artist, album = "Advertisement", "", ""
        except Exception:
            pass

        if title and artist:
            display_raw = f"{title} - {artist}"
        else:
            display_raw = title or artist

        tooltip_lines = [f"{player.props.player_name} ({status})"]
        if display_raw:
            tooltip_lines.append(display_raw)
        if album:
            tooltip_lines.append(f"Album: {album}")
        tooltip = "\n".join(tooltip_lines)

        return pname, status, display_raw, tooltip

    def refresh_state(self, reset_scroll: bool = False) -> None:
        player = self.pick_active_player()
        if player is None:
            self.stop_timer()
            self.current_track_key = ""
            self.emit({"text": "", "tooltip": "", "class": "stopped"})
            return

        pname, status, display_raw, tooltip = self.build_track_strings(player)
        if not display_raw or status not in ("Playing", "Paused"):
            self.stop_timer()
            self.current_track_key = ""
            self.emit({"text": "", "tooltip": "", "class": "stopped"})
            return

        track_key = f"{pname}|{display_raw}"
        if reset_scroll or track_key != self.current_track_key:
            self.current_track_key = track_key
            self.scroll_col = 0
            self.hold_remaining = HOLD_TICKS

        total_text_cols = str_cols(display_raw)
        classes = [status.lower(), pname]

        if status == "Paused":
            self.stop_timer()
            clipped = truncate_cols(display_raw, MAX_WIDTH)
            text = f"{PAUSED_ICON}<i>{html.escape(clipped)}</i>"
            self.emit({"text": text, "tooltip": tooltip, "class": classes})
            return

        icon = PLAYER_ICONS.get(pname, PLAYER_ICONS["default"])
        if total_text_cols <= MAX_WIDTH:
            self.stop_timer()
            text = f"{icon}{html.escape(display_raw)}"
            self.emit({"text": text, "tooltip": tooltip, "class": classes})
            return

        # Playing & longer than MAX_WIDTH -> render current marquee frame and ensure timer is active
        loop_str = display_raw + LOOP_SEP
        loop_cols = str_cols(loop_str)
        window_str = slice_circular_window(loop_str, loop_cols, self.scroll_col, MAX_WIDTH)
        text = f"{icon}{html.escape(window_str)}"
        self.emit({"text": text, "tooltip": tooltip, "class": classes})
        self.ensure_timer()

    def on_tick(self) -> bool:
        player = self.pick_active_player()
        if player is None or player.props.status != "Playing":
            self.timer_id = None
            self.refresh_state(reset_scroll=False)
            return False

        pname, status, display_raw, tooltip = self.build_track_strings(player)
        if not display_raw or str_cols(display_raw) <= MAX_WIDTH:
            self.timer_id = None
            self.refresh_state(reset_scroll=False)
            return False

        loop_str = display_raw + LOOP_SEP
        loop_cols = str_cols(loop_str)

        if self.hold_remaining > 0:
            self.hold_remaining -= 1
        else:
            self.scroll_col = (self.scroll_col + 1) % loop_cols
            if self.scroll_col == 0:
                self.hold_remaining = HOLD_TICKS

        icon = PLAYER_ICONS.get(pname, PLAYER_ICONS["default"])
        window_str = slice_circular_window(loop_str, loop_cols, self.scroll_col, MAX_WIDTH)
        text = f"{icon}{html.escape(window_str)}"
        self.emit({"text": text, "tooltip": tooltip, "class": [status.lower(), pname]})
        return True

    def run(self) -> None:
        self.loop.run()


def main() -> None:
    signal.signal(signal.SIGPIPE, signal.SIG_DFL)
    signal.signal(signal.SIGINT, lambda *_: sys.exit(0))
    signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))
    GLib.io_add_watch(
        sys.stdout.fileno(),
        GLib.IOCondition.HUP | GLib.IOCondition.ERR,
        lambda *_: sys.exit(0),
    )
    app = MarqueeMediaPlayer()
    app.run()


if __name__ == "__main__":
    main()
