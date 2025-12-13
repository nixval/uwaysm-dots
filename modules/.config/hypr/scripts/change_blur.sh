#!/bin/bash

# ==============================================================================
# HYPRLAND BLUR ADJUSTER (ROBUST VERSION)
# ==============================================================================
# Supports both:
#   New: ./change_blur.sh --size --inc [--fast]
#   Old: ./change_blur.sh size up
# ==============================================================================

CONFIG_FILE="$HOME/.config/hypr/generated/blur.conf"
SELF_PATH=$(realpath "$0") # Get absolute path to prevent spawn errors

# ------------------------------------------------------------------------------
# 1. BACKGROUND WORKER (Delayed Save Logic)
# ------------------------------------------------------------------------------
if [ "$1" == "--save-worker" ]; then
    HYPR_VAR=$2
    NEW_VAL=$3
    
    # Wait for 2 seconds (Debounce)
    sleep 2
    
    # Ensure config file exists
    if [ ! -f "$CONFIG_FILE" ]; then touch "$CONFIG_FILE"; fi
    
    # Write to file
    if grep -q "$HYPR_VAR" "$CONFIG_FILE"; then
        sed -i "s|^$HYPR_VAR.*|$HYPR_VAR = $NEW_VAL|g" "$CONFIG_FILE"
    else
        echo "$HYPR_VAR = $NEW_VAL" >> "$CONFIG_FILE"
    fi
    exit 0
fi

# ------------------------------------------------------------------------------
# 2. HYBRID ARGUMENT PARSING
# ------------------------------------------------------------------------------
MODE=""
DIRECTION=""
FAST_MODE="false"

# Helper to check arguments
parse_args() {
    while [[ "$#" -gt 0 ]]; do
        case $1 in
            --size|size)     MODE="size" ;;
            --passes|passes) MODE="passes" ;;
            --inc|up)        DIRECTION="up" ;;
            --dec|down)      DIRECTION="down" ;;
            --fast)          FAST_MODE="true" ;;
            *) ;; # Ignore unknown args to prevent crash
        esac
        shift
    done
}

# Run parser
parse_args "$@"

# Validation with explicit error message for debugging
if [[ -z "$MODE" || -z "$DIRECTION" ]]; then
    notify-send -u critical "Script Error" "Invalid Args: $*"
    exit 1
fi

# ------------------------------------------------------------------------------
# 3. SET VARIABLES
# ------------------------------------------------------------------------------
case $MODE in
    size)
        HYPR_VAR="decoration:blur:size"
        STEP=1
        MAX_VAL=20
        MIN_VAL=0
        NAME="Blur Size"
        ;;
    passes)
        HYPR_VAR="decoration:blur:passes"
        STEP=1
        MAX_VAL=10
        MIN_VAL=0
        NAME="Blur Passes"
        ;;
esac

# ------------------------------------------------------------------------------
# 4. CALCULATE & APPLY
# ------------------------------------------------------------------------------
# Get Current
CURRENT_VAL=$(hyprctl getoption "$HYPR_VAR" -j | jq '.int')
if [[ -z "$CURRENT_VAL" ]]; then CURRENT_VAL=0; fi

# Calculate New
if [ "$DIRECTION" == "up" ]; then
    NEW_VAL=$((CURRENT_VAL + STEP))
    if [ "$NEW_VAL" -gt "$MAX_VAL" ]; then NEW_VAL=$MAX_VAL; fi
elif [ "$DIRECTION" == "down" ]; then
    NEW_VAL=$((CURRENT_VAL - STEP))
    if [ "$NEW_VAL" -lt "$MIN_VAL" ]; then NEW_VAL=$MIN_VAL; fi
fi

# Apply Visuals (Runtime) - This should happen INSTANTLY
hyprctl keyword "$HYPR_VAR" "$NEW_VAL"

# ------------------------------------------------------------------------------
# 5. PERSISTENCE (SMART DEBOUNCE)
# ------------------------------------------------------------------------------

if [ "$FAST_MODE" == "true" ]; then
    # WAYBAR MODE
    # Kill previous worker for this specific variable
    pkill -f "change_blur.sh --save-worker $HYPR_VAR"
    
    # Spawn new worker using ABSOLUTE PATH
    nohup "$SELF_PATH" --save-worker "$HYPR_VAR" "$NEW_VAL" >/dev/null 2>&1 &
    exit 0
else
    # KEYBIND MODE (Normal)
    if [ ! -f "$CONFIG_FILE" ]; then touch "$CONFIG_FILE"; fi
    
    if grep -q "$HYPR_VAR" "$CONFIG_FILE"; then
        sed -i "s|^$HYPR_VAR.*|$HYPR_VAR = $NEW_VAL|g" "$CONFIG_FILE"
    else
        echo "$HYPR_VAR = $NEW_VAL" >> "$CONFIG_FILE"
    fi
    
    # Notification
    PERCENTAGE=$(( (NEW_VAL * 100) / MAX_VAL ))
    notify-send -u low -t 1000 \
        -h string:x-canonical-private-synchronous:blur_notify \
        -h int:value:"$PERCENTAGE" \
        "$NAME" "Value: $NEW_VAL / $MAX_VAL"
fi
