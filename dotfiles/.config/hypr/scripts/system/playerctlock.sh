#!/usr/bin/env bash

# -- Media Player Logic for Hyprlock --

# $1 arguments:
# --title  : Print "Title - Artist" (truncated to 50 chars)
# --status : Print icon for Playing (⏸) or Paused (▶)
# --art    : (Optional) Placeholder for album art logic

if [ "$1" == "--title" ]; then
    # Get metadata, mute errors if no player found
    TEXT=$(playerctl metadata --format "{{title}} - {{artist}}" 2>/dev/null)
    
    if [ -z "$TEXT" ]; then
        echo "" # Return empty if nothing playing
    else
        # Truncate text to avoid breaking the UI on small screens
        echo "${TEXT:0:50}..." 
    fi

elif [ "$1" == "--status" ]; then
    STATUS=$(playerctl status 2>/dev/null)
    
    if [ "$STATUS" == "Playing" ]; then
        echo "⏸" # Pause Icon (Nerd Font)
    elif [ "$STATUS" == "Paused" ]; then
        echo "▶" # Play Icon (Nerd Font)
    else
        echo "" # Empty if stopped
    fi
fi

# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
