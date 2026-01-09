#!/usr/bin/env bash
# =============================================================================
# UI SETTING MANAGER - Unified Visual Settings Script
# =============================================================================
# Handles: blur, gaps, opacity, border_size, rounding
# Usage: ./ui_setting.sh [setting] [action]
# =============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"

# Background worker for debounced saves
if [ "$1" == "--save-worker" ]; then
    HYPR_VAR="$2"
    NEW_VAL="$3"
    CONFIG_FILE="$4"

    sleep 1.5  # Debounce

    # Ensure config file exists
    if [ ! -f "$CONFIG_FILE" ]; then
        mkdir -p "$(dirname "$CONFIG_FILE")"
        touch "$CONFIG_FILE"
    fi

    # Write to file safely
    if grep -q "$HYPR_VAR" "$CONFIG_FILE"; then
        sed -i "s|^$HYPR_VAR.*|$HYPR_VAR = $NEW_VAL|g" "$CONFIG_FILE"
    else
        echo "$HYPR_VAR = $NEW_VAL" >> "$CONFIG_FILE"
    fi
    exit 0
fi

# =============================================================================
# SETTING DEFINITIONS
# =============================================================================

declare -A SETTINGS=(
    # Blur settings
    ["blur:size"]="decoration:blur:size|$REPO_ROOT/generated/blur.conf|int|20|0|8|1"
    ["blur:passes"]="decoration:blur:passes|$REPO_ROOT/generated/blur.conf|int|10|0|1|1"

    # Border settings
    ["border"]="general:border_size|$REPO_ROOT/generated/border_size.conf|int|10|0|2|1"
    ["rounding"]="decoration:rounding|$REPO_ROOT/generated/rounding.conf|int|30|0|10|1"

    # Gaps settings
    ["gaps_in"]="general:gaps_in|$REPO_ROOT/generated/gaps.conf|int|100|0|5|2"
    ["gaps_out"]="general:gaps_out|$REPO_ROOT/generated/gaps.conf|int|100|0|10|2"

    # Opacity settings (float)
    ["opacity_active"]="decoration:active_opacity|$REPO_ROOT/generated/opacity.conf|float|1.0|0.1|1.0|0.05"
    ["opacity_inactive"]="decoration:inactive_opacity|$REPO_ROOT/generated/opacity.conf|float|1.0|0.1|1.0|0.05"
)

# =============================================================================
# UTILITY FUNCTIONS
# =============================================================================

get_setting_info() {
    local setting="$1"
    local info="$2"  # var, config, type, max, min, default, step

    local data="${SETTINGS[$setting]}"
    IFS='|' read -r var config type max min default step <<< "$data"

    case "$info" in
        var) echo "$var" ;;
        config) echo "$config" ;;
        type) echo "$type" ;;
        max) echo "$max" ;;
        min) echo "$min" ;;
        default) echo "$default" ;;
        step) echo "$step" ;;
    esac
}

notify_setting() {
    local setting="$1"
    local value="$2"

    case "$setting" in
        blur:size|blur:passes)
            notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:blur "Blur" "$value"
            ;;
        border)
            notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:border "Border" "$value px"
            ;;
        rounding)
            notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:rounding "Rounding" "$value px"
            ;;
        gaps_in|gaps_out)
            local type="${setting#gaps_}"
            notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:gaps "Gaps ($type)" "$value px"
            ;;
        opacity_active|opacity_inactive)
            local type="${setting#opacity_}"
            notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:opacity "Opacity ($type)" "$value"
            ;;
    esac
}

# =============================================================================
# MAIN FUNCTIONS
# =============================================================================

apply_setting() {
    local setting="$1"
    local action="$2"
    local fast_mode="$3"
    local set_val="$4"

    local HYPR_VAR=$(get_setting_info "$setting" "var")
    local CONFIG_FILE=$(get_setting_info "$setting" "config")
    local TYPE=$(get_setting_info "$setting" "type")
    local MAX=$(get_setting_info "$setting" "max")
    local MIN=$(get_setting_info "$setting" "min")
    local DEFAULT=$(get_setting_info "$setting" "default")
    local STEP=$(get_setting_info "$setting" "step")

    # Get current value
    if [ "$TYPE" == "int" ]; then
        CURRENT=$(hyprctl getoption "$HYPR_VAR" -j | jq '.int' 2>/dev/null)
        if [[ -z "$CURRENT" || ! "$CURRENT" =~ ^[0-9]+$ ]]; then
            CURRENT=$DEFAULT
        fi
    elif [ "$TYPE" == "float" ]; then
        export LC_ALL=C
        CURRENT=$(hyprctl getoption "$HYPR_VAR" -j | jq '.float' 2>/dev/null)
        if [[ -z "$CURRENT" || "$CURRENT" == "null" ]]; then
            CURRENT=$DEFAULT
        fi
    fi

    # Calculate new value
    if [ "$TYPE" == "int" ]; then
        if [ "$action" == "set" ]; then
            NEW_VAL=$set_val
        elif [ "$action" == "up" ]; then
            NEW_VAL=$((CURRENT + STEP))
        elif [ "$action" == "down" ]; then
            NEW_VAL=$((CURRENT - STEP))
        fi

        # Boundary check
        if [ "$NEW_VAL" -gt "$MAX" ]; then NEW_VAL=$MAX; fi
        if [ "$NEW_VAL" -lt "$MIN" ]; then NEW_VAL=$MIN; fi

    elif [ "$TYPE" == "float" ]; then
        if [ "$action" == "set" ]; then
            # Handle percentage input (90 = 0.90)
            if (( $(echo "$set_val > 100" | bc -l) )); then
                NEW_VAL=1.0
            elif (( $(echo "$set_val > 1" | bc -l) )); then
                NEW_VAL=$(echo "$set_val / 100" | bc -l)
            else
                NEW_VAL=$set_val
            fi
        elif [ "$action" == "up" ]; then
            NEW_VAL=$(echo "$CURRENT + $STEP" | bc -l)
        elif [ "$action" == "down" ]; then
            NEW_VAL=$(echo "$CURRENT - $STEP" | bc -l)
        fi

        # Boundary check
        if (( $(echo "$NEW_VAL > $MAX" | bc -l) )); then NEW_VAL=$MAX; fi
        if (( $(echo "$NEW_VAL < $MIN" | bc -l) )); then NEW_VAL=$MIN; fi

        # Format to 2 decimal places
        NEW_VAL=$(printf "%.2f" "$NEW_VAL")
    fi

    # Apply runtime
    hyprctl keyword "$HYPR_VAR" "$NEW_VAL"

    # Persistence
    if [ "$fast_mode" == "true" ]; then
        pkill -f "ui_setting.sh --save-worker $HYPR_VAR"
        nohup "$0" --save-worker "$HYPR_VAR" "$NEW_VAL" "$CONFIG_FILE" >/dev/null 2>&1 &
    else
        "$0" --save-worker "$HYPR_VAR" "$NEW_VAL" "$CONFIG_FILE"
        notify_setting "$setting" "$NEW_VAL"
    fi
}

list_settings() {
    echo -e "\033[0;34mAvailable UI Settings:\033[0m"
    echo
    echo "  \033[0;32mBlur:\033[0m"
    echo "    blur:size      - Blur size (0-20)"
    echo "    blur:passes    - Blur passes (0-10)"
    echo
    echo "  \033[0;32mBorder:\033[0m"
    echo "    border         - Border size (0-10)"
    echo "    rounding       - Window rounding (0-30)"
    echo
    echo "  \033[0;32mGaps:\033[0m"
    echo "    gaps_in        - Inner gaps (0-100)"
    echo "    gaps_out       - Outer gaps (0-100)"
    echo
    echo "  \033[0;32mOpacity:\033[0m"
    echo "    opacity_active    - Active window opacity (0.1-1.0)"
    echo "    opacity_inactive  - Inactive window opacity (0.1-1.0)"
    echo
}

show_help() {
    cat << EOF
\033[0;34mUI SETTING MANAGER\033[0m
\033[0;32mUsage:\033[0m $0 [setting] [action] [options]

\033[0;33mActions:\033[0m
  --inc, -i           Increase value
  --dec, -d           Decrease value
  --set <val>, -s     Set specific value
  --fast, -f          Fast mode (no notification, debounced save)

\033[0;33mExamples:\033[0m
  $0 blur:size --inc                   Increase blur size
  $0 border --set 4                    Set border to 4px
  $0 gaps_in --dec --fast              Decrease inner gaps (fast mode)
  $0 opacity_active --set 0.8          Set opacity to 80%

EOF
    list_settings
}

# =============================================================================
# MAIN LOGIC
# =============================================================================

SETTING=""
ACTION=""
FAST_MODE="false"
SET_VAL=""

# Parse arguments
while [[ "$#" -gt 0 ]]; do
    case $1 in
        --inc|-i)   ACTION="up" ;;
        --dec|-d)   ACTION="down" ;;
        --set|-s)   ACTION="set"; SET_VAL="$2"; shift ;;
        --fast|-f)  FAST_MODE="true" ;;
        help|--help|-h|"")
            show_help
            exit 0
            ;;
        *)
            if [ -z "$SETTING" ]; then
                SETTING="$1"
            fi
            ;;
    esac
    shift
done

# Validate setting
if [ -z "$SETTING" ]; then
    show_help
    exit 1
fi

if [ -z "${SETTINGS[$SETTING]}" ]; then
    echo -e "\033[0;31mError: Unknown setting '$SETTING'\033[0m"
    echo
    list_settings
    exit 1
fi

# Validate action
if [ -z "$ACTION" ]; then
    echo -e "\033[0;31mError: No action specified\033[0m"
    show_help
    exit 1
fi

# Apply setting
apply_setting "$SETTING" "$ACTION" "$FAST_MODE" "$SET_VAL"
