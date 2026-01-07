#!/usr/bin/env bash
# =============================================================================
# Clipboard Manager Script
# =============================================================================

case "$1" in
    wipe)
        # Wipe clipboard history
        cliphist wipe
        notify-send -u low "Clipboard" "History wiped"
        ;;
    list)
        # Show clipboard history
        cliphist list | rofi -dmenu -p "Clipboard" | cliphist decode | wl-copy
        ;;
    clear)
        # Clear current clipboard
        wl-copy --clear
        notify-send -u low "Clipboard" "Cleared"
        ;;
    *)
        # Default: show list and decode
        cliphist list | rofi -dmenu -p "Clipboard" | cliphist decode | wl-copy
        ;;
esac
