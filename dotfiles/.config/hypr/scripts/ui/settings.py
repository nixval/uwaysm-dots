#!/usr/bin/env python3
import gi
import subprocess
import os
import json
import signal
import re
import pathlib
import sys

gi.require_version('Gtk', '3.0')
from gi.repository import Gtk, Gdk, GLib

# --- CONFIGURATION ---
APP_ID = "hyprbase-settings"
CURRENT_FILE_PATH = pathlib.Path(__file__).parent.resolve()
SCRIPTS_ROOT = CURRENT_FILE_PATH.parent
REPO_ROOT = SCRIPTS_ROOT.parent

# For uwaysm-dots: detect if we're in repo or stowed
# Stowed: ~/.config/hypr
# In repo: dotfiles/.config/hypr or ~/github/repo/.../dotfiles/.config/hypr
if "dotfiles" in str(REPO_ROOT) or "github" in str(REPO_ROOT):
    # In repo - use actual ~/.config/hypr/tune/state
    GENERATED_DIR = pathlib.Path.home() / ".config" / "hypr" / "tune" / "state"
else:
    # Stowed - use relative tune/state directory
    GENERATED_DIR = REPO_ROOT / "tune" / "state"

COLORS_FILE = GENERATED_DIR / "colors.conf"

GENERATED_DIR.mkdir(parents=True, exist_ok=True)

DEFAULT_COLORS = {
    "bg": "#1e1e2e", "fg": "#cdd6f4", "border": "#cba6f7",
    "accent": "#89b4fa", "panel": "#313244", "button": "#45475a"
}

def load_dynamic_colors():
    colors = DEFAULT_COLORS.copy()
    if not COLORS_FILE.exists(): return colors
    try:
        with open(COLORS_FILE, 'r') as f:
            content = f.read()
            def get_hex(var_name):
                match = re.search(rf"\${var_name}\s*=\s*0x[fF]*([0-9a-fA-F]{{6}})", content)
                return f"#{match.group(1)}" if match else None
            c_bg = get_hex("background"); c_fg = get_hex("foreground")
            c_prm = get_hex("primary"); c_sec = get_hex("secondary")
            if c_bg: colors["bg"] = c_bg
            if c_fg: colors["fg"] = c_fg
            if c_prm: colors["border"] = c_prm; colors["accent"] = c_prm
            if c_sec: colors["button"] = c_sec
    except Exception as e:
        print(f"Warning: Failed to load colors: {e}")
    return colors

UI_COLORS = load_dynamic_colors()

CSS = f"""
    window {{ background-color: {UI_COLORS["bg"]}; border: 2px solid {UI_COLORS["border"]}; border-radius: 12px; }}
    label {{ color: {UI_COLORS["fg"]}; font-weight: bold; font-family: 'JetBrainsMono Nerd Font'; font-size: 12px; }}
    .header {{ font-size: 14px; margin-bottom: 2px; color: {UI_COLORS["border"]}; }}
    .subtext {{ color: {UI_COLORS["fg"]}; font-size: 10px; opacity: 0.7; }}
    scale trough {{ margin: 0 5px; background-color: {UI_COLORS["panel"]}; border-radius: 5px; min-height: 4px; }}
    scale highlight {{ background-color: {UI_COLORS["accent"]}; border-radius: 5px; }}
    scale slider {{ background-color: {UI_COLORS["fg"]}; min-height: 14px; min-width: 14px; border-radius: 50%; margin: -5px 0; }}
    button {{ background-color: {UI_COLORS["panel"]}; color: {UI_COLORS["fg"]}; border: none; border-radius: 6px; padding: 4px; margin: 1px; font-size: 10px; }}
    button:hover {{ background-color: {UI_COLORS["button"]}; }}
    button:active {{ background-color: {UI_COLORS["accent"]}; color: {UI_COLORS["bg"]}; }}
    .btn-focus {{ background-color: #f38ba8; color: #1e1e2e; }}
"""

class Dashboard(Gtk.Window):
    def __init__(self):
        super().__init__(title="Hyprbase Control")
        self.set_wmclass(APP_ID, APP_ID)
        self.set_role(APP_ID)
        self.set_type_hint(Gdk.WindowTypeHint.NORMAL)
        # --- WIDER WINDOW ---
        self.set_default_size(500, 600) 
        self.set_border_width(12)
        self.set_position(Gtk.WindowPosition.CENTER)
        
        self.connect("key-press-event", self.on_key_press)
        
        style_provider = Gtk.CssProvider()
        style_provider.load_from_data(CSS.encode())
        Gtk.StyleContext.add_provider_for_screen(Gdk.Screen.get_default(), style_provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION)

        vbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        self.add(vbox)

        lbl_title = Gtk.Label(label="Control Center")
        lbl_title.get_style_context().add_class("header")
        vbox.pack_start(lbl_title, False, False, 0)

        # --- GRID SLIDERS ---
        grid = Gtk.Grid()
        grid.set_column_spacing(12) # Increased spacing
        grid.set_row_spacing(4)
        grid.set_column_homogeneous(True)
        vbox.pack_start(grid, False, False, 0)

        # Row 1: Gaps
        grid.attach(self.create_slider("Gaps In", 0, 50, "general:gaps_in", "gaps.sh", ["--in"]), 0, 0, 1, 1)
        grid.attach(self.create_slider("Gaps Out", 0, 50, "general:gaps_out", "gaps.sh", ["--out"]), 1, 0, 1, 1)

        # Row 2: Shapes
        grid.attach(self.create_slider("Border", 0, 10, "general:border_size", "border_size.sh", []), 0, 1, 1, 1)
        grid.attach(self.create_slider("Rounding", 0, 30, "decoration:rounding", "rounding.sh", []), 1, 1, 1, 1)

        # Row 3: Blur
        grid.attach(self.create_slider("Blur Size", 0, 20, "decoration:blur:size", "blur.sh", ["--size"]), 0, 2, 1, 1)
        grid.attach(self.create_slider("Blur Pass", 0, 10, "decoration:blur:passes", "blur.sh", ["--passes"]), 1, 2, 1, 1)

        # Row 4: Opacity (Split)
        grid.attach(self.create_slider("Active Op", 10, 100, "decoration:active_opacity", "opacity.sh", ["--active"], is_float=True), 0, 3, 1, 1)
        grid.attach(self.create_slider("Inactive Op", 10, 100, "decoration:inactive_opacity", "opacity.sh", ["--inactive"], is_float=True), 1, 3, 1, 1)
        
        # Row 5: Global Opacity (Full Width)
        # Using active_opacity as the reference for the initial slider value
        grid.attach(self.create_slider("Global Opacity", 10, 100, "decoration:active_opacity", "opacity.sh", ["--all"], is_float=True), 0, 4, 2, 1)

        vbox.pack_start(Gtk.Separator(orientation=Gtk.Orientation.HORIZONTAL), False, False, 6)

        # --- MEDIA CONTROL ---
        lbl_media = Gtk.Label(label="Media")
        lbl_media.get_style_context().add_class("subtext")
        lbl_media.set_xalign(0)
        vbox.pack_start(lbl_media, False, False, 0)

        vbox.pack_start(self.create_media_slider("Volume", "media.sh", ["--vol"]), False, False, 0)
        vbox.pack_start(self.create_media_slider("Brightness", "media.sh", ["--bri"]), False, False, 0)

        vbox.pack_start(Gtk.Separator(orientation=Gtk.Orientation.HORIZONTAL), False, False, 6)

        # --- QUICK ACTIONS ---
        grid_bt = Gtk.Grid()
        grid_bt.set_column_spacing(6)
        grid_bt.set_row_spacing(6)
        grid_bt.set_column_homogeneous(True)
        vbox.pack_start(grid_bt, False, False, 0)

        grid_bt.attach(self.create_button("Blur Toggle", "visual_toggle.sh", ["blur"]), 0, 0, 1, 1)
        grid_bt.attach(self.create_button("Shadow Toggle", "visual_toggle.sh", ["shadow"]), 1, 0, 1, 1)

        btn_focus = self.create_button("ZEN MODE", "zenmode.sh", [])
        btn_focus.get_style_context().add_class("btn-focus")
        vbox.pack_start(btn_focus, False, False, 4)

    def on_key_press(self, widget, event):
        if event.keyval == Gdk.KEY_Escape: Gtk.main_quit()

    def create_slider(self, label_text, min_val, max_val, hypr_var, script, script_args, is_float=False):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=2)
        lbl = Gtk.Label(label=label_text)
        lbl.set_xalign(0); lbl.get_style_context().add_class("subtext")
        box.pack_start(lbl, False, False, 0)
        
        current_val = self.get_hypr_value(hypr_var, is_float)
        adj = Gtk.Adjustment(value=current_val, lower=min_val, upper=max_val, step_increment=1, page_increment=5)
        scale = Gtk.Scale(orientation=Gtk.Orientation.HORIZONTAL, adjustment=adj)
        scale.set_draw_value(True); scale.set_digits(0)
        scale.connect("value-changed", lambda w: self.run_script(script, script_args + ["--fast", "--set", str(int(w.get_value()))]))
        box.pack_start(scale, True, True, 0)
        return box

    def create_media_slider(self, label_text, script, script_args):
        box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=10)
        lbl = Gtk.Label(label=label_text)
        lbl.get_style_context().add_class("subtext")
        lbl.set_size_request(70, -1) 
        lbl.set_xalign(0) 
        box.pack_start(lbl, False, False, 0)

        val = 0
        try:
            if "vol" in script_args[0]:
                val = int(subprocess.check_output(["pamixer", "--get-volume"]).strip())
            elif "bri" in script_args[0]:
                out = subprocess.check_output(["brightnessctl", "-m"]).decode().strip().split(',')
                val = int(out[3].replace('%', ''))
        except: val = 50

        adj = Gtk.Adjustment(value=val, lower=0, upper=100, step_increment=5, page_increment=10)
        scale = Gtk.Scale(orientation=Gtk.Orientation.HORIZONTAL, adjustment=adj)
        scale.set_draw_value(True); scale.set_digits(0)
        scale.connect("value-changed", lambda w: self.run_script(script, script_args + ["--set", str(int(w.get_value()))]))
        box.pack_start(scale, True, True, 0)
        return box

    def create_button(self, label, script, args):
        btn = Gtk.Button(label=label)
        btn.connect("clicked", lambda w: self.run_script(script, args))
        return btn

    def get_hypr_value(self, var, is_float=False):
        try:
            cmd = ["hyprctl", "getoption", var, "-j"]
            out = subprocess.check_output(cmd); data = json.loads(out)
            if is_float: return int(data.get("float", 1.0) * 100)
            val_int = data.get("int", 0)
            if val_int == 0:
                val_custom = data.get("custom", "")
                if val_custom: return int(val_custom.split()[0])
            return val_int
        except: return 0

    def run_script(self, script, args):
        target_script = CURRENT_FILE_PATH / script
        if not target_script.exists():
             potential_path = (CURRENT_FILE_PATH / script).resolve()
             if potential_path.exists(): target_script = potential_path

        if target_script.exists():
            subprocess.Popen([str(target_script)] + args)
        else:
            print(f"Error: Script not found at {target_script}")

if __name__ == "__main__":
    signal.signal(signal.SIGINT, signal.SIG_DFL)
    win = Dashboard()
    win.show_all()
    Gtk.main()
