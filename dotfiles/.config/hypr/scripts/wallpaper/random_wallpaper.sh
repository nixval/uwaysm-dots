#!/usr/bin/env bash

# ==============================================================================
# RANDOM WALLPAPER PICKER
# ==============================================================================

WALLPAPER_DIR="$HOME/Pictures/wallpapers"
SCRIPT_APPLY="$HOME/.config/hypr/scripts/wallpaper/theme_apply.sh"

# Check if directory exists
if [ ! -d "$WALLPAPER_DIR" ]; then
    notify-send -u critical "Error" "Wallpaper directory not found!"
    exit 1
fi

# Find a random file (jpg/png/webp)
RANDOM_FILE=$(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) | shuf -n 1)

if [ -n "$RANDOM_FILE" ]; then
    notify-send -u low "Wallpaper" "Picking random wallpaper..."
    
    # Execute the existing apply script (handles matugen & swww)
    "$SCRIPT_APPLY" "$RANDOM_FILE"
else
    notify-send -u critical "Error" "No wallpapers found in $WALLPAPER_DIR"
fi

# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
