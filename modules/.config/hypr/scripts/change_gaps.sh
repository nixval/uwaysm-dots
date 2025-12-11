#!/bin/bash

# ==============================================================================
# HYPRLAND GAPS ADJUSTER (WITH SLIDER NOTIFICATION)
# ==============================================================================
# Usage: ./change_gaps.sh {in|out} {up|down}
# ==============================================================================

CONFIG_FILE="$HOME/.config/hypr/configs/generated/gaps.conf"
STEP=2
MIN_GAPS=0
MAX_GAPS=100

# 1. Initialize config if missing
if [ ! -f "$CONFIG_FILE" ]; then
    touch "$CONFIG_FILE"
    echo "general:gaps_in = 5" >> "$CONFIG_FILE"
    echo "general:gaps_out = 10" >> "$CONFIG_FILE"
fi

TYPE=$1
ACTION=$2

if [[ "$TYPE" != "in" && "$TYPE" != "out" ]]; then
    echo "Error: Type must be 'in' or 'out'"
    exit 1
fi

# 2. Get Current Value
CURRENT=$(hyprctl getoption general:gaps_$TYPE -j | jq '.int')

if [ -z "$CURRENT" ] || [ "$CURRENT" == "null" ]; then
    CURRENT=$(grep "general:gaps_$TYPE" "$CONFIG_FILE" | awk -F '=' '{print $2}' | xargs)
    if [ -z "$CURRENT" ]; then
        CURRENT=5
    fi
fi

# 3. Calculate New Value
if [ "$ACTION" == "up" ]; then
    NEW_VAL=$((CURRENT + STEP))
    if [ "$NEW_VAL" -gt "$MAX_GAPS" ]; then NEW_VAL=$MAX_GAPS; fi
elif [ "$ACTION" == "down" ]; then
    NEW_VAL=$((CURRENT - STEP))
    if [ "$NEW_VAL" -lt "$MIN_GAPS" ]; then NEW_VAL=$MIN_GAPS; fi
else
    echo "Usage: $0 {in|out} {up|down}"
    exit 1
fi

# 4. Apply Changes (Runtime)
hyprctl keyword general:gaps_$TYPE $NEW_VAL

# 5. Persist Changes (File)
if grep -q "general:gaps_$TYPE" "$CONFIG_FILE"; then
    sed -i "s|^general:gaps_$TYPE.*|general:gaps_$TYPE = $NEW_VAL|g" "$CONFIG_FILE"
else
    echo "general:gaps_$TYPE = $NEW_VAL" >> "$CONFIG_FILE"
fi

# 6. Notification with Slider
# Logic: Calculate percentage. Since MAX_GAPS is 100, the value is roughly the percentage.
# Formula: (Value / Max * 100)
PERCENTAGE=$(echo( (NEW_VAL * 100) / MAX_GAPS ))

notify-send -u low -t 1000 \
    -h string:x-canonical-private-synchronous:gaps_notify \
    -h int:value:"$PERCENTAGE" \
    "Gaps $TYPE" "Size: $NEW_VAL px"
