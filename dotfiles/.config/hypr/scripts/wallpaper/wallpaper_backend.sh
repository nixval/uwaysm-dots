#!/usr/bin/env bash

# ==============================================================================
# WALLPAPER BACKEND LIBRARY (Refined)
# ==============================================================================
# Function: Detects installed tools and selects the best one.
# Priority (Image): awww > swww > hyprpaper
# Priority (Video): mpvpaper
# ==============================================================================

# Cache files
CACHE_DIR="$HOME/.cache"
LAST_BACKEND_FILE="$CACHE_DIR/last_backend"
LAST_WALLPAPER_FILE="$CACHE_DIR/last_wallpaper"

# Helper: Smart Notification
# Only sends notify-send if a daemon is running.
# Falls back to hyprctl notify only for CRITICAL errors.
smart_notify() {
    local urgency="$1"
    local title="$2"
    local msg="$3"

    if pgrep -x swaync >/dev/null || pgrep -x mako >/dev/null || pgrep -x dunst >/dev/null; then
        notify-send -u "$urgency" "$title" "$msg"
    elif [ "$urgency" = "critical" ]; then
        # Fallback for critical errors using Hyprland's internal notification
        hyprctl notify 0 10000 "rgb(ff0000)" "$title: $msg"
    fi
}

# Save current backend and wallpaper to cache
save_wallpaper_state() {
    local backend="$1"
    local wallpaper="$2"
    echo "$backend" > "$LAST_BACKEND_FILE"
    echo "$wallpaper" > "$LAST_WALLPAPER_FILE"
}

set_wallpaper_backend() {
    local FILE="$1"
    local MONITOR="$2"

    # 1. Check File Type
    local MIME=$(file -b --mime-type "$FILE")
    local IS_VIDEO=false
    if [[ "$MIME" == video/* ]]; then IS_VIDEO=true; fi

    # 2. Check Installed Applications
    local HAS_AWWW=false; command -v awww &>/dev/null && HAS_AWWW=true
    local HAS_SWWW=false; command -v swww &>/dev/null && HAS_SWWW=true
    local HAS_HYPRPAPER=false; command -v hyprpaper &>/dev/null && HAS_HYPRPAPER=true
    local HAS_MPVPAPER=false; command -v mpvpaper &>/dev/null && HAS_MPVPAPER=true

    # 3. Validation: No tools at all?
    if [ "$HAS_AWWW" = false ] && [ "$HAS_SWWW" = false ] && [ "$HAS_HYPRPAPER" = false ] && [ "$HAS_MPVPAPER" = false ]; then
        smart_notify "critical" "Wallpaper Error" "No backend found! Install: awww, swww, hyprpaper, or mpvpaper."
        exit 1
    fi

    # --------------------------------------------------------------------------
    # EXECUTION
    # --------------------------------------------------------------------------

    if [ "$IS_VIDEO" = true ]; then
        # --- VIDEO MODE ---
        if [ "$HAS_MPVPAPER" = true ]; then
            # Kill image daemons (Save RAM)
            pkill awww-daemon 2>/dev/null
            pkill swww-daemon 2>/dev/null
            pkill hyprpaper 2>/dev/null

            # Kill previous mpvpaper instance to refresh
            pkill mpvpaper 2>/dev/null

            # Run mpvpaper with loop and no audio
            mpvpaper -o "no-audio loop" "$MONITOR" "$FILE" &

            # Save state
            save_wallpaper_state "mpvpaper" "$FILE"
        else
            smart_notify "critical" "Wallpaper Error" "Video file selected but 'mpvpaper' is not installed."
            return 1
        fi

    else
        # --- IMAGE/GIF MODE ---
        pkill mpvpaper 2>/dev/null # Kill video player immediately

        if [ "$HAS_AWWW" = true ]; then
            # PRIORITY 1: AWWW
            pgrep -x awww-daemon >/dev/null || awww-daemon &
            pkill swww-daemon 2>/dev/null
            pkill hyprpaper 2>/dev/null

            awww img "$FILE" --transition-type grow --transition-pos 0.854,0.977 --transition-duration 1

            # Save state
            save_wallpaper_state "awww" "$FILE"

        elif [ "$HAS_SWWW" = true ]; then
            # PRIORITY 2: SWWW
            if ! swww query >/dev/null 2>&1; then
                swww-daemon &
                # Wait for daemon to be ready
                sleep 0.5
            fi
            pkill awww-daemon 2>/dev/null
            pkill hyprpaper 2>/dev/null

            swww img "$FILE" --transition-type grow --transition-pos 0.854,0.977 --transition-step 90

            # Save state
            save_wallpaper_state "swww" "$FILE"

        elif [ "$HAS_HYPRPAPER" = true ]; then
            # PRIORITY 3: HYPRPAPER
            pgrep -x hyprpaper >/dev/null || hyprpaper &
            pkill awww-daemon 2>/dev/null
            pkill swww-daemon 2>/dev/null

            hyprctl hyprpaper unload all
            hyprctl hyprpaper preload "$FILE"
            hyprctl hyprpaper wallpaper ",$FILE"

            # Save state
            save_wallpaper_state "hyprpaper" "$FILE"
        fi
    fi
}
