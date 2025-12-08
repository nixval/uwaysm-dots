#!/bin/bash

# Definition of state file
HYPRGAMEMODE="$HOME/.cache/gamemode.lock"
WALLPAPER_CACHE="$HOME/.cache/current_wallpaper"

if [ -f "$HYPRGAMEMODE" ]; then
    # -- DEACTIVATE GAMEMODE --
    
    # 1. Restore Hyprland defaults (reloads config file, resetting animations/decorations)
    hyprctl reload
    
    # 2. Restart Waybar
    # Check if waybar is running, if not start it
    if ! pgrep -x "waybar" > /dev/null; then
        waybar &
    fi

    # 3. Restore Wallpaper
    # Restarts swww-daemon and applies the last used wallpaper
    swww-daemon &
    sleep 0.5
    if [ -f "$WALLPAPER_CACHE" ]; then
        swww img "$(cat "$WALLPAPER_CACHE")" --transition-type none
    fi
    
    # 4. Remove lock file & Notify
    rm "$HYPRGAMEMODE"
    hyprctl notify 1 3000 0 "Gamemode Deactivated"
    
else
    # -- ACTIVATE GAMEMODE --
    
    # 1. Create lock file
    touch "$HYPRGAMEMODE"
    
    # 2. Optimize Hyprland (Batch execution for atomic update)
    # Disabling animations, blur, shadows, and rounding for performance
    hyprctl --batch "\
        keyword animations:enabled 0;\
        keyword decoration:drop_shadow 0;\
        keyword decoration:blur:enabled 0;\
        keyword decoration:rounding 0;\
        keyword general:gaps_in 0;\
        keyword general:gaps_out 0;\
        keyword general:border_size 1;\
        keyword decoration:active_opacity 1.0;\
        keyword decoration:inactive_opacity 1.0"
    
    # 3. Kill resource hogs
    killall waybar
    
    # 4. Stop Wallpaper Daemon (Saves VRAM/RAM)
    # We kill swww-daemon completely. The background might freeze or turn black.
    swww kill
    
    # 5. Notify
    hyprctl notify 1 3000 0 "Gamemode Activated: Max Performance"
fi
