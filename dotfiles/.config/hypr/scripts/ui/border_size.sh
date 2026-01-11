#!/usr/bin/env bash
# Path: scripts/ui/border_size.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/paths.sh" 2>/dev/null || true
CONFIG_FILE="$HYPR_TUNE_STATE/border.conf"
SELF_PATH="$SCRIPT_DIR/border_size.sh"
# ------------------------------------------------------------------------------
# 1. BACKGROUND WORKER
# ------------------------------------------------------------------------------
if [ "$1" == "--save-worker" ]; then
    NEW_VAL=$2
    sleep 1.5
    
    if [ ! -f "$CONFIG_FILE" ]; then touch "$CONFIG_FILE"; fi
    
    # Save variable
    echo "general:border_size = $NEW_VAL" > "$CONFIG_FILE"
    exit 0
fi

# ------------------------------------------------------------------------------
# 2. ARGUMENT PARSING
# ------------------------------------------------------------------------------
ACTION=""
FAST_MODE="false"
SET_VAL=""

while [[ "$#" -gt 0 ]]; do
    case $1 in
        --inc)  ACTION="up" ;;
        --dec)  ACTION="down" ;;
        --set)  ACTION="set"; SET_VAL="$2"; shift ;;
        --fast) FAST_MODE="true" ;;
    esac
    shift
done

# ------------------------------------------------------------------------------
# 3. LOGIC & CALCULATION
# ------------------------------------------------------------------------------
STEP=1
MAX=10
MIN=0
HYPR_VAR="general:border_size"

# Robust Retrieval
CURRENT=$(hyprctl getoption "$HYPR_VAR" -j | jq '.int')
if [[ -z "$CURRENT" || ! "$CURRENT" =~ ^[0-9]+$ ]]; then CURRENT=2; fi

if [ "$ACTION" == "set" ]; then
    NEW_VAL=$SET_VAL
elif [ "$ACTION" == "up" ]; then
    NEW_VAL=$((CURRENT + STEP))
elif [ "$ACTION" == "down" ]; then
    NEW_VAL=$((CURRENT - STEP))
fi

# Boundary
if [ "$NEW_VAL" -gt "$MAX" ]; then NEW_VAL=$MAX; fi
if [ "$NEW_VAL" -lt "$MIN" ]; then NEW_VAL=$MIN; fi

# ------------------------------------------------------------------------------
# 4. APPLY & PERSIST
# ------------------------------------------------------------------------------

# Runtime
hyprctl keyword "$HYPR_VAR" "$NEW_VAL"

# Update rofi themes (safe - skips if rofi not installed)
source "$SCRIPT_DIR/../lib/rofi_theme.sh" 2>/dev/null || true
update_rofi_themes_border "$NEW_VAL" 2>/dev/null || true

# Persistence
if [ "$FAST_MODE" == "true" ]; then
    pkill -f "border_size.sh --save-worker"
    nohup "$SELF_PATH" --save-worker "$NEW_VAL" >/dev/null 2>&1 &
else
    echo "general:border_size = $NEW_VAL" > "$CONFIG_FILE"
fi

