#!/bin/bash

# ==============================================================================
# KONFIGURASI
# ==============================================================================

WALLPAPER="$HOME/.local/current_wallpaper.png"

# WALLPAPER=$(swww query | grep -oP 'image: \K.*' | head -n1)

MODE="dark"

# ==============================================================================
# LOGIC SCRIPT
# ==============================================================================

TYPES="scheme-content
scheme-expressive
scheme-fidelity
scheme-fruit-salad
scheme-monochrome
scheme-neutral
scheme-rainbow
scheme-tonal-spot"

SELECTED_TYPE=$(echo -e "$TYPES" | rofi -dmenu -i -p "Matugen Type" -theme-str 'window {width: 400px;}')

if [ -z "$SELECTED_TYPE" ]; then
    exit 0
fi

if [ ! -f "$WALLPAPER" ]; then
    notify-send "Matugen Error" "Current Wallpaper not Detected" -u critical
    exit 1
fi

notify-send "Matugen" "Generating colors for $SELECTED_TYPE..."
matugen image "$WALLPAPER" --type "$SELECTED_TYPE" --mode "$MODE"

if [ $? -eq 0 ]; then
    notify-send "Matugen" "Theme changed to $SELECTED_TYPE ($MODE)"
else
    notify-send "Matugen Error" "Failed to Change a theme" -u critical
fi
