#!/usr/bin/env python3
"""Floating GTK3 + gtk-layer-shell volume slider popup for Waybar (0-100%, step 5%)."""

from __future__ import annotations

import atexit
import os
import re
import signal
import subprocess
import sys
import tomllib
from pathlib import Path

import gi

gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
gi.require_version("GtkLayerShell", "0.1")

from gi.repository import Gdk, GLib, Gtk, GtkLayerShell  # noqa: E402

# Positioning relative to the top-right screen edge (adjust RIGHT_MARGIN if
# modules are added/removed to the right of the volume pill in Waybar).
TOP_MARGIN = 30  # 35px bar height + 6px gap
RIGHT_MARGIN = 44  # Leaves room for the power button pill + 4px spacing + 8px right margin

MIN_VOLUME = 0
MAX_VOLUME = 100
VOLUME_STEP = 5

SINK = "@DEFAULT_AUDIO_SINK@"
SYNC_INTERVAL_MS = 400
FOCUS_OUT_CLOSE_DELAY_MS = 120

ICON_VOL_MUTE = "\U000F075F"  # 󰝟
ICON_VOL_LOW = "\U000F057F"  # 󰕿
ICON_VOL_MED = "\U000F0580"  # 󰖀
ICON_VOL_HIGH = "\U000F057E"  # 󰕾

DEFAULT_PALETTE = {
    "bg_base": "#1C1611",
    "bg_elevated": "#2E241C",
    "bg_muted": "#3B2E24",
    "fg_primary": "#F2E5C6",
    "fg_secondary": "#C7B698",
    "fg_icon": "#E6D3B3",
    "orange_strong": "#E86A17",
    "orange_fill": "#E07D28",
    "orange_soft": "#F09B4E",
    "red": "#C94A38",
}

VOLUME_RE = re.compile(r"Volume:\s*([0-9]*\.?[0-9]+)")


def pid_file_path() -> Path:
    runtime_dir = os.environ.get("XDG_RUNTIME_DIR")
    if runtime_dir:
        return Path(runtime_dir) / "waybar-volume-popup.pid"
    return Path(f"/tmp/waybar-volume-popup-{os.getuid()}.pid")


def is_our_process(pid: int) -> bool:
    cmdline_path = Path(f"/proc/{pid}/cmdline")
    try:
        cmdline = cmdline_path.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        return False
    return "volume-popup.py" in cmdline


def toggle_existing_instance(pid_path: Path) -> bool:
    """If an instance is already running, terminate it and return True."""
    if not pid_path.exists():
        return False

    try:
        old_pid = int(pid_path.read_text(encoding="utf-8").strip())
    except (OSError, ValueError):
        pid_path.unlink(missing_ok=True)
        return False

    if old_pid != os.getpid() and is_our_process(old_pid):
        try:
            os.kill(old_pid, signal.SIGTERM)
            return True
        except ProcessLookupError:
            pass
        except PermissionError:
            pass

    pid_path.unlink(missing_ok=True)
    return False


def hex_to_rgba_css(hex_color: str, alpha: float) -> str:
    value = hex_color.lstrip("#")
    if len(value) != 6:
        return hex_color
    r, g, b = (int(value[i : i + 2], 16) for i in (0, 2, 4))
    return f"rgba({r}, {g}, {b}, {alpha:.2f})"


def load_palette() -> dict[str, str]:
    palette = dict(DEFAULT_PALETTE)
    palette_path = Path(__file__).resolve().parents[2] / "theme" / "palette.toml"
    if not palette_path.is_file():
        return palette

    try:
        data = tomllib.loads(palette_path.read_text(encoding="utf-8"))
        bg = data.get("bg", {})
        fg = data.get("fg", {})
        orange = data.get("orange", {})
        accents = data.get("accents", {})

        palette["bg_base"] = bg.get("base", palette["bg_base"])
        palette["bg_elevated"] = bg.get("elevated", palette["bg_elevated"])
        palette["bg_muted"] = bg.get("muted", palette["bg_muted"])
        palette["fg_primary"] = fg.get("primary", palette["fg_primary"])
        palette["fg_secondary"] = fg.get("secondary", palette["fg_secondary"])
        palette["fg_icon"] = fg.get("icon", palette["fg_icon"])
        palette["orange_strong"] = orange.get("strong", palette["orange_strong"])
        palette["orange_fill"] = orange.get("fill", palette["orange_fill"])
        palette["orange_soft"] = orange.get("soft", palette["orange_soft"])
        palette["red"] = accents.get("red", palette["red"])
    except (OSError, tomllib.TOMLDecodeError):
        pass

    return palette


def snap_volume(value: float) -> int:
    snapped = int(round(value / VOLUME_STEP) * VOLUME_STEP)
    return max(MIN_VOLUME, min(MAX_VOLUME, snapped))


def get_sink_state() -> tuple[int, bool] | None:
    try:
        result = subprocess.run(
            ["wpctl", "get-volume", SINK],
            capture_output=True,
            text=True,
            check=True,
            timeout=2,
        )
    except (OSError, subprocess.SubprocessError):
        return None

    match = VOLUME_RE.search(result.stdout)
    if not match:
        return None

    pct = int(round(float(match.group(1)) * 100))
    pct = max(MIN_VOLUME, min(MAX_VOLUME, pct))
    muted = "[MUTED]" in result.stdout
    return pct, muted


def set_sink_volume(pct: int) -> None:
    pct = max(MIN_VOLUME, min(MAX_VOLUME, pct))
    try:
        subprocess.run(
            ["wpctl", "set-volume", "-l", "1.0", SINK, f"{pct}%"],
            check=False,
            timeout=2,
        )
    except (OSError, subprocess.SubprocessError):
        pass


def toggle_sink_mute() -> None:
    try:
        subprocess.run(
            ["wpctl", "set-mute", SINK, "toggle"],
            check=False,
            timeout=2,
        )
    except (OSError, subprocess.SubprocessError):
        pass


def volume_icon(pct: int, muted: bool) -> str:
    if muted or pct == 0:
        return ICON_VOL_MUTE
    if pct <= 33:
        return ICON_VOL_LOW
    if pct <= 66:
        return ICON_VOL_MED
    return ICON_VOL_HIGH


def build_css(p: dict[str, str]) -> str:
    bg_elevated_95 = hex_to_rgba_css(p["bg_elevated"], 0.95)
    return f"""
window#volume-popup {{
    background-color: transparent;
}}

box#popup-card {{
    background-color: {bg_elevated_95};
    border: 1px solid {p["bg_muted"]};
    border-radius: 5px;
    padding: 8px 12px;
}}

button#mute-button {{
    all: unset;
    min-width: 22px;
    color: {p["fg_icon"]};
    font-family: "GeistMono Nerd Font Propo", "GeistMono Nerd Font", monospace;
    font-size: 14px;
    padding: 2px 4px;
    border-radius: 4px;
}}

button#mute-button:hover {{
    color: {p["orange_soft"]};
}}

button#mute-button.muted {{
    color: {p["red"]};
}}

scale#volume-scale {{
    min-width: 150px;
    padding: 6px 0;
}}

scale#volume-scale trough {{
    min-height: 6px;
    border-radius: 999px;
    background-color: {p["bg_muted"]};
    border: none;
}}

scale#volume-scale highlight {{
    min-height: 6px;
    border-radius: 999px;
    background-color: {p["orange_fill"]};
    border: none;
}}

scale#volume-scale.muted highlight {{
    background-color: {p["fg_secondary"]};
}}

scale#volume-scale slider {{
    min-width: 14px;
    min-height: 14px;
    margin: -4px 0;
    border-radius: 999px;
    background-color: {p["orange_strong"]};
    border: 2px solid {p["bg_base"]};
    box-shadow: none;
}}

scale#volume-scale slider:hover {{
    background-color: {p["orange_soft"]};
}}

scale#volume-scale.muted slider {{
    background-color: {p["fg_secondary"]};
}}

label#volume-percent {{
    min-width: 38px;
    color: {p["fg_primary"]};
    font-family: "GeistMono Nerd Font", monospace;
    font-size: 12px;
    font-weight: bold;
}}

label#volume-percent.muted {{
    color: {p["fg_secondary"]};
}}
"""


class VolumePopup(Gtk.Window):
    def __init__(self) -> None:
        super().__init__(type=Gtk.WindowType.TOPLEVEL)
        self.set_name("volume-popup")
        self.set_decorated(False)
        self.set_resizable(False)
        self.set_skip_taskbar_hint(True)
        self.set_skip_pager_hint(True)
        self.set_app_paintable(True)

        screen = self.get_screen()
        visual = screen.get_rgba_visual()
        if visual and screen.is_composited():
            self.set_visual(visual)

        GtkLayerShell.init_for_window(self)
        GtkLayerShell.set_namespace(self, "waybar-volume-popup")
        GtkLayerShell.set_layer(self, GtkLayerShell.Layer.OVERLAY)
        GtkLayerShell.set_anchor(self, GtkLayerShell.Edge.TOP, True)
        GtkLayerShell.set_anchor(self, GtkLayerShell.Edge.RIGHT, True)
        GtkLayerShell.set_margin(self, GtkLayerShell.Edge.TOP, TOP_MARGIN)
        GtkLayerShell.set_margin(self, GtkLayerShell.Edge.RIGHT, RIGHT_MARGIN)
        GtkLayerShell.set_keyboard_mode(self, GtkLayerShell.KeyboardMode.ON_DEMAND)

        self._updating = False
        self._dragging = False
        self._close_timer_id: int | None = None
        self._last_sent_volume: int | None = None

        state = get_sink_state()
        self._volume = state[0] if state else 0
        self._muted = state[1] if state else False

        card = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        card.set_name("popup-card")
        self.add(card)

        self._mute_btn = Gtk.Button()
        self._mute_btn.set_name("mute-button")
        self._mute_btn.set_can_focus(False)
        self._mute_btn.connect("clicked", self._on_mute_clicked)
        card.pack_start(self._mute_btn, False, False, 0)

        self._adj = Gtk.Adjustment(
            value=snap_volume(self._volume),
            lower=MIN_VOLUME,
            upper=MAX_VOLUME,
            step_increment=VOLUME_STEP,
            page_increment=VOLUME_STEP * 2,
            page_size=0,
        )
        self._scale = Gtk.Scale(orientation=Gtk.Orientation.HORIZONTAL, adjustment=self._adj)
        self._scale.set_name("volume-scale")
        self._scale.set_draw_value(False)
        self._scale.set_digits(0)
        self._scale.set_round_digits(0)
        self._scale.set_restrict_to_fill_level(False)
        self._scale.add_events(
            Gdk.EventMask.BUTTON_PRESS_MASK
            | Gdk.EventMask.BUTTON_RELEASE_MASK
            | Gdk.EventMask.SCROLL_MASK
        )
        self._scale.connect("value-changed", self._on_scale_value_changed)
        self._scale.connect("button-press-event", self._on_drag_start)
        self._scale.connect("button-release-event", self._on_drag_end)
        self._scale.connect("scroll-event", self._on_scroll)
        card.pack_start(self._scale, True, True, 0)

        self._pct_label = Gtk.Label()
        self._pct_label.set_name("volume-percent")
        self._pct_label.set_xalign(1.0)
        card.pack_start(self._pct_label, False, False, 0)

        self.add_events(Gdk.EventMask.SCROLL_MASK | Gdk.EventMask.KEY_PRESS_MASK)
        self.connect("scroll-event", self._on_scroll)
        self.connect("key-press-event", self._on_key_press)
        self.connect("focus-in-event", self._on_focus_in)
        self.connect("focus-out-event", self._on_focus_out)
        self.connect("destroy", Gtk.main_quit)

        self._apply_visual_state()
        self._sync_timer_id = GLib.timeout_add(SYNC_INTERVAL_MS, self._sync_from_system)

    def _apply_visual_state(self) -> None:
        self._mute_btn.set_label(volume_icon(self._volume, self._muted))
        self._pct_label.set_text(f"{self._volume}%")

        for widget in (self._mute_btn, self._scale, self._pct_label):
            ctx = widget.get_style_context()
            if self._muted:
                ctx.add_class("muted")
            else:
                ctx.remove_class("muted")

    def _set_volume_snapped(self, target: int) -> None:
        snapped = snap_volume(target)
        self._updating = True
        try:
            self._adj.set_value(snapped)
        finally:
            self._updating = False

        self._volume = snapped
        self._apply_visual_state()

        if snapped != self._last_sent_volume:
            self._last_sent_volume = snapped
            set_sink_volume(snapped)

    def _on_scale_value_changed(self, scale: Gtk.Scale) -> None:
        if self._updating:
            return
        self._set_volume_snapped(scale.get_value())

    def _on_drag_start(self, _widget: Gtk.Widget, _event: Gdk.EventButton) -> bool:
        self._dragging = True
        return False

    def _on_drag_end(self, _widget: Gtk.Widget, _event: Gdk.EventButton) -> bool:
        self._dragging = False
        return False

    def _on_scroll(self, _widget: Gtk.Widget, event: Gdk.EventScroll) -> bool:
        direction = event.direction
        if direction == Gdk.ScrollDirection.UP:
            delta = VOLUME_STEP
        elif direction == Gdk.ScrollDirection.DOWN:
            delta = -VOLUME_STEP
        elif direction == Gdk.ScrollDirection.SMOOTH:
            ok, _dx, dy = event.get_scroll_deltas()
            if not ok or dy == 0:
                return True
            delta = VOLUME_STEP if dy < 0 else -VOLUME_STEP
        else:
            return False

        self._set_volume_snapped(self._volume + delta)
        return True

    def _on_mute_clicked(self, _button: Gtk.Button) -> None:
        toggle_sink_mute()
        state = get_sink_state()
        if state is not None:
            self._volume, self._muted = state
        else:
            self._muted = not self._muted
        self._apply_visual_state()

    def _on_key_press(self, _widget: Gtk.Widget, event: Gdk.EventKey) -> bool:
        if event.keyval == Gdk.KEY_Escape:
            self.close()
            return True
        return False

    def _on_focus_in(self, _widget: Gtk.Widget, _event: Gdk.EventFocus) -> bool:
        if self._close_timer_id is not None:
            GLib.source_remove(self._close_timer_id)
            self._close_timer_id = None
        return False

    def _on_focus_out(self, _widget: Gtk.Widget, _event: Gdk.EventFocus) -> bool:
        # Short delay so clicking the Waybar volume pill hits the PID toggle
        # cleanly instead of closing on focus-out and immediately re-opening.
        if self._close_timer_id is None:
            self._close_timer_id = GLib.timeout_add(
                FOCUS_OUT_CLOSE_DELAY_MS, self._deferred_close
            )
        return False

    def _deferred_close(self) -> bool:
        self._close_timer_id = None
        self.close()
        return False

    def _sync_from_system(self) -> bool:
        if self._dragging:
            return True

        state = get_sink_state()
        if state is None:
            return True

        pct, muted = state
        if pct == self._volume and muted == self._muted:
            return True

        self._volume = pct
        self._muted = muted
        self._last_sent_volume = None
        self._updating = True
        try:
            self._adj.set_value(pct)
        finally:
            self._updating = False
        self._apply_visual_state()
        return True

    def stop_timers(self) -> None:
        if self._close_timer_id is not None:
            GLib.source_remove(self._close_timer_id)
            self._close_timer_id = None
        if self._sync_timer_id is not None:
            GLib.source_remove(self._sync_timer_id)
            self._sync_timer_id = None


def main() -> int:
    pid_path = pid_file_path()
    if toggle_existing_instance(pid_path):
        return 0

    pid_path.write_text(f"{os.getpid()}\n", encoding="utf-8")

    def cleanup_pid() -> None:
        try:
            if pid_path.exists() and pid_path.read_text(encoding="utf-8").strip() == str(
                os.getpid()
            ):
                pid_path.unlink(missing_ok=True)
        except OSError:
            pass

    atexit.register(cleanup_pid)

    css_provider = Gtk.CssProvider()
    css_provider.load_from_data(build_css(load_palette()).encode("utf-8"))
    screen = Gdk.Screen.get_default()
    if screen is not None:
        Gtk.StyleContext.add_provider_for_screen(
            screen, css_provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )

    popup = VolumePopup()

    def handle_signal() -> bool:
        popup.stop_timers()
        popup.destroy()
        return GLib.SOURCE_REMOVE

    GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, handle_signal)
    GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGINT, handle_signal)

    popup.show_all()
    popup.present()
    try:
        Gtk.main()
    finally:
        popup.stop_timers()
        cleanup_pid()

    return 0


if __name__ == "__main__":
    sys.exit(main())
