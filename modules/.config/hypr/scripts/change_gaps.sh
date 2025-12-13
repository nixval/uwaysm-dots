#!/bin/bash

# ==============================================================================
# HYPRLAND GAPS ADJUSTER (ROBUST + SMART DEBOUNCE)
# ==============================================================================
# Usage: 
#   ./change_gaps.sh --in --inc [--fast]
#   ./change_gaps.sh out down
# ==============================================================================

CONFIG_FILE="$HOME/.config/hypr/generated/gaps.conf"
SELF_PATH=$(realpath "$0") # Get absolute path for worker spawning

# ------------------------------------------------------------------------------
# 1. BACKGROUND WORKER (Delayed Save Logic)
# ------------------------------------------------------------------------------
if [ "$1" == "--save-worker" ]; then
    HYPR_VAR=$2
    NEW_VAL=$3
    
    # Wait for 2 seconds (Debounce)
    sleep 2
    
    # Initialize config if missing
    if [ ! -f "$CONFIG_FILE" ]; then
        touch "$CONFIG_FILE"
        echo "general:gaps_in = 5" >> "$CONFIG_FILE"
        echo "general:gaps_out = 10" >> "$CONFIG_FILE"
    fi
    
    # Write to file safely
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
TYPE=""
ACTION=""
FAST_MODE="false"

parse_args() {
    while [[ "$#" -gt 0 ]]; do
        case $1 in
            in|--in)    TYPE="in" ;;
            out|--out)  TYPE="out" ;;
            up|--inc)   ACTION="up" ;;
            down|--dec) ACTION="down" ;;
            --fast)     FAST_MODE="true" ;;
            *) ;; # Ignore unknown args
        esac
        shift
    done
}

# Run parser
parse_args "$@"

# Validation
if [[ -z "$TYPE" || -z "$ACTION" ]]; then
    # Fallback/Error message
    notify-send -u critical "Gaps Script Error" "Usage: $0 --in|--out --inc|--dec [--fast]"
    exit 1
fi

# ------------------------------------------------------------------------------
# 3. SET VARIABLES & CALCULATE
# ------------------------------------------------------------------------------
HYPR_VAR="general:gaps_$TYPE"
STEP=2
MIN_GAPS=0
MAX_GAPS=100

# Get Current Value
# Try getting from hyprctl first
CURRENT=$(hyprctl getoption "$HYPR_VAR" -j | jq '.int')

# Fallback to file parsing if hyprctl returns null (rare edge case)
if [ -z "$CURRENT" ] || [ "$CURRENT" == "null" ]; then
    if [ -f "$CONFIG_FILE" ]; then
        CURRENT=$(grep "$HYPR_VAR" "$CONFIG_FILE" | awk -F '=' '{print $2}' | xargs)
    fi
    # Hard fallback
    if [ -z "$CURRENT" ]; then CURRENT=5; fi
fi

# Calculate New Value
if [ "$ACTION" == "up" ]; then
    NEW_VAL=$((CURRENT + STEP))
    if [ "$NEW_VAL" -gt "$MAX_GAPS" ]; then NEW_VAL=$MAX_GAPS; fi
elif [ "$ACTION" == "down" ]; then
    NEW_VAL=$((CURRENT - STEP))
    if [ "$NEW_VAL" -lt "$MIN_GAPS" ]; then NEW_VAL=$MIN_GAPS; fi
fi

# ------------------------------------------------------------------------------
# 4. APPLY CHANGES (RUNTIME)
# ------------------------------------------------------------------------------
# Instant visual update
hyprctl keyword "$HYPR_VAR" "$NEW_VAL"

# ------------------------------------------------------------------------------
# 5. PERSISTENCE (SMART DEBOUNCE)
# ------------------------------------------------------------------------------

if [ "$FAST_MODE" == "true" ]; then
    # WAYBAR MODE:
    # 1. Kill previous worker for THIS specific variable (in vs out)
    pkill -f "change_gaps.sh --save-worker $HYPR_VAR"
    
    # 2. Spawn new worker
    nohup "$SELF_PATH" --save-worker "$HYPR_VAR" "$NEW_VAL" >/dev/null 2>&1 &
    
    # 3. Exit immediately
    exit 0
else
    # KEYBIND MODE (Normal):
    # Initialize config if missing
    if [ ! -f "$CONFIG_FILE" ]; then
        touch "$CONFIG_FILE"
        echo "general:gaps_in = 5" >> "$CONFIG_FILE"
        echo "general:gaps_out = 10" >> "$CONFIG_FILE"
    fi

    # Save immediately
    if grep -q "$HYPR_VAR" "$CONFIG_FILE"; then
        sed -i "s|^$HYPR_VAR.*|$HYPR_VAR = $NEW_VAL|g" "$CONFIG_FILE"
    else
        echo "$HYPR_VAR = $NEW_VAL" >> "$CONFIG_FILE"
    fi
    
    # Notification
    PERCENTAGE=$(( (NEW_VAL * 100) / MAX_GAPS ))
    notify-send -u low -t 1000 \
        -h string:x-canonical-private-synchronous:gaps_notify \
        -h int:value:"$PERCENTAGE" \
        "Gaps $TYPE" "Size: $NEW_VAL px"
fi
