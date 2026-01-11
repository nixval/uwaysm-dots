#!/usr/bin/env bash
# Path: scripts/ui/gaps.sh

# --- PATH CONFIGURATION ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/paths.sh" 2>/dev/null || true
CONFIG_FILE="$HYPR_TUNE_STATE/gaps.conf"
SELF_PATH="$SCRIPT_DIR/gaps.sh"

# --- WORKER ---
if [ "$1" == "--save-worker" ]; then
    HYPR_VAR=$2
    NEW_VAL=$3
    sleep 1.5 # Debounce
    
    if [ ! -f "$CONFIG_FILE" ]; then 
        mkdir -p "$(dirname "$CONFIG_FILE")"
        echo "general:gaps_in = 5" >> "$CONFIG_FILE"
        echo "general:gaps_out = 10" >> "$CONFIG_FILE"
    fi
    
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
TYPE=""
ACTION=""
FAST_MODE="false"
SET_VAL=""

# Parse flags compatible with dashboard.py
while [[ "$#" -gt 0 ]]; do
    case $1 in
        --in)    TYPE="in" ;;
        --out)   TYPE="out" ;;
        --inc)   ACTION="up" ;;
        --dec)   ACTION="down" ;;
        --reset) ACTION="reset" ;;
        --set)   ACTION="set"; SET_VAL="$2"; shift ;;
        --fast)  FAST_MODE="true" ;; # Used by sliders/waybar scroll
    esac
    shift
done

# Validation
if [[ -z "$TYPE" || -z "$ACTION" ]]; then
    notify-send -u critical "Gaps Error" "Usage: $0 --in|--out --inc|--dec|--reset|--set <val> [--fast]"
    exit 1
fi

# ------------------------------------------------------------------------------
# 3. CALCULATION & VALIDATION
# ------------------------------------------------------------------------------
HYPR_VAR="general:gaps_$TYPE"
STEP=2
MAX=100
MIN=0

# Robust Value Retrieval:
# 1. Try hyprctl (Runtime).
# 2. Fallback to file (Persistence).
# 3. Hard fallback (Default).
# Note: gaps are stored in .custom field as "8 8 8 8", not .int
HYPRCTL_OUT=$(hyprctl getoption "$HYPR_VAR" -j)

# Try .custom first (where gaps are stored), fallback to .int
CURRENT=$(echo "$HYPRCTL_OUT" | jq -r '.custom' | awk '{print $1}')
if [[ -z "$CURRENT" || "$CURRENT" == "null" ]]; then
    CURRENT=$(echo "$HYPRCTL_OUT" | jq -r '.int')
fi

# Fix for "stuck at 2px": ensure CURRENT is a valid integer
if [[ -z "$CURRENT" || "$CURRENT" == "null" || ! "$CURRENT" =~ ^[0-9]+$ ]]; then
    if [ -f "$CONFIG_FILE" ]; then
        CURRENT=$(grep "$HYPR_VAR" "$CONFIG_FILE" | awk -F '=' '{print $2}' | xargs)
    fi
fi
# Final safety fallback
if [[ -z "$CURRENT" || ! "$CURRENT" =~ ^[0-9]+$ ]]; then CURRENT=10; fi

# Calculate New Value
if [ "$ACTION" == "set" ]; then
    NEW_VAL=$SET_VAL
elif [ "$ACTION" == "up" ]; then
    NEW_VAL=$((CURRENT + STEP))
elif [ "$ACTION" == "down" ]; then
    NEW_VAL=$((CURRENT - STEP))
elif [ "$ACTION" == "reset" ]; then
    NEW_VAL=10 # Default reset value
fi

# Boundary Clamping
if [ "$NEW_VAL" -gt "$MAX" ]; then NEW_VAL=$MAX; fi
if [ "$NEW_VAL" -lt "$MIN" ]; then NEW_VAL=$MIN; fi

# ------------------------------------------------------------------------------
# 4. APPLY & PERSIST (The Hybrid Approach)
# ------------------------------------------------------------------------------

# A. Runtime Application (Instant Feedback)
# This makes the UI feel responsive immediately (ms latency).
hyprctl keyword "$HYPR_VAR" "$NEW_VAL"

# B. Persistence Handling
if [ "$FAST_MODE" == "true" ]; then
    # SLIDER/SCROLL MODE:
    # 1. Kill any pending worker for THIS specific variable (prevents race conditions)
    pkill -f "gaps.sh --save-worker $HYPR_VAR"
    
    # 2. Spawn a new worker in the background (Non-blocking I/O)
    nohup "$SELF_PATH" --save-worker "$HYPR_VAR" "$NEW_VAL" >/dev/null 2>&1 &
    
    # 3. Exit immediately
    exit 0
else
    # KEYBIND/BUTTON MODE:
    # Write directly to file since input frequency is low.
    if grep -q "$HYPR_VAR" "$CONFIG_FILE"; then
        sed -i "s|^$HYPR_VAR.*|$HYPR_VAR = $NEW_VAL|g" "$CONFIG_FILE"
    else
        echo "$HYPR_VAR = $NEW_VAL" >> "$CONFIG_FILE"
    fi
    
    # Optional: Send notification only on manual keypress, not slider drag
    notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:gaps "Gaps $TYPE" "$NEW_VAL px"
fi

