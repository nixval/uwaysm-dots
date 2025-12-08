#!/bin/bash

# -- CONFIGURATION --
HYPRWORKMODE="$HOME/.cache/workmode.lock"
WALLPAPER_CACHE="$HOME/.cache/current_wallpaper"

if [ -f "$HYPRWORKMODE" ]; then
    # ==============================================================================
    # DEACTIVATE WORKMODE (Return to Normal)
    # ==============================================================================
    
    # 1. Restore Hyprland Config
    hyprctl reload
    
    # 2. Smart Bar Restore
    # Check if 'quickshell' or 'dms' is running.
    # If they are running, we assume the user is using them instead of Waybar.
    # if pgrep -x "quickshell" > /dev/null || pgrep -x "dms" > /dev/null; then
    #     # Do nothing. Keep Waybar dead to avoid conflict/overlay.
    #     : 
    # else
        # Only restart Waybar if no alternative shell is found
        if ! pgrep -x "waybar" > /dev/null; then
            waybar &
        fi
    

    # 3. Restore Notifications
    dunstctl set-paused false

    # 4. Restore Wallpaper
    if ! pgrep -x "swww-daemon" > /dev/null; then
        swww-daemon &
        sleep 1
    fi
    
    if [ -f "$WALLPAPER_CACHE" ]; then
        swww img "$(cat "$WALLPAPER_CACHE")" --transition-type grow --transition-step 90
    fi

    # 5. Cleanup
    rm "$HYPRWORKMODE"
    hyprctl notify 1 3000 0 "Workmode Deactivated"

else
    # ==============================================================================
    # ACTIVATE WORKMODE (Enter the Void)
    # ==============================================================================
    
    # 1. Create Lockfile
    touch "$HYPRWORKMODE"
    
    # 2. Silence Notifications
    dunstctl set-paused true
    
    # 3. Kill Visuals (Bars & Shells)
    # Kill everything to ensure total focus
    killall waybar
    killall quickshell
    killall dms
    
    # 4. Set Wallpaper to Pitch Black
    if ! pgrep -x "swww-daemon" > /dev/null; then
        swww-daemon &
        sleep 0.5
    fi
    swww clear 000000
    
    # 5. Hyprland Extreme Overrides (No Anim, No Transparancy, No Gaps)
    hyprctl --batch "\
        keyword decoration:dim_inactive 0;\
        keyword decoration:blur:enabled 0;\
        keyword decoration:drop_shadow 0;\
        keyword decoration:rounding 0;\
        keyword decoration:active_opacity 1.0;\
        keyword decoration:inactive_opacity 1.0;\
        keyword animations:enabled 0;\
        keyword general:gaps_in 0;\
        keyword general:gaps_out 0;\
        keyword general:border_size 1;\
        keyword general:col.active_border rgba(333333ff);\
        keyword general:col.inactive_border rgba(000000ff)"

    # 6. Notify
    hyprctl notify 1 3000 0 "Workmode: Focus."
fi
