#!/bin/bash

# ==============================================================================
# HYPRLAND OPACITY ADJUSTER (WITH SLIDER NOTIFICATION)
# ==============================================================================
# Arguments: "up" or "down"
# ==============================================================================

DIRECTION=$1
STEP=0.1
MIN=0.2
MAX=1.0

# 1. Get current active opacity
CURRENT=$(hyprctl getoption decoration:active_opacity -j | jq '.float')

# 2. Calculate new opacity using bc (Bash doesn't handle floats)
if [ "$DIRECTION" == "up" ]; then
    NEW=$(echo "$CURRENT + $STEP" | bc)
else
    NEW=$(echo "$CURRENT - $STEP" | bc)
fi

# 3. Clamp values (Limit max to 1.0 and min to 0.2)
if (( $(echo "$NEW > $MAX" | bc -l) )); then
    NEW=$MAX
elif (( $(echo "$NEW < $MIN" | bc -l) )); then
    NEW=$MIN
fi

# 4. Apply immediately for responsiveness
hyprctl keyword decoration:active_opacity $NEW
hyprctl keyword decoration:inactive_opacity $NEW

# 5. Write to file for persistence (saved in generated folder)
CONFIG_FILE="$HOME/.config/hypr/configs/generated/opacity.conf"
echo "decoration:active_opacity=$NEW" > "$CONFIG_FILE"
echo "decoration:inactive_opacity=$NEW" >> "$CONFIG_FILE"

# 6. Notification with Slider
# Logic: Convert float (0.x) to integer percentage (0-100) for the slider
# e.g., 0.9 * 100 = 90
PERCENTAGE=$(echo "$NEW * 100" | bc | cut -d'.' -f1)

notify-send -u low -t 1000 \
    -h string:x-canonical-private-synchronous:opacity_notify \
    -h int:value:"$PERCENTAGE" \
    "Opacity" "Level: $NEW"
