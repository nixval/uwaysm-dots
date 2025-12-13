#!/bin/bash

# ==============================================================================
# HYPRLAND VISUAL TOGGLER (PERSISTENT)
# ==============================================================================
# Usage: ./toggle_visual.sh {anim|blur|shadow|layout_scroll|layout_hy3}
# Context: Toggles visual effects and specific layout pairs.
# ==============================================================================

CONFIG_FILE="$HOME/.config/hypr/generated/visuals.conf"

# Ensure config file exists
if [ ! -f "$CONFIG_FILE" ]; then
    touch "$CONFIG_FILE"
fi

MODE=$1

# 1. Determine feature and variables
case $MODE in
    "anim")
        HYPR_OPT="animations:enabled"
        NAME="Animations"
        TYPE="bool"
        ;;
    "blur")
        HYPR_OPT="decoration:blur:enabled"
        NAME="Blur"
        TYPE="bool"
        ;;
    "shadow")
        HYPR_OPT="decoration:shadow:enabled"
        NAME="Shadow"
        TYPE="bool"
        ;;
    "layout_scroll")
        HYPR_OPT="general:layout"
        NAME="Layout"
        TYPE="layout_scroll"
        ;;
    "layout_hy3")
        HYPR_OPT="general:layout"
        NAME="Layout"
        TYPE="layout_hy3"
        ;;
    *)
        echo "Usage: $0 {anim|blur|shadow|layout_scroll|layout_hy3}"
        exit 1
        ;;
esac

# 2. Execute Logic
if [ "$TYPE" == "bool" ]; then
    # -- Boolean Logic (On/Off) --
    CURRENT=$(hyprctl getoption $HYPR_OPT -j | jq '.int')

    if [ "$CURRENT" -eq 1 ]; then
        NEW_VAL="false"
        STATE="OFF"
    else
        NEW_VAL="true"
        STATE="ON"
    fi

    # Apply & Save
    hyprctl keyword $HYPR_OPT $NEW_VAL
    if grep -q "$HYPR_OPT" "$CONFIG_FILE"; then
        sed -i "s|^$HYPR_OPT.*|$HYPR_OPT = $NEW_VAL|g" "$CONFIG_FILE"
    else
        echo "$HYPR_OPT = $NEW_VAL" >> "$CONFIG_FILE"
    fi

elif [ "$TYPE" == "layout_scroll" ]; then
    # -- Toggle: Dwindle <-> Scrolling --
    CURRENT_LAYOUT=$(hyprctl getoption general:layout -j | jq -r '.str')

    if [ "$CURRENT_LAYOUT" == "scrolling" ]; then
        NEW_VAL="dwindle"
        STATE="Dwindle (Default)"
    else
        NEW_VAL="scrolling"
        STATE="Scrolling (Niri-like)"
    fi
    
    # Apply & Save
    hyprctl keyword general:layout $NEW_VAL
    if grep -q "general:layout" "$CONFIG_FILE"; then
        sed -i "s|^general:layout.*|general:layout = $NEW_VAL|g" "$CONFIG_FILE"
    else
        echo "general:layout = $NEW_VAL" >> "$CONFIG_FILE"
    fi

elif [ "$TYPE" == "layout_hy3" ]; then
    # -- Toggle: Dwindle <-> Hy3 --
    CURRENT_LAYOUT=$(hyprctl getoption general:layout -j | jq -r '.str')

    if [ "$CURRENT_LAYOUT" == "hy3" ]; then
        NEW_VAL="dwindle"
        STATE="Dwindle (Default)"
    else
        NEW_VAL="hy3"
        STATE="Hy3 (i3-like)"
    fi
    
    # Apply & Save
    hyprctl keyword general:layout $NEW_VAL
    if grep -q "general:layout" "$CONFIG_FILE"; then
        sed -i "s|^general:layout.*|general:layout = $NEW_VAL|g" "$CONFIG_FILE"
    else
        echo "general:layout = $NEW_VAL" >> "$CONFIG_FILE"
    fi
fi

# 3. Notification
notify-send -u low -t 2000 -h string:x-canonical-private-synchronous:visual_notify "Visual Settings" "$NAME set to: $STATE"


# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
