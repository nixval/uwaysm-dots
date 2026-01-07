#!/usr/bin/env bash
# =============================================================================
# Hyprland Screenshot Script
# =============================================================================
# Usage:
#   ./screenshot.sh full       - Fullscreen screenshot
#   ./screenshot.sh area       - Area selection screenshot
#   ./screenshot.sh window     - Active window screenshot
#   ./screenshot.sh monitor    - Current monitor screenshot
# =============================================================================

TIME=$(date +%Y%m%d_%H%M%S)
DIR="$HOME/Pictures/Screenshots"
mkdir -p "$DIR"

# Notification function
notify() {
    if command -v notify-send &>/dev/null; then
        notify-send -i "$1" -u low "$2" "$3"
    fi
}

case "$1" in
    full)
        FILE="$DIR/screenshot_full_${TIME}.png"
        if grim "$FILE"; then
            notify "camera" "Screenshot" "Full: $FILE"
            wl-copy < "$FILE"
        fi
        ;;
    area)
        FILE="$DIR/screenshot_area_${TIME}.png"
        if grim -g "$(slurp)" "$FILE"; then
            notify "camera" "Screenshot" "Area: $FILE"
            wl-copy < "$FILE"
        fi
        ;;
    window)
        FILE="$DIR/screenshot_window_${TIME}.png"
        ACTIVE_WINDOW=$(hyprctl activewindow -j | jq -r '.at')
        if grim -g "$ACTIVE_WINDOW" "$FILE"; then
            notify "camera" "Screenshot" "Window: $FILE"
            wl-copy < "$FILE"
        fi
        ;;
    monitor)
        FILE="$DIR/screenshot_monitor_${TIME}.png"
        FOCUSED_MONITOR=$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name' | slurp -r %o)
        if grim -g "$FOCUSED_MONITOR" "$FILE"; then
            notify "camera" "Screenshot" "Monitor: $FILE"
            wl-copy < "$FILE"
        fi
        ;;
    *)
        echo "Usage: $0 {full|area|window|monitor}"
        exit 1
        ;;
esac
