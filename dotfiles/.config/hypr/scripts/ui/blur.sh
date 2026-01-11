#!/usr/bin/env bash
# Path: scripts/ui/blur.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/paths.sh" 2>/dev/null || true
CONFIG_FILE="$HYPR_TUNE_STATE/blur.conf"
SELF_PATH="$SCRIPT_DIR/blur.sh"
# ------------------------------------------------------------------------------
# 1. BACKGROUND WORKER
# ------------------------------------------------------------------------------
if [ "$1" == "--save-worker" ]; then
    HYPR_VAR=$2
    NEW_VAL=$3
    
    # Wait 1.5s to debounce
    sleep 1.5
    
    # Ensure config file exists
    if [ ! -f "$CONFIG_FILE" ]; then 
        touch "$CONFIG_FILE"
        echo "decoration:blur:size = 8" >> "$CONFIG_FILE"
        echo "decoration:blur:passes = 1" >> "$CONFIG_FILE"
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
# 2. ARGUMENT PARSING
# ------------------------------------------------------------------------------
MODE=""
ACTION=""
FAST_MODE="false"
SET_VAL=""

while [[ "$#" -gt 0 ]]; do
    case $1 in
        --size)   MODE="size" ;;
        --passes) MODE="passes" ;;
        --inc)    ACTION="up" ;;
        --dec)    ACTION="down" ;;
        --set)    ACTION="set"; SET_VAL="$2"; shift ;;
        --fast)   FAST_MODE="true" ;;
    esac
    shift
done

if [[ -z "$MODE" ]]; then
    notify-send -u critical "Blur Error" "Usage: $0 --size|--passes --inc|--dec|--set <val>"
    exit 1
fi

# ------------------------------------------------------------------------------
# 3. LOGIC & CALCULATION
# ------------------------------------------------------------------------------
if [ "$MODE" == "size" ]; then
    HYPR_VAR="decoration:blur:size"
    MAX=20
    DEFAULT=8
elif [ "$MODE" == "passes" ]; then
    HYPR_VAR="decoration:blur:passes"
    MAX=10
    DEFAULT=1
fi

STEP=1
MIN=0

# Robust Retrieval (Hyprctl -> File -> Default)
CURRENT=$(hyprctl getoption "$HYPR_VAR" -j | jq '.int')

if [[ -z "$CURRENT" || "$CURRENT" == "null" || ! "$CURRENT" =~ ^[0-9]+$ ]]; then
    if [ -f "$CONFIG_FILE" ]; then
        CURRENT=$(grep "$HYPR_VAR" "$CONFIG_FILE" | awk -F '=' '{print $2}' | xargs)
    fi
fi
if [[ -z "$CURRENT" || ! "$CURRENT" =~ ^[0-9]+$ ]]; then CURRENT=$DEFAULT; fi

# Calculate New Value
if [ "$ACTION" == "set" ]; then
    NEW_VAL=$SET_VAL
elif [ "$ACTION" == "up" ]; then
    NEW_VAL=$((CURRENT + STEP))
elif [ "$ACTION" == "down" ]; then
    NEW_VAL=$((CURRENT - STEP))
fi

# Boundary Check
if [ "$NEW_VAL" -gt "$MAX" ]; then NEW_VAL=$MAX; fi
if [ "$NEW_VAL" -lt "$MIN" ]; then NEW_VAL=$MIN; fi

# ------------------------------------------------------------------------------
# 4. APPLY & PERSIST
# ------------------------------------------------------------------------------

# A. Instant Runtime Apply
hyprctl keyword "$HYPR_VAR" "$NEW_VAL"

# B. Persistence (Smart Debounce)
if [ "$FAST_MODE" == "true" ]; then
    # Kill worker specific to this variable (Size vs Passes don't conflict)
    pkill -f "blur.sh --save-worker $HYPR_VAR"
    
    # Spawn new worker
    nohup "$SELF_PATH" --save-worker "$HYPR_VAR" "$NEW_VAL" >/dev/null 2>&1 &
    exit 0
else
    # Direct save for keybinds
    if [ ! -f "$CONFIG_FILE" ]; then touch "$CONFIG_FILE"; fi
    
    if grep -q "$HYPR_VAR" "$CONFIG_FILE"; then
        sed -i "s|^$HYPR_VAR.*|$HYPR_VAR = $NEW_VAL|g" "$CONFIG_FILE"
    else
        echo "$HYPR_VAR = $NEW_VAL" >> "$CONFIG_FILE"
    fi
    
    notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:blur "Blur $MODE" "$NEW_VAL"
fi

