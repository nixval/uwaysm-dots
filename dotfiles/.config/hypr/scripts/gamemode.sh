#!/bin/bash

# ==============================================================================
# GAMEMODE TOGGLE (MAX PERFORMANCE)
# ==============================================================================
# Context: Disables all eye-candy and stops non-essential services via systemd.
# ==============================================================================

HYPRGAMEMODE="$HOME/.cache/gamemode.lock"
WALLPAPER_CACHE="$HOME/.cache/current_wallpaper"

if [ -f "$HYPRGAMEMODE" ]; then
    # -- DEACTIVATE GAMEMODE --
    
    # 1. Reload Hyprland (Restores config values)
    hyprctl reload
    
    # 2. Restart Services via Systemd (UWSM standard)
    # Reloading/Restarting Waybar to restore bar
    systemctl --user start waybar.service
    
    # 3. Restore Wallpaper (Swww)
    # Ensure daemon is up before sending img command
    if ! pgrep -x "swww-daemon" > /dev/null; then
        uwsm app -- swww-daemon &
        sleep 0.5
    fi

    if [ -f "$WALLPAPER_CACHE" ]; then
        swww img "$(cat "$WALLPAPER_CACHE")" --transition-type none
    fi
    
    # 4. Cleanup
    rm "$HYPRGAMEMODE"
    hyprctl notify 1 3000 0 "Gamemode Deactivated"
    
else
    # -- ACTIVATE GAMEMODE --
    
    touch "$HYPRGAMEMODE"
    
    # 1. Kill Resource Hogs
    # Stop Waybar service to save RAM/CPU
    systemctl --user stop waybar.service
    
    # Stop Wallpaper Daemon (Saves VRAM)
    pkill swww-daemon
    
    # 2. Hyprland Optimization (Batch)
    hyprctl --batch "\
        keyword animations:enabled 0;\
        keyword decoration:shadow:enabled 0;\
        keyword decoration:blur:enabled 0;\
        keyword decoration:rounding 0;\
        keyword general:gaps_in 0;\
        keyword general:gaps_out 0;\
        keyword general:border_size 1;\
        keyword decoration:active_opacity 1.0;\
        keyword decoration:inactive_opacity 1.0"
    
    # 3. Notify
    hyprctl notify 1 3000 0 "Gamemode Activated: Max Performance"
fi

# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
