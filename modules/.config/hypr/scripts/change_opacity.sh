#!/bin/bash

# ==============================================================================
# HYPRLAND OPACITY ADJUSTER (FLAGS + SMART DEBOUNCE)
# ==============================================================================
# Usage: 
#   Keybinds: ./change_opacity.sh --inc  OR  ./change_opacity.sh --dec
#   Waybar:   ./change_opacity.sh --inc --fast
# ==============================================================================

CONFIG_FILE="$HOME/.config/hypr/generated/opacity.conf"

# ------------------------------------------------------------------------------
# 1. BACKGROUND WORKER (The "Delayed Save" Logic)
# ------------------------------------------------------------------------------
# This block is internal. It runs when the script spawns itself in background.
if [ "$1" == "--save-worker" ]; then
    NEW_VAL=$2
    # Wait for 2 seconds. If user acts again, this process gets killed.
    sleep 2
    
    # Ensure config file exists
    if [ ! -f "$CONFIG_FILE" ]; then touch "$CONFIG_FILE"; fi
    
    # Write to disk
    echo "decoration:active_opacity=$NEW_VAL" > "$CONFIG_FILE"
    echo "decoration:inactive_opacity=$NEW_VAL" >> "$CONFIG_FILE"
    exit 0
fi

# ------------------------------------------------------------------------------
# 2. ARGUMENT PARSING
# ------------------------------------------------------------------------------
DIRECTION=""
FAST_MODE="false"

# Loop through all arguments
while [[ "$#" -gt 0 ]]; do
    case $1 in
        --inc) DIRECTION="up" ;;
        --dec) DIRECTION="down" ;;
        --fast) FAST_MODE="true" ;;
        *) echo "Unknown parameter: $1"; exit 1 ;;
    esac
    shift
done

# Validation
if [ -z "$DIRECTION" ]; then
    echo "Usage: $0 --inc | --dec [--fast]"
    exit 1
fi

# ------------------------------------------------------------------------------
# 3. CALCULATE VALUE
# ------------------------------------------------------------------------------
STEP=0.1
MIN=0.2
MAX=1.0

# Get current active opacity
CURRENT=$(hyprctl getoption decoration:active_opacity -j | jq '.float')

# Calculate new opacity
if [ "$DIRECTION" == "up" ]; then
    NEW=$(echo "$CURRENT + $STEP" | bc)
else
    NEW=$(echo "$CURRENT - $STEP" | bc)
fi

# Clamp values
if (( $(echo "$NEW > $MAX" | bc -l) )); then
    NEW=$MAX
elif (( $(echo "$NEW < $MIN" | bc -l) )); then
    NEW=$MIN
fi

# ------------------------------------------------------------------------------
# 4. APPLY CHANGES (RUNTIME)
# ------------------------------------------------------------------------------
# Apply immediately for instant visual feedback
hyprctl keyword decoration:active_opacity $NEW
hyprctl keyword decoration:inactive_opacity $NEW

# ------------------------------------------------------------------------------
# 5. HANDLE PERSISTENCE (SMART DEBOUNCE)
# ------------------------------------------------------------------------------

if [ "$FAST_MODE" == "true" ]; then
    # WAYBAR MODE:
    # 1. Kill previous pending worker (Reset timer)
    pkill -f "change_opacity.sh --save-worker"
    
    # 2. Spawn new worker to save after delay
    nohup "$0" --save-worker "$NEW" >/dev/null 2>&1 &
    
    # 3. Exit immediately to prevent freeze
    exit 0
else
    # KEYBIND MODE (Normal):
    # Save immediately
    if [ ! -f "$CONFIG_FILE" ]; then touch "$CONFIG_FILE"; fi
    echo "decoration:active_opacity=$NEW" > "$CONFIG_FILE"
    echo "decoration:inactive_opacity=$NEW" >> "$CONFIG_FILE"
    
    # Send Notification
    PERCENTAGE=$(echo "$NEW * 100" | bc | cut -d'.' -f1)
    notify-send -u low -t 1000 \
        -h string:x-canonical-private-synchronous:opacity_notify \
        -h int:value:"$PERCENTAGE" \
        "Opacity" "Level: $NEW"
fi
