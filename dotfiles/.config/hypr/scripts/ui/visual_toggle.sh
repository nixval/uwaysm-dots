#!/usr/bin/env bash
# Path: scripts/ui/visual_toggle.sh

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/paths.sh" 2>/dev/null || true
CONFIG_FILE="$HYPR_TUNE_STATE/visuals.conf"

# Ensure config file exists
if [ ! -f "$CONFIG_FILE" ]; then
    mkdir -p "$(dirname "$CONFIG_FILE")"
    touch "$CONFIG_FILE"
fi

MODE=$1

# 1. Determine feature and variables
case $MODE in
    "anim")
        HYPR_OPT="animations:enabled"
        NAME="Animations"
        ;;
    "blur")
        HYPR_OPT="decoration:blur:enabled"
        NAME="Blur"
        ;;
    "shadow")
        HYPR_OPT="decoration:shadow:enabled"
        NAME="Shadow"
        ;;
    "layout_scroll")
        # Toggle between dwindle and hyprscrolling
        # State files
        HYPRSCROLL_STATE="/var/cache/hyprpm/nixval/hyprland-plugins/state.toml"
        HY3_STATE="/var/cache/hyprpm/nixval/hy3/state.toml"

        # Check if hyprscrolling is enabled
        if grep -A 2 "hyprscrolling]" "$HYPRSCROLL_STATE" 2>/dev/null | grep -q "enabled = true"; then
            # Currently using hyprscrolling, switch back to dwindle
            sed -i '/^\[hyprscrolling\]/,/^\[/ s/enabled = true/enabled = false/' "$HYPRSCROLL_STATE"
            hyprpm reload 2>/dev/null
            notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:visual_notify "Layout" "Switched to Dwindle"
        else
            # Switch to hyprscrolling (disable hy3 first if enabled)
            if [ -f "$HY3_STATE" ] && grep -q "enabled = true" "$HY3_STATE"; then
                sed -i 's/enabled = true/enabled = false/' "$HY3_STATE"
            fi
            sed -i '/^\[hyprscrolling\]/,/^\[/ s/enabled = false/enabled = true/' "$HYPRSCROLL_STATE"
            hyprpm reload 2>/dev/null
            notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:visual_notify "Layout" "Switched to Hyprscrolling"
        fi
        exit 0
        ;;
    "layout_hy3")
        # Toggle between dwindle and hy3
        # State files
        HYPRSCROLL_STATE="/var/cache/hyprpm/nixval/hyprland-plugins/state.toml"
        HY3_STATE="/var/cache/hyprpm/nixval/hy3/state.toml"

        # Check if hy3 is enabled
        if [ -f "$HY3_STATE" ] && grep -q "enabled = true" "$HY3_STATE"; then
            # Currently using hy3, switch back to dwindle
            sed -i 's/enabled = true/enabled = false/' "$HY3_STATE"
            hyprpm reload 2>/dev/null
            notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:visual_notify "Layout" "Switched to Dwindle"
        else
            # Switch to hy3 (disable hyprscrolling first if enabled)
            sed -i '/^\[hyprscrolling\]/,/^\[/ s/enabled = true/enabled = false/' "$HYPRSCROLL_STATE"
            sed -i 's/enabled = false/enabled = true/' "$HY3_STATE"
            hyprpm reload 2>/dev/null
            notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:visual_notify "Layout" "Switched to Hy3"
        fi
        exit 0
        ;;
    *)
        notify-send -u critical "Error" "Usage: $0 {anim|blur|shadow|layout_scroll|layout_hy3}"
        exit 1
        ;;
esac

# 2. Get Current State (Int 1 or 0)
CURRENT=$(hyprctl getoption $HYPR_OPT -j | jq '.int')

# 3. Toggle Logic
if [ "$CURRENT" -eq 1 ]; then
    NEW_VAL="false"
    STATE="OFF"
else
    NEW_VAL="true"
    STATE="ON"
fi

# 4. Apply & Save
# Apply Runtime
hyprctl keyword $HYPR_OPT $NEW_VAL

# Save Persistence (Simple sed replacement is fine here, toggles are low frequency)
if grep -q "$HYPR_OPT" "$CONFIG_FILE"; then
    sed -i "s|^$HYPR_OPT.*|$HYPR_OPT = $NEW_VAL|g" "$CONFIG_FILE"
else
    echo "$HYPR_OPT = $NEW_VAL" >> "$CONFIG_FILE"
fi

# 5. Notification
notify-send -u low -t 1000 -h string:x-canonical-private-synchronous:visual_notify \
    "Visual Settings" "$NAME set to: $STATE"

