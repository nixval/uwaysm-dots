#!/usr/bin/env bash

# -----------------------------------------------------------------------------
# Theme Applicator (Ultra-Fast Parallel Version)
# -----------------------------------------------------------------------------
# Optimization Strategy: "Visuals First"
# 1. Trigger swww immediately in the background (Instant feedback).
# 2. Run heavy image conversions (Magick) in the background.
# 3. Run Matugen (Colors) in the foreground.
# -----------------------------------------------------------------------------

# Variables
WALLPAPER_PATH="$1"
WB_DIR="$HOME/.config/waybar"
CACHE_DIR="$HOME/.cache"
CACHE_IMG="$CACHE_DIR/current_wallpaper.png"
ROFI_BG="$CACHE_DIR/current_rofi_bg.jpg"

# 1. Input Validation
if [ -z "$WALLPAPER_PATH" ] || [ ! -f "$WALLPAPER_PATH" ]; then
    notify-send -u critical "Theme Error" "Invalid wallpaper path."
    exit 1
fi

# -----------------------------------------------------------------------------
# PARALLEL EXECUTION START
# We launch independent tasks simultaneously to maximize CPU usage and 
# minimize perceived latency.
# -----------------------------------------------------------------------------

# TASK A: Apply Wallpaper (Visuals - Highest Priority for UX)
# Triggers instantly so the user sees the change while other tasks compute.
(
    swww img "$WALLPAPER_PATH" \
        --transition-type grow \
        --transition-pos 0.854,0.977 \
        --transition-step 90
) &
PID_SWWW=$!

# TASK B: Update Cache File (Critical for Lockscreen)
# Convert format (JPG/GIF -> PNG) safely in the background.
(
    # Force remove old symlink/file to prevent format mismatch errors
    rm -f "$CACHE_IMG"
    
    if command -v magick &>/dev/null; then
        # Convert to PNG (safe for Hyprlock)
        # [0] grabs the first frame if input is GIF
        magick "$WALLPAPER_PATH[0]" "$CACHE_IMG"
    else
        # Fallback (Risky but better than nothing)
        cp -f "$WALLPAPER_PATH" "$CACHE_IMG"
    fi
) &
PID_CACHE=$!

# TASK C: Generate Rofi Background (Low Priority)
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

# TASK D: Generate Colors (Blocking)
# We run this in foreground because we MUST wait for colors 
# before reloading Waybar.
matugen image "$WALLPAPER_PATH" || {
    notify-send -u critical "Matugen Error" "Failed to generate colors."
    exit 1
}

# -----------------------------------------------------------------------------
# SYNCHRONIZATION & RELOAD
# -----------------------------------------------------------------------------

# 1. Update Config Files
if [ -f "$WB_DIR/colors.css.tmp" ]; then
    cp -a "$WB_DIR/colors.css" "$WB_DIR/colors.css.bak" 2>/dev/null || true
    mv -f "$WB_DIR/colors.css.tmp" "$WB_DIR/colors.css"
fi

# 2. Reload Services (Systemd/UWSM)
# Reload UI components now that colors are ready.
pkill -SIGUSR1 kitty
systemctl --user reload waybar.service
systemctl --user reload swaync.service || swaync-client --reload-css

gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
current_theme=$(gsettings get org.gnome.desktop.interface gtk-theme)
current_theme=$(gsettings get org.gnome.desktop.interface gtk-theme)
if [[ "$current_theme" == *'adw-gtk3'* ]]; then
    # Switch to something else briefly
    gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita'
    # Switch back
    gsettings set org.gnome.desktop.interface gtk-theme "$current_theme"
else
    # Force set to adw-gtk3-dark if not set
    gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark'
fi

uwsm app -- hyprctl reload

# 3. Final Wait
# We wait for the cache generation to finish purely so the notification 
# below shows the correct icon. SWWW and Waybar are already updated by now.
wait $PID_CACHE

notify-send -u low -i "$CACHE_IMG" "Theme Applied" "Wallpaper updated."
