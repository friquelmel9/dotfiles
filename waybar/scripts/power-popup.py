#!/usr/bin/env python3
"""Floating GTK3 + gtk-layer-shell power menu popup for Waybar."""

from __future__ import annotations

import atexit
import os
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

# Positioning relative to the top-right screen edge.
TOP_MARGIN = 30  # Matches volume-popup.py vertical offset below the bar
RIGHT_MARGIN = 8  # Matches .modules-right margin-right in style.css

FOCUS_OUT_CLOSE_DELAY_MS = 120

ACTIONS: tuple[tuple[str, str, str, tuple[str, ...]], ...] = (
    ("lock", "\U000F033E", "Lock", ("swaylock",)),  # 󰌾
    ("sleep", "\U000F0904", "Sleep", ("systemctl", "suspend")),  # 󰤄
    ("poweroff", "\U000F0425", "Power Off", ("systemctl", "poweroff")),  # 󰐥
)

DEFAULT_PALETTE = {
    "bg_base": "#1C1611",
    "bg_elevated": "#2E241C",
    "bg_muted": "#3B2E24",
    "fg_primary": "#F2E5C6",
    "fg_secondary": "#C7B698",
    "fg_icon": "#E6D3B3",
    "orange_soft": "#F09B4E",
    "red": "#C94A38",
}


def pid_file_path() -> Path:
    runtime_dir = os.environ.get("XDG_RUNTIME_DIR")
    if runtime_dir:
        return Path(runtime_dir) / "waybar-power-popup.pid"
    return Path(f"/tmp/waybar-power-popup-{os.getuid()}.pid")


def is_our_process(pid: int) -> bool:
    cmdline_path = Path(f"/proc/{pid}/cmdline")
    try:
        cmdline = cmdline_path.read_text(encoding="utf-8", errors="ignore")
    except OSError:
        return False
    return "power-popup.py" in cmdline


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
        palette["orange_soft"] = orange.get("soft", palette["orange_soft"])
        palette["red"] = accents.get("red", palette["red"])
    except (OSError, tomllib.TOMLDecodeError):
        pass

    return palette


def build_css(p: dict[str, str]) -> str:
    bg_elevated_95 = hex_to_rgba_css(p["bg_elevated"], 0.95)
    return f"""
window#power-popup {{
    background-color: transparent;
}}

box#popup-card {{
    background-color: {bg_elevated_95};
    border: 1px solid {p["bg_muted"]};
    border-radius: 5px;
    padding: 12px 14px 10px 14px;
}}

button.power-pill {{
    all: unset;
    min-width: 36px;
    min-height: 36px;
    border-radius: 999px;
    border: 1px solid {p["bg_muted"]};
    background-color: {p["bg_base"]};
    color: {p["fg_icon"]};
    font-family: "GeistMono Nerd Font Propo", "GeistMono Nerd Font", monospace;
    font-size: 16px;
    transition: border-color 120ms ease, color 120ms ease;
}}

button.power-pill:hover,
button.power-pill:focus {{
    border-color: {p["orange_soft"]};
    color: {p["orange_soft"]};
}}

button.power-pill.poweroff:hover,
button.power-pill.poweroff:focus {{
    border-color: {p["red"]};
    color: {p["red"]};
}}

label.power-label {{
    color: {p["fg_secondary"]};
    font-family: "GeistMono Nerd Font", sans-serif;
    font-size: 11px;
}}
"""


def run_detached(cmd: tuple[str, ...]) -> None:
    try:
        subprocess.Popen(
            cmd,
            stdin=subprocess.DEVNULL,
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
    except OSError as exc:
        print(f"power-popup: failed to run {cmd[0]}: {exc}", file=sys.stderr)


class PowerPopup(Gtk.Window):
    def __init__(self) -> None:
        super().__init__(type=Gtk.WindowType.TOPLEVEL)
        self.set_name("power-popup")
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
        GtkLayerShell.set_namespace(self, "waybar-power-popup")
        GtkLayerShell.set_layer(self, GtkLayerShell.Layer.OVERLAY)
        GtkLayerShell.set_anchor(self, GtkLayerShell.Edge.TOP, True)
        GtkLayerShell.set_anchor(self, GtkLayerShell.Edge.RIGHT, True)
        GtkLayerShell.set_margin(self, GtkLayerShell.Edge.TOP, TOP_MARGIN)
        GtkLayerShell.set_margin(self, GtkLayerShell.Edge.RIGHT, RIGHT_MARGIN)
        GtkLayerShell.set_keyboard_mode(self, GtkLayerShell.KeyboardMode.ON_DEMAND)

        self._close_timer_id: int | None = None

        card = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=16)
        card.set_name("popup-card")
        card.set_homogeneous(True)
        self.add(card)

        for action_id, icon, label_text, cmd in ACTIONS:
            item = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
            item.set_halign(Gtk.Align.CENTER)

            btn = Gtk.Button(label=icon)
            btn.set_halign(Gtk.Align.CENTER)
            btn.set_tooltip_text(label_text)
            ctx = btn.get_style_context()
            ctx.add_class("power-pill")
            ctx.add_class(action_id)
            btn.connect("clicked", self._on_action_clicked, cmd)
            item.pack_start(btn, False, False, 0)

            caption = Gtk.Label(label=label_text)
            caption.set_halign(Gtk.Align.CENTER)
            caption.get_style_context().add_class("power-label")
            item.pack_start(caption, False, False, 0)

            card.pack_start(item, True, False, 0)

        self.add_events(Gdk.EventMask.KEY_PRESS_MASK)
        self.connect("key-press-event", self._on_key_press)
        self.connect("focus-in-event", self._on_focus_in)
        self.connect("focus-out-event", self._on_focus_out)
        self.connect("destroy", Gtk.main_quit)

    def _on_action_clicked(self, _button: Gtk.Button, cmd: tuple[str, ...]) -> None:
        self.stop_timers()
        self.hide()
        run_detached(cmd)
        self.destroy()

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
        # Short delay so clicking the Waybar power pill hits the PID toggle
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

    def stop_timers(self) -> None:
        if self._close_timer_id is not None:
            GLib.source_remove(self._close_timer_id)
            self._close_timer_id = None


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

    popup = PowerPopup()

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
