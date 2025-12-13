#!/bin/bash

# Check if hyprexpo plugin is loaded
if hyprctl plugins list | grep -q "hyprexpo"; then
    # Toggle the overview using the plugin dispatcher
    hyprctl dispatch hyprexpo:expo toggle
else
    # Fallback notification if plugin fails/missing
    notify-send -u critical "Overview Error" "Hyprexpo plugin is not loaded!"
    
    # Optional: Try to load it automatically
    hyprpm reload -n
fi


# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
