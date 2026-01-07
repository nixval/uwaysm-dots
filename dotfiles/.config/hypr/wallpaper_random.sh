#!/usr/bin/env bash

# ==============================================================================
# RANDOM WALLPAPER SETTER
# ==============================================================================
# Picks a random wallpaper and applies it using the main theme applicator.
# ==============================================================================

WALLPAPER_DIR="$HOME/Pictures/wallpapers"
SCRIPT_APPLY="uwsm app -- $HOME/.config/hypr/scripts/theme_apply_v5.sh"

# 1. Find wallpapers (Images & Videos allowed if you want)
# Jika hanya ingin gambar, hapus mp4/mkv/mov dari list find
FILES=($(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" -o -iname "*.gif" -o -iname "*.mp4" -o -iname "*.mkv" \)))

# 2. Check if files exist
if [ ${#FILES[@]} -eq 0 ]; then
    notify-send -u critical "Random Error" "No wallpapers found in $WALLPAPER_DIR"
    exit 1
fi

# 3. Pick Random
RANDOM_FILE="${FILES[RANDOM % ${#FILES[@]}]}"

# 4. Apply
$SCRIPT_APPLY "$RANDOM_FILE"
