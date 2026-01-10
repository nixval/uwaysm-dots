#!/usr/bin/env bash

# -----------------------------------------------------------------------------
# Matugen Scheme Selector (Reloads Current Theme)
# -----------------------------------------------------------------------------

# Get script directory (portable)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

CACHE_TYPE="$HOME/.cache/matugen_type"
CACHE_WALLPAPER="$HOME/.cache/current_wallpaper.png"
SCRIPT_APPLY="$SCRIPT_DIR/theme_apply.sh"

# 1. Define Types
declare -A TYPES
TYPES=(
    ["1. Tonal Spot (Default)"]="scheme-tonal-spot"
    ["2. Fruit Salad (Vibrant)"]="scheme-fruit-salad"
    ["3. Expressive (Contrast)"]="scheme-expressive"
    ["4. Fidelity (Accurate)"]="scheme-fidelity"
    ["5. Rainbow"]="scheme-rainbow"
    ["6. Neutral"]="scheme-neutral"
    ["7. Monochrome"]="scheme-monochrome"
    ["8. Content"]="scheme-content"
)

# 2. Rofi Selection
ROFI_LIST=$(printf "%s\n" "${!TYPES[@]}" | sort)

SELECTED_KEY=$(echo "$ROFI_LIST" | rofi -dmenu \
    -p "Color Scheme" \
    -i \
    -theme-str 'window {width: 400px;} listview {lines: 8;}' \
)

# 3. Apply Selection
if [ -n "$SELECTED_KEY" ]; then
    SELECTED_TYPE="${TYPES[$SELECTED_KEY]}"
    
    # Save selection
    echo "$SELECTED_TYPE" > "$CACHE_TYPE"
    
    notify-send -u low "Matugen" "Applying $SELECTED_KEY..."
    
    # RELOAD CURRENT THEME
    # Check if cache exists, otherwise try to find original from swww query (fallback)
    if [ -f "$CACHE_WALLPAPER" ]; then
        # This calls wallpaper/theme_apply.sh with the cache file.
        # The new wallpaper/theme_apply.sh logic handles this safely without deleting it.
        uwsm app -- "$SCRIPT_APPLY" "$CACHE_WALLPAPER"
    else
        notify-send -u critical "Error" "No active wallpaper found. Please set a wallpaper first."
    fi
fi


# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
