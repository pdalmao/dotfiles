#!/usr/bin/env python3
"""
Event-driven Waybar MPRIS module with car-stereo marquee scrolling for long track titles.
Uses libplayerctl GObject introspection with zero subprocesses and 0% idle CPU when static.
"""
import html
import json
import signal
import subprocess
import sys
import time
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
    "firefox": "\U000f0239 ",
    "zen": "\U000f0239 ",
    "default": "\uf001 ",
}
PAUSED_ICON = "\uf04c "
BROWSER_PLAYERS = {"firefox", "zen", "chromium", "chrome", "brave", "vivaldi", "opera", "edge"}


def browser_has_audible_stream(pname: str) -> bool:
    """Return True if PipeWire has an uncorked, unmuted sink-input for this browser."""
    try:
        out = subprocess.check_output(
            ["pactl", "-f", "json", "list", "sink-inputs"],
            text=True,
            stderr=subprocess.DEVNULL,
            timeout=0.5,
        )
        inputs = json.loads(out)
    except Exception:
        return True

    targets = {pname.lower()}
    if pname.lower() in ("firefox", "zen"):
        targets.update(("firefox", "zen"))

    for inp in inputs:
        if inp.get("corked", True) or inp.get("mute", False):
            continue
        props = inp.get("properties") or {}
        app_name = str(props.get("application.name") or "").lower()
        proc_bin = str(props.get("application.process.binary") or "").lower()
        if any(t in app_name or t == proc_bin for t in targets):
            return True
    return False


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
        self.last_activity: dict[str, float] = {}
        self.browser_audible: dict[str, bool] = {}
        self.last_audible_track: dict[str, tuple[str, str]] = {}
        self.probe_timers: dict[str, list[int]] = {}

        self.manager.connect("name-appeared", self.on_name_appeared)
        self.manager.connect("player-vanished", self.on_player_vanished)

        for name in self.manager.props.player_names:
            self.init_player(name)

        self.refresh_state(reset_scroll=True)

    @staticmethod
    def _player_key(player) -> str:
        try:
            inst = getattr(player.props, "player_instance", None)
            if inst:
                return str(inst)
            pname = getattr(player.props, "player_name", None)
            if pname:
                return str(pname)
        except Exception:
            pass
        return str(id(player))

    def _cancel_probes(self, key: str) -> None:
        for tid in self.probe_timers.pop(key, []):
            try:
                GLib.source_remove(tid)
            except Exception:
                pass

    def _schedule_audio_probes(self, player, key: str, pname: str) -> None:
        self._cancel_probes(key)
        timers: list[int] = []
        for delay_ms in (200, 600):
            tid = GLib.timeout_add(delay_ms, self._on_audio_probe, player, key, pname)
            timers.append(tid)
        self.probe_timers[key] = timers

    def _on_audio_probe(self, player, key: str, pname: str) -> bool:
        try:
            if player not in list(self.manager.props.players) or player.props.status != "Playing":
                return False
            if browser_has_audible_stream(pname):
                self._cancel_probes(key)
                self.browser_audible[key] = True
                self.last_activity[key] = time.monotonic()
                self._cache_browser_track(player, key, "Playing")
                self.refresh_state(reset_scroll=False)
        except Exception:
            pass
        return False

    def _cache_browser_track(self, player, key: str, status_label: str) -> None:
        _, _, display_raw, tooltip = self.build_track_strings(player, status_override=status_label, use_cache=False)
        if display_raw:
            self.last_audible_track[key] = (display_raw, tooltip)

    def init_player(self, name) -> None:
        try:
            player = Playerctl.Player.new_from_name(name)
            player.connect("playback-status", self.on_status_event)
            player.connect("metadata", self.on_metadata_event)
            self.manager.manage_player(player)
            key = self._player_key(player)
            pname = (player.props.player_name or "").lower()
            if pname in BROWSER_PLAYERS:
                if player.props.status == "Playing":
                    audible = browser_has_audible_stream(pname)
                    self.browser_audible[key] = audible
                    if audible:
                        self.last_activity[key] = time.monotonic()
                        self._cache_browser_track(player, key, "Playing")
                    else:
                        self._schedule_audio_probes(player, key, pname)
                elif player.props.status == "Paused":
                    self.browser_audible[key] = False
                    self._cache_browser_track(player, key, "Paused")
            elif player.props.status == "Playing":
                self.last_activity[key] = time.monotonic()
        except Exception:
            pass

    def on_name_appeared(self, _manager, name) -> None:
        self.init_player(name)
        self.refresh_state(reset_scroll=False)

    def on_player_vanished(self, _manager, player) -> None:
        key = self._player_key(player)
        self._cancel_probes(key)
        self.last_activity.pop(key, None)
        self.browser_audible.pop(key, None)
        self.last_audible_track.pop(key, None)
        self.refresh_state(reset_scroll=True)

    def on_status_event(self, player, *_args) -> None:
        key = self._player_key(player)
        pname = (player.props.player_name or "").lower()
        status = player.props.status or "Stopped"

        if pname in BROWSER_PLAYERS:
            self._cancel_probes(key)
            if status == "Playing":
                if browser_has_audible_stream(pname):
                    self.browser_audible[key] = True
                    self.last_activity[key] = time.monotonic()
                    self._cache_browser_track(player, key, "Playing")
                else:
                    self.browser_audible[key] = False
                    self._schedule_audio_probes(player, key, pname)
            else:
                was_audible = self.browser_audible.pop(key, False)
                if was_audible:
                    self.last_activity[key] = time.monotonic()
                    self._cache_browser_track(player, key, "Paused")
        else:
            self.last_activity[key] = time.monotonic()

        self.refresh_state(reset_scroll=False)

    def on_metadata_event(self, player, *_args) -> None:
        key = self._player_key(player)
        pname = (player.props.player_name or "").lower()
        status = player.props.status or "Stopped"

        if pname in BROWSER_PLAYERS:
            if status == "Playing":
                if self.browser_audible.get(key, False) or browser_has_audible_stream(pname):
                    self.browser_audible[key] = True
                    self.last_activity[key] = time.monotonic()
                    self._cache_browser_track(player, key, "Playing")
        elif status == "Playing":
            self.last_activity[key] = time.monotonic()

        self.refresh_state(reset_scroll=False)

    def effective_status(self, player) -> str:
        raw = player.props.status or "Stopped"
        pname = (player.props.player_name or "").lower()
        if pname not in BROWSER_PLAYERS:
            return raw
        key = self._player_key(player)
        if raw == "Playing":
            if self.browser_audible.get(key, False):
                return "Playing"
            return "Paused" if key in self.last_audible_track else "Stopped"
        if raw == "Paused":
            return "Paused"
        return raw

    def _player_rank(self, player) -> tuple[float, int]:
        pname = (player.props.player_name or "").lower()
        prefer_music = 1 if pname in ("spotifast", "spotify") else 0
        return (self.last_activity.get(self._player_key(player), 0.0), prefer_music)

    def pick_active_player(self):
        players = list(self.manager.props.players)
        if not players:
            return None
        playing = [p for p in players if self.effective_status(p) == "Playing"]
        if playing:
            return max(playing, key=self._player_rank)
        paused = [p for p in players if self.effective_status(p) == "Paused"]
        if paused:
            return max(paused, key=self._player_rank)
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

    def build_track_strings(
        self, player, status_override: str | None = None, use_cache: bool = True
    ) -> tuple[str, str, str, str]:
        pname = (player.props.player_name or "").lower()
        key = self._player_key(player)
        status = status_override if status_override is not None else self.effective_status(player)

        if use_cache and pname in BROWSER_PLAYERS and status == "Paused" and not self.browser_audible.get(key, False):
            cached = self.last_audible_track.get(key)
            if cached:
                cached_raw, cached_tip = cached
                tip_lines = cached_tip.split("\n")
                if tip_lines:
                    tip_lines[0] = f"{player.props.player_name} (Paused)"
                return pname, status, cached_raw, "\n".join(tip_lines)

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
            self.emit({"text": "", "tooltip": "", "class": "stopped", "alt": "", "player": ""})
            return

        p_id = self._player_key(player)
        pname, status, display_raw, tooltip = self.build_track_strings(player)
        if not display_raw or status not in ("Playing", "Paused"):
            self.stop_timer()
            self.current_track_key = ""
            self.emit({"text": "", "tooltip": "", "class": "stopped", "alt": "", "player": ""})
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
            self.emit({"text": text, "tooltip": tooltip, "class": classes, "alt": pname, "player": p_id})
            return

        icon = PLAYER_ICONS.get(pname, PLAYER_ICONS["default"])
        if total_text_cols <= MAX_WIDTH:
            self.stop_timer()
            text = f"{icon}{html.escape(display_raw)}"
            self.emit({"text": text, "tooltip": tooltip, "class": classes, "alt": pname, "player": p_id})
            return

        # Playing & longer than MAX_WIDTH -> render current marquee frame and ensure timer is active
        loop_str = display_raw + LOOP_SEP
        loop_cols = str_cols(loop_str)
        window_str = slice_circular_window(loop_str, loop_cols, self.scroll_col, MAX_WIDTH)
        text = f"{icon}{html.escape(window_str)}"
        self.emit({"text": text, "tooltip": tooltip, "class": classes, "alt": pname, "player": p_id})
        self.ensure_timer()

    def on_tick(self) -> bool:
        player = self.pick_active_player()
        if player is None or self.effective_status(player) != "Playing":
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
        self.emit({"text": text, "tooltip": tooltip, "class": [status.lower(), pname], "alt": pname, "player": self._player_key(player)})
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
