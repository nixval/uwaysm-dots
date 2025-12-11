#!/bin/bash

# ==============================================================================
# HYPRLAND BLUR ADJUSTER (WITH SLIDER NOTIFICATION)
# ==============================================================================
# Usage: ./change_blur.sh {size|passes} {up|down}
# ==============================================================================

CONFIG_FILE="$HOME/.config/hypr/configs/generated/blur.conf"

# 1. Validate Arguments & Set Constants
MODE=$1
ACTION=$2

if [[ -z "$MODE" || -z "$ACTION" ]]; then
    echo "Usage: $0 {size|passes} {up|down}"
    exit 1
fi

# Define specific constraints based on mode
case $MODE in
    size)
        HYPR_VAR="decoration:blur:size"
        STEP=1
        MAX_VAL=20  # Arbitrary max for slider calculation
        MIN_VAL=0
        NAME="Blur Size"
        ;;
    passes)
        HYPR_VAR="decoration:blur:passes"
        STEP=1
        MAX_VAL=10  # High passes are expensive, capping at 10 for slider
        MIN_VAL=0
        NAME="Blur Passes"
        ;;
    *)
        echo "Invalid mode. Use 'size' or 'passes'."
        exit 1
        ;;
esac

# Ensure config file exists
if [ ! -f "$CONFIG_FILE" ]; then
    touch "$CONFIG_FILE"
fi

# 2. Get Current Value (Runtime)
# Use jq to extract the integer value safely
CURRENT_VAL=$(hyprctl getoption "$HYPR_VAR" -j | jq '.int')

# Default fallback if 0 or empty (safety net)
if [[ -z "$CURRENT_VAL" ]]; then
    CURRENT_VAL=0
fi

# 3. Calculate New Value
if [ "$ACTION" == "up" ]; then
    NEW_VAL=$((CURRENT_VAL + STEP))
    if [ "$NEW_VAL" -gt "$MAX_VAL" ]; then
        NEW_VAL=$MAX_VAL
    fi
elif [ "$ACTION" == "down" ]; then
    NEW_VAL=$((CURRENT_VAL - STEP))
    if [ "$NEW_VAL" -lt "$MIN_VAL" ]; then
        NEW_VAL=$MIN_VAL
    fi
else
    echo "Usage: $0 {size|passes} {up|down}"
    exit 1
fi

# 4. Apply Changes (Runtime)
hyprctl keyword "$HYPR_VAR" "$NEW_VAL"

# 5. Persist Changes (File)
# Check if the specific property exists in the file
if grep -q "$HYPR_VAR" "$CONFIG_FILE"; then
    # Update existing line using a separator that won't conflict with key names
    sed -i "s|^$HYPR_VAR.*|$HYPR_VAR = $NEW_VAL|g" "$CONFIG_FILE"
else
    # Append if not found
    echo "$HYPR_VAR = $NEW_VAL" >> "$CONFIG_FILE"
fi

# 6. Notification with Slider
# Logic: Calculate percentage for the progress bar (Value / Max * 100)
# Use integer arithmetic
PERCENTAGE=$(( (NEW_VAL * 100) / MAX_VAL ))

notify-send -u low -t 1000 \
    -h string:x-canonical-private-synchronous:blur_notify \
    -h int:value:"$PERCENTAGE" \
    "$NAME" "Value: $NEW_VAL / $MAX_VAL"
