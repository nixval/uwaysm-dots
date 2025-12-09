#!/bin/bash

# ==============================================================================
# HYPRLAND VISUAL TOGGLER (UWSM COMPATIBLE)
# ==============================================================================
# Usage: ./toggle_visual.sh {anim|blur|shadow|layout}
# Context: Toggles visual effects and persists them in generated configs.
# ==============================================================================

CONFIG_FILE="$HOME/.config/hypr/configs/generated/visuals.conf"

# Ensure config file exists
if [ ! -f "$CONFIG_FILE" ]; then
    touch "$CONFIG_FILE"
fi

# 1. Determine feature and variables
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
        # Updated for Hyprland v0.45+ (Old: decoration:drop_shadow)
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

# 2. Execute Logic
if [ "$TYPE" == "bool" ]; then
    # Get current state (int 1 or 0)
    CURRENT=$(hyprctl getoption $HYPR_OPT -j | jq '.int')

    if [ "$CURRENT" -eq 1 ]; then
        NEW_VAL="false"
        STATE="OFF"
    else
        NEW_VAL="true"
        STATE="ON"
    fi

    # Apply Runtime
    hyprctl keyword $HYPR_OPT $NEW_VAL
    
    # Save Persistence
    if grep -q "$HYPR_OPT" "$CONFIG_FILE"; then
        sed -i "s|^$HYPR_OPT.*|$HYPR_OPT = $NEW_VAL|g" "$CONFIG_FILE"
    else
        echo "$HYPR_OPT = $NEW_VAL" >> "$CONFIG_FILE"
    fi

elif [ "$TYPE" == "layout" ]; then
    CURRENT_LAYOUT=$(hyprctl getoption general:layout -j | jq -r '.str')

    # Toggle between Dwindle and Master (Standard Hyprland layouts)
    if [ "$CURRENT_LAYOUT" == "dwindle" ]; then
        NEW_VAL="scrolling"
    else
        NEW_VAL="dwindle"
    fi
    
    STATE="$NEW_VAL"
    hyprctl keyword general:layout $NEW_VAL
    
    # Save Persistence
    if grep -q "general:layout" "$CONFIG_FILE"; then
        sed -i "s|^general:layout.*|general:layout = $NEW_VAL|g" "$CONFIG_FILE"
    else
        echo "general:layout = $NEW_VAL" >> "$CONFIG_FILE"
    fi
fi

# 3. Notification via SwayNC/Hyprctl
hyprctl notify 1 2000 0 "Visual: $NAME set to $STATE"
