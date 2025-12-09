#!/usr/bin/env bash

# ==============================================================================
# WALLPAPER SELECTOR (ROFI + THUMBNAIL CACHING)
# ==============================================================================

# 1. Configuration
WALLPAPER_DIR="$HOME/Pictures/wallpapers"
CACHE_DIR="$HOME/.cache/rofi-wallpaper-thumbs"
SCRIPT_APPLY="$HOME/.config/hypr/scripts/theme_apply.sh"

# 2. Setup Cache Directory
# Create the cache directory if it doesn't exist
if [ ! -d "$CACHE_DIR" ]; then
    mkdir -p "$CACHE_DIR"
fi

# 3. Function: Generate List & Manage Cache
# This logic checks if a thumbnail exists.
# If YES: Use the thumbnail for Rofi icon (Fast).
# If NO: Use the original image (Slow) but generate a thumbnail in background for next time.
generate_list() {
    find "$WALLPAPER_DIR" -type f \( -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" \) | sort | while read -r file; do
        filename=$(basename "$file")
        
        # Create a unique hash for the thumbnail based on the full path
        # This prevents conflict if two folders have "wallpaper.jpg"
        hash=$(echo -n "$file" | md5sum | awk '{print $1}')
        thumb="$CACHE_DIR/$hash.jpg"
        
        # Check if thumbnail exists
        if [ -f "$thumb" ]; then
            icon_path="$thumb"
        else
            # If no thumb, use original temporarily
            icon_path="$file"
            # Generate thumb in background (silently) for next run
            # Resize to 300px width, strip metadata for speed
            convert "$file" -resize 300x -strip -quality 80 "$thumb" &
        fi

        # Output to Rofi: Display Name \0 icon \x1f Icon Path
        echo -en "${filename}\0icon\x1f${icon_path}\n"
    done
}

# 4. Launch Rofi
# - columns: 4 (Grid)
# - lines: 4 (Limits height, forces scrolling for more items)
# - fixed-height: false (Allows window to shrink if few items)
# - scrollbar: true (Visual cue)
SELECTED=$(generate_list | rofi -dmenu \
    -p "Wallpaper" \
    -i \
    -show-icons \
    -theme-str '
        window { 
            width: 1200px;
            /* Dynamic height or fixed max height */
            height: 800px; 
            border-radius: 10px;
        }
        listview { 
            columns: 4; 
            lines: 4; 
            spacing: 20px; 
            padding: 20px;
            /* This ensures left-to-right fill, then down */
            flow: horizontal;
            fixed-height: false;
            scrollbar: true; 
        }
        scrollbar {
            handle-width: 5px;
        }
        element { 
            orientation: vertical; 
            padding: 10px; 
            border-radius: 8px;
        }
        element-icon { 
            size: 200px; 
            horizontal-align: 0.5;
            vertical-align: 0.5;
        }
        element-text { 
            horizontal-align: 0.5; 
            vertical-align: 0.5;
            padding: 10px 0 0 0;
        }
    ')

# 5. Handle Selection
if [ -n "$SELECTED" ]; then
    # Find original file again based on name
    FULL_PATH=$(find "$WALLPAPER_DIR" -type f -name "$SELECTED" | head -n 1)
    
    if [ -f "$FULL_PATH" ]; then
        "$SCRIPT_APPLY" "$FULL_PATH"
        notify-send -i "$HOME/.cache/current_wallpaper.png" "Wallpaper Updated" "Applied successfully via Matugen"
    else
        notify-send -u critical "Error" "Could not find path for: $SELECTED"
    fi
fi
