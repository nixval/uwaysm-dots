#!/bin/bash

# ==============================================================================
# HYPRLAND GAPS ADJUSTER (PRECISION 1PX)
# ==============================================================================

CONFIG_FILE="$HOME/.config/hypr/configs/generated/gaps.conf"
STEP=2
MIN_GAPS=0
MAX_GAPS=100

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

CURRENT=$(hyprctl getoption general:gaps_$TYPE -j | jq '.int')

if [ -z "$CURRENT" ] || [ "$CURRENT" == "null" ]; then
    CURRENT=$(grep "general:gaps_$TYPE" "$CONFIG_FILE" | awk -F '=' '{print $2}' | xargs)
    if [ -z "$CURRENT" ]; then
        CURRENT=5
    fi
fi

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

hyprctl keyword general:gaps_$TYPE $NEW_VAL

if grep -q "general:gaps_$TYPE" "$CONFIG_FILE"; then
    sed -i "s|^general:gaps_$TYPE.*|general:gaps_$TYPE = $NEW_VAL|g" "$CONFIG_FILE"
else
    echo "general:gaps_$TYPE = $NEW_VAL" >> "$CONFIG_FILE"
fi

notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:gaps_notify "Gaps $TYPE" "Size: $NEW_VAL px"
