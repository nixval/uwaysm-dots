#!/usr/bin/env bash
# =============================================================================
# Color Picker Script for Hyprland
# =============================================================================
# Usage:
#   color_picker.sh    - Pick color from screen
#   color_picker.sh save - Save to clipboard and file
# =============================================================================

CACHE_DIR="$HOME/.cache/colors"
mkdir -p "$CACHE_DIR"

pick_color() {
    # Pick color using hyprpicker
    COLOR=$(hyprpicker -n)

    if [ -z "$COLOR" ]; then
        exit 0
    fi

    # Copy to clipboard
    echo -n "$COLOR" | wl-copy

    # Save to cache
    echo "$COLOR" > "$CACHE_DIR/last_color"

    # Show notification with color preview
    if command -v notify-send &>/dev/null; then
        notify-send -u low "Color Picker" "$COLOR"
    fi

    # Output the color
    echo "$COLOR"
}

case "$1" in
    save)
        pick_color
        echo "$COLOR" >> "$CACHE_DIR/history.txt"
        ;;
    *)
        pick_color
        ;;
esac
