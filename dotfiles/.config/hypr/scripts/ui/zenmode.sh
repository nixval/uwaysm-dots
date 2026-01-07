#!/usr/bin/env bash
# Path: scripts/ui/zenmode.sh

# --- PATH RESOLUTION (Standardized) ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
STATE_FILE="$REPO_ROOT/generated/zenmode.state"

# Ensure State File exists
if [ ! -f "$STATE_FILE" ]; then echo "0" > "$STATE_FILE"; fi
STATE=$(cat "$STATE_FILE")

# --- TOGGLE LOGIC ---
if [ "$STATE" -eq 0 ]; then
    # [ ENABLE ZEN MODE ]
    echo "1" > "$STATE_FILE"
    
    # 1. Zero Gaps & Borders (Universal - Works for everyone)
    hyprctl keyword general:gaps_in 0
    hyprctl keyword general:gaps_out 0
    hyprctl keyword decoration:rounding 0
    hyprctl keyword general:border_size 0
    
    # 2. Bar Toggle (Optional / User Configurable)
    # Most bars (Waybar, Ironbar, Eww) support SIGUSR1 to toggle visibility without killing the process.
    # We try to send the signal to common bars. If they aren't running, nothing happens (safe).
    killall -SIGUSR1 waybar 2>/dev/null
    # killall -SIGUSR1 eww 2>/dev/null
    # killall -SIGUSR1 ags 2>/dev/null

    notify-send -u low "Zen Mode" "ENABLED"

else
    # [ DISABLE ZEN MODE ]
    echo "0" > "$STATE_FILE"
    
    # 1. Restore Bar Visibility
    killall -SIGUSR1 waybar 2>/dev/null
    # killall -SIGUSR1 eww 2>/dev/null
    # killall -SIGUSR1 ags 2>/dev/null
    
    # 2. Restore Visuals
    # Reloading config is the safest way to restore user's preferred gaps/rounding
    hyprctl reload
    
    notify-send -u low "Zen Mode" "DISABLED"
fi
