#!/bin/bash

# ==============================================================================
# HYPRLAND VISUAL TOGGLER (PERSISTENT)
# ==============================================================================
# Usage: ./toggle_visual.sh {anim|blur|shadow|layout}
# Context: Manages Hyprland visual settings with persistence via visuals.conf
# ==============================================================================

CONFIG_FILE="$HOME/.config/hypr/configs/generated/visuals.conf"
DEFAULT_GAPS_IN=5
DEFAULT_GAPS_OUT=10

# 1. Determine which feature to toggle
case $1 in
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
        # Fix for Hyprland v0.45+: decoration:drop_shadow is deprecated
        HYPR_OPT="decoration:shadow:enabled" 
        NAME="Shadow"
        TYPE="bool"
        ;;
    "layout")
        HYPR_OPT="general:layout"
        NAME="Layout"
        TYPE="layout"
        ;;
    *)
        echo "Usage: $0 {anim|blur|shadow|layout}"
        exit 1
        ;;
esac

# 2. Execute Logic based on TYPE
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

    # Apply runtime
    hyprctl keyword $HYPR_OPT $NEW_VAL
    
    # Save to file
    if grep -q "$HYPR_OPT" "$CONFIG_FILE"; then
        sed -i "s|^$HYPR_OPT.*|$HYPR_OPT = $NEW_VAL|g" "$CONFIG_FILE"
    else
        echo "$HYPR_OPT = $NEW_VAL" >> "$CONFIG_FILE"
    fi

elif [ "$TYPE" == "layout" ]; then
    # -- Layout Logic (Dwindle vs Master) --
    CURRENT_LAYOUT=$(hyprctl getoption general:layout -j | jq -r '.str')

    if [ "$CURRENT_LAYOUT" == "dwindle" ]; then
        NEW_VAL="scrolling"
    else
        NEW_VAL="dwindle"
    fi
    
    STATE="$NEW_VAL"
    hyprctl keyword general:layout $NEW_VAL
    
    # Save logic
    if grep -q "general:layout" "$CONFIG_FILE"; then
        sed -i "s|^general:layout.*|general:layout = $NEW_VAL|g" "$CONFIG_FILE"
    else
        echo "general:layout = $NEW_VAL" >> "$CONFIG_FILE"
    fi
fi

# 3. Notification
notify-send -u low -t 1000 "Hyprland Config" "$NAME set to: $STATE"
