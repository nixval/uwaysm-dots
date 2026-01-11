#!/usr/bin/env bash
# Path: scripts/ui/opacity.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/paths.sh" 2>/dev/null || true
CONFIG_FILE="$HYPR_TUNE_STATE/opacity.conf"

# Ensure config exists with defaults
if [ ! -f "$CONFIG_FILE" ]; then 
    echo "decoration:active_opacity = 1.0" > "$CONFIG_FILE"
    echo "decoration:inactive_opacity = 1.0" >> "$CONFIG_FILE"
fi

# --- WORKER FUNCTION ---
if [ "$1" == "--save-worker" ]; then
    TARGET=$2
    NEW_VAL=$3

    # Set locale for math
    export LC_ALL=C

    # SAFETY: Clamp the value before writing to file
    MAX=1.0
    MIN=0.1

    # Check if value exceeds max
    if (( $(echo "$NEW_VAL > $MAX" | bc -l) )); then
        NEW_VAL=$MAX
    fi

    # Check if value is below min
    if (( $(echo "$NEW_VAL < $MIN" | bc -l) )); then
        NEW_VAL=$MIN
    fi

    # Format to 2 decimal places
    NEW_VAL=$(printf "%.2f" "$NEW_VAL")

    # Debounce wait
    sleep 1.5

    # Write to file safely
    if [ "$TARGET" == "active" ]; then
        sed -i "s|^decoration:active_opacity.*|decoration:active_opacity = $NEW_VAL|g" "$CONFIG_FILE"
    elif [ "$TARGET" == "inactive" ]; then
        sed -i "s|^decoration:inactive_opacity.*|decoration:inactive_opacity = $NEW_VAL|g" "$CONFIG_FILE"
    elif [ "$TARGET" == "all" ]; then
        # Rewrite entire file for consistency
        echo "decoration:active_opacity = $NEW_VAL" > "$CONFIG_FILE"
        echo "decoration:inactive_opacity = $NEW_VAL" >> "$CONFIG_FILE"
    fi
    exit 0
fi

# --- ARGUMENT PARSING ---
TARGET="active" # default
ACTION=""
FAST_MODE="false"
SET_VAL=""

while [[ "$#" -gt 0 ]]; do
    case $1 in
        --active)   TARGET="active" ;;
        --inactive) TARGET="inactive" ;;
        --all)      TARGET="all" ;; # NEW FLAG
        --inc)      ACTION="up" ;;
        --dec)      ACTION="down" ;;
        --set)      ACTION="set"; SET_VAL="$2"; shift ;;
        --fast)     FAST_MODE="true" ;;
    esac
    shift
done

# --- MATH (Locale Safe) ---
# Use LC_ALL=C to ensure dot (.) is used for decimals, not comma
export LC_ALL=C

STEP=0.05
MAX=1.0
MIN=0.1

# 1. Get Current Value
if [ "$TARGET" == "inactive" ]; then
    HYPR_VAR="decoration:inactive_opacity"
else
    # For 'active' or 'all', use active_opacity as baseline
    HYPR_VAR="decoration:active_opacity"
fi

CURRENT=$(hyprctl getoption "$HYPR_VAR" -j | jq '.float')
# Safety fallback
if [[ -z "$CURRENT" || "$CURRENT" == "null" ]]; then CURRENT=1.0; fi

# 2. Calculate New Value
if [ "$ACTION" == "set" ]; then
    # Handle int (90) vs float (0.90) input
    # If value > 1, assume it's a percentage (e.g., 90 = 90% = 0.90)
    # But cap it at 100 to prevent issues with values like 1000
    if (( $(echo "$SET_VAL > 100" | bc -l) )); then
        # Value is too large, treat as 100% max
        NEW_VAL=1.0
    elif (( $(echo "$SET_VAL > 1" | bc -l) )); then
        NEW_VAL=$(echo "$SET_VAL / 100" | bc -l)
    else
        NEW_VAL=$SET_VAL
    fi
elif [ "$ACTION" == "up" ]; then
    NEW_VAL=$(echo "$CURRENT + $STEP" | bc -l)
elif [ "$ACTION" == "down" ]; then
    NEW_VAL=$(echo "$CURRENT - $STEP" | bc -l)
fi

# 3. Clamp (Boundary Check)
if (( $(echo "$NEW_VAL > $MAX" | bc -l) )); then NEW_VAL=$MAX; fi
if (( $(echo "$NEW_VAL < $MIN" | bc -l) )); then NEW_VAL=$MIN; fi

# Format to 2 decimal places to keep config clean
NEW_VAL=$(printf "%.2f" "$NEW_VAL")

# --- APPLY & SAVE ---

# A. Runtime Apply
if [ "$TARGET" == "active" ]; then
    hyprctl keyword decoration:active_opacity "$NEW_VAL"
elif [ "$TARGET" == "inactive" ]; then
    hyprctl keyword decoration:inactive_opacity "$NEW_VAL"
elif [ "$TARGET" == "all" ]; then
    hyprctl keyword decoration:active_opacity "$NEW_VAL"
    hyprctl keyword decoration:inactive_opacity "$NEW_VAL"
fi

# B. Persistence
if [ "$FAST_MODE" == "true" ]; then
    # Kill previous worker specifically for this target
    pkill -f "opacity.sh --save-worker $TARGET"
    # Spawn new worker
    nohup "$SCRIPT_DIR/opacity.sh" --save-worker "$TARGET" "$NEW_VAL" >/dev/null 2>&1 &
else
    # Direct save (for keybinds)
    "$SCRIPT_DIR/opacity.sh" --save-worker "$TARGET" "$NEW_VAL"
fi
