#!/usr/bin/env bash

# -----------------------------------------------------------------------------
# Theme Applicator (Optimistic & Re-Entrant Safe)
# -----------------------------------------------------------------------------
# 1. Visuals first (swww).
# 2. Smart Cache: Don't delete cache if input IS the cache (fixes reload loop).
# 3. Optimistic Matugen: Try source first, fallback to cache fix.
# -----------------------------------------------------------------------------

# Variables
WALLPAPER_PATH="$1"
WB_DIR="$HOME/.config/waybar"
CACHE_DIR="$HOME/.cache"
CACHE_IMG="$CACHE_DIR/current_wallpaper.png"
ROFI_BG="$CACHE_DIR/current_rofi_bg.jpg"
TYPE_FILE="$CACHE_DIR/matugen_type"

# 1. Input Validation
if [ -z "$WALLPAPER_PATH" ] || [ ! -f "$WALLPAPER_PATH" ]; then
    notify-send -u critical "Theme Error" "Invalid wallpaper path."
    exit 1
fi

# -----------------------------------------------------------------------------
# PARALLEL EXECUTION
# -----------------------------------------------------------------------------

# TASK A: Apply Wallpaper (Visuals)
(
    swww img "$WALLPAPER_PATH" \
        --transition-type grow \
        --transition-pos 0.854,0.977 \
        --transition-step 90
) &
PID_SWWW=$!

# TASK B: Sanitize Cache (Smart)
# CRITICAL FIX: If the input file IS the cache file (during a type switch),
# DO NOT delete it. It's already valid.
(
    # Check if input path string matches cache path string
    if [[ "$WALLPAPER_PATH" != "$CACHE_IMG" ]]; then
        rm -f "$CACHE_IMG"
        
        if command -v magick &>/dev/null; then
            magick "$WALLPAPER_PATH[0]" "$CACHE_IMG"
        else
            cp -f "$WALLPAPER_PATH" "$CACHE_IMG"
        fi
    fi
) &
PID_CACHE=$!

# TASK C: Generate Rofi Background
(
    if command -v magick &>/dev/null; then
        magick "$WALLPAPER_PATH[0]" \
            -thumbnail 1920x1080^ \
            -gravity center -extent 1920x1080 \
            -strip \
            -quality 90 \
            "$ROFI_BG"
    fi
) &

# -----------------------------------------------------------------------------
# GENERATE COLORS (Foreground)
# -----------------------------------------------------------------------------

# 1. Read User Preferred Type
if [ -f "$TYPE_FILE" ]; then
    CURRENT_TYPE=$(cat "$TYPE_FILE")
else
    CURRENT_TYPE="scheme-tonal-spot"
fi

# 2. Run Matugen (Optimistic Mode)
# Try running on the ORIGINAL path first. 
if matugen image "$WALLPAPER_PATH" -t "$CURRENT_TYPE"; then
    echo "Matugen success on source."
else
    # 3. Fallback Mode
    notify-send -u low "Theme Manager" "Fixing file format..."
    wait $PID_CACHE
    
    matugen image "$CACHE_IMG" -t "$CURRENT_TYPE" || {
        notify-send -u critical "Matugen Error" "Failed to generate colors."
        exit 1
    }
fi

# -----------------------------------------------------------------------------
# RELOAD SERVICES
# -----------------------------------------------------------------------------

# 1. Update Waybar CSS
if [ -f "$WB_DIR/colors.css.tmp" ]; then
    cp -a "$WB_DIR/colors.css" "$WB_DIR/colors.css.bak" 2>/dev/null || true
    mv -f "$WB_DIR/colors.css.tmp" "$WB_DIR/colors.css"
fi

# 2. Fast Reloads
pkill -SIGUSR1 kitty
systemctl --user reload waybar.service
systemctl --user reload swaync.service || swaync-client --reload-css

# 3. GTK Theme Toggle
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
current_theme=$(gsettings get org.gnome.desktop.interface gtk-theme)

if [[ "$current_theme" == *'adw-gtk3'* ]]; then
    gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita'
    gsettings set org.gnome.desktop.interface gtk-theme "$current_theme"
else
    gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark'
fi

pywalfox update &

# if command -v spicetify &>/dev/null; then
#    spicetify apply -n &
# fi

# 4. Hyprland Reload
uwsm app -- hyprctl reload

# 5. Final Wait
wait $PID_CACHE
wait $PID_SWWW

notify-send -u low -i "$CACHE_IMG" "Theme Applied" "Scheme: $CURRENT_TYPE"


# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
