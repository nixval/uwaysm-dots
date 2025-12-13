#!/usr/bin/env bash

# ==============================================================================
# WALLPAPER SELECTOR (ROFI + ARRAY MAPPING)
# ==============================================================================
# This script lists wallpapers using Rofi and applies the selection using UWSM.
# It uses an index-based approach (mapfile) to handle duplicate filenames safely.
# ==============================================================================

# 1. Configuration
WALLPAPER_DIR="$HOME/Pictures/wallpapers"
CACHE_DIR="$HOME/.cache/rofi-wallpaper-thumbs"
# Best Practice: Use 'uwsm app' to execute the apply script.
# This ensures the script runs within the managed session scope.
SCRIPT_APPLY="uwsm app -- $HOME/.config/hypr/scripts/theme_apply.sh"

# 2. Setup Cache
mkdir -p "$CACHE_DIR"

# 3. Generate File List (Safety & Performance)
# We load all file paths into a Bash Array (FILES).
# This allows us to retrieve the exact path using the index returned by Rofi,
# preventing issues with duplicate filenames.
shopt -s nullglob
mapfile -t FILES < <(find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) | sort)

# 4. Build Rofi Input
# Iterate through the array to build the display string with icons.
ROFI_INPUT=""
for file in "${FILES[@]}"; do
    filename=$(basename "$file")
    
    # Generate a unique hash for the thumbnail based on the full path
    hash=$(echo -n "$file" | md5sum | awk '{print $1}')
    thumb="$CACHE_DIR/$hash.jpg"
    
    # Performance: Check if a thumbnail exists.
    # If YES: Use it.
    # If NO: Use the original file as the icon (Do not generate here to avoid lag).
    if [ -f "$thumb" ]; then
        icon="$thumb"
    else
        icon="$file"
    fi

    # Rofi Format: Display Name \0 icon \x1f Icon Path
    ROFI_INPUT+="${filename}\0icon\x1f${icon}\n"
done

# 5. Launch Rofi
# We use '-format i' to return the INDEX (0, 1, 2...) of the selection.
SELECTED_INDEX=$(echo -e "$ROFI_INPUT" | rofi -dmenu \
    -p "Wallpaper" \
    -i \
    -show-icons \
    -theme-str '
        window { width: 1200px; height: 800px; border-radius: 10px; }
        listview { columns: 4; lines: 4; spacing: 20px; padding: 20px; flow: horizontal; fixed-height: false; }
        element { orientation: vertical; padding: 10px; border-radius: 8px; }
        element-icon { size: 200px; }
        element-text { horizontal-align: 0.5; padding: 10px 0 0 0; }
    ' \
    -format 'i')

# 6. Process Selection
# Validate that the output is an integer (an index).
if [[ "$SELECTED_INDEX" =~ ^[0-9]+$ ]]; then
    # Retrieve the full path from the array using the index
    FULL_PATH="${FILES[$SELECTED_INDEX]}"
    
    if [ -f "$FULL_PATH" ]; then
        # Execute the apply script via UWSM
        $SCRIPT_APPLY "$FULL_PATH"
        
        # Smart Caching:
        # Generate a thumbnail ONLY for the selected wallpaper if it doesn't exist.
        # This builds the cache organically without freezing the system.
        hash=$(echo -n "$FULL_PATH" | md5sum | awk '{print $1}')
        if [ ! -f "$CACHE_DIR/$hash.jpg" ]; then
             convert "$FULL_PATH" -resize 300x -strip -quality 80 "$CACHE_DIR/$hash.jpg" &
        fi
    else
        notify-send -u critical "Error" "Selected file not found on disk."
    fi
fi


# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
