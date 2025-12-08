#!/bin/bash

# ==============================================================================
# HYPRLAND BLUR ADJUSTER (PERSISTENT)
# ==============================================================================
# Usage: ./change_blur.sh {up|down}
# Context: Increases or decreases blur size and saves state.
# ==============================================================================

# File to store persistent blur configuration
CONFIG_FILE="$HOME/.config/hypr/configs/generated/blur.conf"

# Step size (how much to change blur per press)
STEP=2
# Maximum reasonable blur size (going too high kills GPU)
MAX_BLUR=20
# Minimum blur size
MIN_BLUR=0

# Ensure the config file exists
if [ ! -f "$CONFIG_FILE" ]; then
    touch "$CONFIG_FILE"
    echo "decoration:blur:size = 8" >> "$CONFIG_FILE"
fi

# 1. Get current blur size
# We use 'grep' first to safeguard against empty returns, defaulting to 8 if not found
CURRENT_SIZE=$(hyprctl getoption decoration:blur:size -j | jq '.int')

if [ -z "$CURRENT_SIZE" ]; then
    CURRENT_SIZE=8
fi

# 2. Calculate new size
if [ "$1" == "up" ]; then
    NEW_SIZE=$((CURRENT_SIZE + STEP))
    if [ "$NEW_SIZE" -gt "$MAX_BLUR" ]; then
        NEW_SIZE=$MAX_BLUR
    fi
elif [ "$1" == "down" ]; then
    NEW_SIZE=$((CURRENT_SIZE - STEP))
    if [ "$NEW_SIZE" -lt "$MIN_BLUR" ]; then
        NEW_SIZE=$MIN_BLUR
    fi
else
    echo "Usage: $0 {up|down}"
    exit 1
fi

# 3. Apply changes (Runtime)
hyprctl keyword decoration:blur:size $NEW_SIZE

# 4. Save changes (Persistence)
# We ensure 'enabled' is true if size > 0, just in case
if [ "$NEW_SIZE" -gt 0 ]; then
     # Update or append size
    if grep -q "decoration:blur:size" "$CONFIG_FILE"; then
        sed -i "s|^decoration:blur:size.*|decoration:blur:size = $NEW_SIZE|g" "$CONFIG_FILE"
    else
        echo "decoration:blur:size = $NEW_SIZE" >> "$CONFIG_FILE"
    fi
    # Ensure blur is enabled logic could be handled here or globally
else
    # If size is 0, save it as 0
    sed -i "s|^decoration:blur:size.*|decoration:blur:size = 0|g" "$CONFIG_FILE"
fi

# 5. Notification
notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:blur_notify "Blur Amount" "Size: $NEW_SIZE"
