#!/usr/bin/env bash

# ==============================================================================
# WALLPAPER SELECTOR V3.2 (MP4 SUPPORT & SMART NOTIF)
# ==============================================================================

# Get script directory (portable)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# CONFIGURATION
SOURCES_FILE="$HOME/.config/hypr/wallpaper_sources.json"
NET_CACHE_DIR="$HOME/.cache/wallpapers_network"
THUMB_CACHE_DIR="$HOME/.cache/rofi-wallpaper-thumbs"
SCRIPT_APPLY="uwsm app -- $SCRIPT_DIR/theme_apply.sh"

# Setup Directories
mkdir -p "$NET_CACHE_DIR"
mkdir -p "$THUMB_CACHE_DIR"

# Smart Notification Function
smart_notify() {
    local urgency="$1"
    local title="$2"
    local msg="$3"
    if pgrep -x swaync >/dev/null || pgrep -x mako >/dev/null || pgrep -x dunst >/dev/null; then
        notify-send -u "$urgency" "$title" "$msg"
    elif [ "$urgency" = "critical" ]; then
        hyprctl notify 0 10000 "rgb(ff0000)" "$title: $msg"
    fi
}

# ------------------------------------------------------------------------------
# 1. PARSE SOURCES & SYNC
# ------------------------------------------------------------------------------
SEARCH_PATHS=()

# JSON Validation
if [ -f "$SOURCES_FILE" ]; then
    if ! jq -e . "$SOURCES_FILE" >/dev/null 2>&1; then
        smart_notify "critical" "Wallpaper Error" "JSON format error! Check brackets/commas."
    fi
fi

if [ ! -f "$SOURCES_FILE" ]; then
    SEARCH_PATHS+=("$HOME/Pictures/wallpapers")
else
    # Read JSON
    while IFS= read -r entry; do
        entry="${entry/#\~/$HOME}" # Expand Tilde

        # URL Handling
        if [[ "$entry" =~ ^https?:// ]]; then
            filename=$(basename "$entry")
            clean_filename=$(echo "$filename" | cut -d? -f1)
            local_target="$NET_CACHE_DIR/$clean_filename"
            
            if [ ! -f "$local_target" ]; then
                smart_notify "low" "Wallpaper Sync" "Downloading: $clean_filename..."
                
                if curl -sL "$entry" -o "$local_target"; then
                    # Check if valid image or video
                    mime_type=$(file -b --mime-type "$local_target")
                    if [[ "$mime_type" != image/* && "$mime_type" != video/* ]]; then
                        rm "$local_target"
                        smart_notify "critical" "Sync Error" "Invalid media: $clean_filename ($mime_type)"
                    fi
                fi
            fi
        
        # Local Folder/File
        elif [ -d "$entry" ]; then
            SEARCH_PATHS+=("$entry")
        elif [ -f "$entry" ]; then
            SEARCH_PATHS+=("$entry")
        fi
    done < <(jq -r '.[]' "$SOURCES_FILE")
    
    SEARCH_PATHS+=("$NET_CACHE_DIR")
fi

# ------------------------------------------------------------------------------
# 2. GENERATE FILE LIST
# ------------------------------------------------------------------------------
shopt -s nullglob

# Updated FIND logic to include MP4/MKV/WEBM
mapfile -t FILES < <(find "${SEARCH_PATHS[@]}" -type f \( \
    -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.png" -o -iname "*.webp" -o -iname "*.gif" \
    -o -iname "*.mp4" -o -iname "*.mkv" -o -iname "*.webm" \
\) 2>/dev/null | sort)

if [ ${#FILES[@]} -eq 0 ]; then
    smart_notify "critical" "Wallpaper Error" "No media found in sources."
    exit 1
fi

# ------------------------------------------------------------------------------
# 3. BUILD ROFI INPUT (OPTIMIZED)
# ------------------------------------------------------------------------------
# Build input using faster method - skip thumbnails that don't exist yet
# They'll be generated after selection
for file in "${FILES[@]}"; do
    filename=$(basename "$file")
    hash=$(echo -n "$file" | md5sum | awk '{print $1}')
    thumb="$THUMB_CACHE_DIR/$hash.jpg"

    # Use cached thumbnail if available, otherwise use original file (rofi handles it)
    if [ -f "$thumb" ]; then
        icon="$thumb"
    else
        icon="$file"
    fi

    # Output directly (faster than string concatenation)
    echo -e "${filename}\0icon\x1f${icon}"
done > /tmp/rofi_wallpaper_input_$$
ROFI_INPUT_FILE="/tmp/rofi_wallpaper_input_$$"

# ------------------------------------------------------------------------------
# 3.5. BACKGROUND THUMBNAIL GENERATION (runs while rofi is open)
# ------------------------------------------------------------------------------
# Generate missing thumbnails in background so they're ready next time
generate_missing_thumbs() {
    for file in "${FILES[@]}"; do
        hash=$(echo -n "$file" | md5sum | awk '{print $1}')
        thumb="$THUMB_CACHE_DIR/$hash.jpg"

        if [ ! -f "$thumb" ]; then
            # Quick check by extension first (much faster than `file` command)
            if [[ "$file" =~ \.(mp4|mkv|webm|MOV|avi)$ ]]; then
                ffmpeg -y -ss 00:00:01 -i "$file" -vframes 1 -q:v 2 -vf "scale=300:-1" "$thumb" >/dev/null 2>&1
            elif [[ "$file" =~ \.(jpg|jpeg|png|webp|gif|bmp)$ ]]; then
                convert "$file[0]" -resize 300x -strip -quality 80 "$thumb" >/dev/null 2>&1
            fi
        fi
    done
}
generate_missing_thumbs &

# ------------------------------------------------------------------------------
# 4. LAUNCH ROFI
# ------------------------------------------------------------------------------
SELECTED_INDEX=$(cat "$ROFI_INPUT_FILE" | rofi -dmenu \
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

# Cleanup temp file
rm -f "$ROFI_INPUT_FILE"

# ------------------------------------------------------------------------------
# 5. PROCESS
# ------------------------------------------------------------------------------
if [[ "$SELECTED_INDEX" =~ ^[0-9]+$ ]]; then
    FULL_PATH="${FILES[$SELECTED_INDEX]}"
    if [ -f "$FULL_PATH" ]; then
        $SCRIPT_APPLY "$FULL_PATH"
        
        # Post-Select Cache Update (Future Proofing)
        hash=$(echo -n "$FULL_PATH" | md5sum | awk '{print $1}')
        thumb="$THUMB_CACHE_DIR/$hash.jpg"
        if [ ! -f "$thumb" ]; then
            mime=$(file -b --mime-type "$FULL_PATH")
            if [[ "$mime" == video/* ]]; then
                 ffmpeg -y -ss 00:00:01 -i "$FULL_PATH" -vframes 1 -q:v 2 -vf "scale=300:-1" "$thumb" >/dev/null 2>&1 &
            else
                 convert "$FULL_PATH[0]" -resize 300x -strip -quality 80 "$thumb" &
            fi
        fi
    else
        smart_notify "critical" "Error" "File not found."
    fi
fi
