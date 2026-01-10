#!/usr/bin/env bash

# ==============================================================================
# WALLPAPER RESTORE SCRIPT (Startup)
# ==============================================================================
# Restores the last used wallpaper backend and wallpaper on login
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

CACHE_DIR="$HOME/.cache"
LAST_BACKEND_FILE="$CACHE_DIR/last_backend"
LAST_WALLPAPER_FILE="$CACHE_DIR/last_wallpaper"
SCRIPT_BACKEND="$SCRIPT_DIR/wallpaper_backend.sh"
DEFAULT_WALLPAPER="$HOME/Pictures/wallpapers/Under_Starlit_Sky.png"

# Source backend library
if [ -f "$SCRIPT_BACKEND" ]; then
    source "$SCRIPT_BACKEND"
fi

# Check if we have saved state
if [ -f "$LAST_BACKEND_FILE" ] && [ -f "$LAST_WALLPAPER_FILE" ]; then
    LAST_BACKEND=$(cat "$LAST_BACKEND_FILE")
    LAST_WALLPAPER=$(cat "$LAST_WALLPAPER_FILE")

    # Verify the wallpaper file still exists
    if [ -f "$LAST_WALLPAPER" ]; then
        # Start the appropriate daemon based on saved backend
        case "$LAST_BACKEND" in
            awww)
                if command -v awww &>/dev/null; then
                    awww-daemon &
                    sleep 0.5
                    awww img "$LAST_WALLPAPER" --transition-type none
                fi
                ;;
            swww)
                if command -v swww &>/dev/null; then
                    swww-daemon &
                    sleep 0.5
                    swww img "$LAST_WALLPAPER" --transition-type none
                fi
                ;;
            hyprpaper)
                if command -v hyprpaper &>/dev/null; then
                    hyprpaper &
                    sleep 0.5
                    hyprctl hyprpaper preload "$LAST_WALLPAPER"
                    hyprctl hyprpaper wallpaper ",$LAST_WALLPAPER"
                fi
                ;;
            mpvpaper)
                # Videos need monitor info, skip restore for mpvpaper on startup
                # It will be set when user selects it
                :
                ;;
        esac
    fi
fi
