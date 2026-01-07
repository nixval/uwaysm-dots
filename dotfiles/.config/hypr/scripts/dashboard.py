#!/usr/bin/python3
import gi
import subprocess
import json
import os

gi.require_version('Gtk', '3.0')
from gi.repository import Gtk, Gdk

# --- KONFIGURASI PATH ---
# Mengambil user saat ini secara otomatis
USER = os.environ.get('USER')
SCRIPT_DIR = f"/home/{USER}/.config/hypr/scripts"

class DashboardWindow(Gtk.Window):
    def __init__(self):
        super().__init__(title="Hyprbase Control")
        
        # --- WINDOW SETTINGS ---
        self.set_border_width(20)
        self.set_default_size(300, 200)
        self.set_resizable(False)
        self.set_position(Gtk.WindowPosition.MOUSE) # Muncul di posisi mouse
        self.set_type_hint(Gdk.WindowTypeHint.DIALOG)
        
        # Styling dasar (CSS lewat Python)
        css_provider = Gtk.CssProvider()
        css = b"""
            window { background-color: #1e1e2e; color: #cdd6f4; }
            label { font-weight: bold; margin-bottom: 5px; }
            scale trough { margin-left: 10px; margin-right: 10px; }
        """
        css_provider.load_from_data(css)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(), css_provider, Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )

        # Container Utama (Vertical Box)
        vbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=15)
        self.add(vbox)

        # --- 1. GAPS SLIDER ---
        vbox.pack_start(self.create_slider_block(
            "Gaps", 0, 50, self.get_hypr_val("general:gaps_out"),
            lambda w: self.run_script("ui/gaps.sh", ["--out", "--set", str(int(w.get_value()))])
        ), False, False, 0)

        # --- 2. OPACITY SLIDER ---
        vbox.pack_start(self.create_slider_block(
            "Opacity", 10, 100, self.get_hypr_val_float("decoration:active_opacity"),
            lambda w: self.run_script("ui/opacity.sh", ["--active", "--set", str(int(w.get_value()))])
        ), False, False, 0)

        # --- 3. BLUR SLIDER ---
        vbox.pack_start(self.create_slider_block(
            "Blur Size", 0, 20, self.get_hypr_val("decoration:blur:size"),
            # PENTING: Pakai --fast dan --size
            lambda w: self.run_script("ui/blur.sh", ["--size", "--fast", "--set", str(int(w.get_value()))])
        ), False, False, 0)

    # --- HELPER: MEMBUAT BLOCK SLIDER ---
    def create_slider_block(self, label_text, min_val, max_val, current_val, callback):
        box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=5)
        
        # Label & Value Container
        hbox_label = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL)
        lbl = Gtk.Label(label=label_text)
        lbl.set_xalign(0)
        hbox_label.pack_start(lbl, True, True, 0)
        box.pack_start(hbox_label, False, False, 0)

        # Slider (Scale)
        scale = Gtk.Scale.new_with_range(Gtk.Orientation.HORIZONTAL, min_val, max_val, 1)
        scale.set_value(current_val)
        scale.set_draw_value(True) # Tampilkan angka di sebelah slider
        scale.set_value_pos(Gtk.PositionType.RIGHT)
        scale.connect("value-changed", callback)
        box.pack_start(scale, True, True, 0)
        
        return box

    # --- HELPER: EXECUTE SCRIPT ---
    def run_script(self, script_name, args):
        full_path = f"{SCRIPT_DIR}/{script_name}"
        # Jalankan di background (Popen) agar UI tidak freeze
        subprocess.Popen([full_path] + args)

    # --- HELPER: GET HYPRLAND VALUE ---
    def get_hypr_val(self, option):
        try:
            out = subprocess.check_output(f"hyprctl getoption {option} -j | jq '.int'", shell=True)
            return int(out.strip())
        except:
            return 0

    def get_hypr_val_float(self, option):
        try:
            out = subprocess.check_output(f"hyprctl getoption {option} -j | jq '.float'", shell=True)
            return int(float(out.strip()) * 100)
        except:
            return 100

win = DashboardWindow()
win.connect("destroy", Gtk.main_quit)
win.show_all()
Gtk.main()
