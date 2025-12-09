#!/bin/bash

# ==============================================================================
# THEME APPLIER (MATUGEN + SWWW)
# ==============================================================================
# Usage: ./theme_apply.sh /path/to/wallpaper.jpg
# Context: Updates wallpaper, generates colors, and reloads system components.
# ==============================================================================

WALLPAPER_PATH="$1"
CACHE_FILE="$HOME/.cache/current_wallpaper"
CACHE_IMG="$HOME/.cache/current_wallpaper.png"
NEW_WALL="$1"
CACHE_ROFI="$HOME/.cache/current_rofi_bg.jpg"
# Validation
if [ -z "$WALLPAPER_PATH" ] || [ ! -f "$WALLPAPER_PATH" ]; then
    notify-send -u critical "System Error" "Error: Invalid wallpaper path. \n Please refer to this path: \n ~/Pictures/wallpapers/"
    exit 1
fi

# 1. Update Cache
# Store path as text for scripts to read
echo "$WALLPAPER_PATH" > "$CACHE_FILE"
# Store symlink for apps that need a static path (like hyprlock)
ln -sf "$WALLPAPER_PATH" "$CACHE_IMG"

# 2. Apply Wallpaper (Swww)
# Ensure daemon is running
if ! pgrep -x "swww-daemon" > /dev/null; then
    uwsm app -- swww-daemon &
    sleep 0.5
fi
swww img "$WALLPAPER_PATH" --transition-type grow --transition-pos 0.854,0.977 --transition-step 90

# 3. Generate Colors (Matugen)
# Assumes matugen config is set to output to ~/.config/hypr/configs/colors.conf
# and ~/.config/waybridge/waybar/colors.css, etc.
if command -v matugen &> /dev/null; then
    matugen image "$WALLPAPER_PATH"
else
    notify-send -u critical "System Error" "Error: Matugen not found! Please install matugen first"
    exit 1
fi

if command -v magick &> /dev/null; then
    magick "$NEW_WALL" \
        -resize 1920x1080^ \
        -gravity center \
        -extent 1920x1080 \
        -blur 0x10 \
        -strip \
        -quality 90 \
        "$CACHE_ROFI"
fi

sleep 0.5
# 4. Reload Services (Systemd/UWSM)

# Waybar: Reload CSS and Config
if systemctl --user is-active --quiet waybar.service; then
    systemctl --user reload-or-restart waybar.service
else
    systemctl --user start waybar.service
fi

# SwayNC: Reload CSS
swaync-client --reload-css

# 5. Reload Hyprland
# To apply new variables from colors.conf
hyprctl reload

# # 6. Notification
# notify-send 1 2000 0 "Wallpaper Updated!"
