#!/bin/bash

# Arguments: "up" or "down"
DIRECTION=$1
STEP=0.1
MIN=0.2
MAX=1.0

# Get current active opacity
CURRENT=$(hyprctl getoption decoration:active_opacity -j | jq '.float')

# Calculate new opacity using bc
if [ "$DIRECTION" == "up" ]; then
    NEW=$(echo "$CURRENT + $STEP" | bc)
else
    NEW=$(echo "$CURRENT - $STEP" | bc)
fi

# Clamp values (Limit max to 1.0 and min to 0.2)
if (( $(echo "$NEW > $MAX" | bc -l) )); then
    NEW=$MAX
elif (( $(echo "$NEW < $MIN" | bc -l) )); then
    NEW=$MIN
fi

# Apply immediately for responsiveness
hyprctl keyword decoration:active_opacity $NEW
hyprctl keyword decoration:inactive_opacity $NEW

# Write to file for persistence (saved in generated folder)
CONFIG_FILE="$HOME/.config/hypr/configs/generated/opacity.conf"
echo "decoration:active_opacity=$NEW" > "$CONFIG_FILE"
echo "decoration:inactive_opacity=$NEW" >> "$CONFIG_FILE"

# Optional: Notify user
# notify-send -h string:x-canonical-private-synchronous:sys-notify -u low "Opacity: $NEW"
