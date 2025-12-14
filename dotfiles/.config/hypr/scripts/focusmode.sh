#!/bin/bash

# ==============================================================================
# FOCUSMODE TOGGLE (DEEP FOCUS)
# ==============================================================================
# Context: Minimalist interface, no distractions (DND), no gaps.
# ==============================================================================

HYPRFOCUSMODE="$HOME/.cache/focusmode.lock"
WALLPAPER_CACHE="$HOME/.cache/current_wallpaper"

if [ -f "$HYPRFOCUSMODE" ]; then
    # -- DEACTIVATE FOCUSMODE --
    
    # 1. Restore Config
    hyprctl reload
    
    # 2. Restore Services
    systemctl --user start waybar.service
    
    swaync-client --dnd-off

    # 4. Restore Wallpaper
    if ! pgrep -x "swww-daemon" > /dev/null; then
        uwsm app -- swww-daemon &
        sleep 0.5
    fi
    
    if [ -f "$WALLPAPER_CACHE" ]; then
        swww img "$(cat "$WALLPAPER_CACHE")" --transition-type grow --transition-step 90
    fi

    rm "$HYPRFOCUSMODE"
    notify-send -u low "Normal Mode" "Focusmode Deactivated"

else
    # -- ACTIVATE FOCUSMODE --
    
    touch "$HYPRFOCUSMODE"
    
    # 1. Enable DND (SwayNC)
    swaync-client --dnd-on
    
    # 2. Stop Distractions
    systemctl --user stop waybar.service
    
    # 3. Set Black Background
    if ! pgrep -x "swww-daemon" > /dev/null; then
        uwsm app -- swww-daemon &
        sleep 0.5
    fi
    swww clear 000000
    
    # 4. Hyprland Focus Settings
    hyprctl --batch "\
        keyword decoration:dim_inactive 0;\
        keyword decoration:blur:enabled 0;\
        keyword decoration:shadow:enabled 0;\
        keyword decoration:rounding 0;\
        keyword decoration:active_opacity 1.0;\
        keyword decoration:inactive_opacity 1.0;\
        keyword animations:enabled 0;\
        keyword general:gaps_in 0;\
        keyword general:gaps_out 0;\
        keyword general:border_size 1;\
        keyword general:col.active_border rgba(333333ff);\
        keyword general:col.inactive_border rgba(000000ff)"

    notify-send -u low "Focus Mode" "Focusmode Activated"
fi


# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
