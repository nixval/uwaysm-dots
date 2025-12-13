#!/bin/bash

# ==============================================================================
# HYPRLAND SHELL SWITCHER
# ==============================================================================

# Path Definition
CONFIG_DIR="$HOME/.config/hypr/configs"
GENERATED_FILE="$CONFIG_DIR/generated/flavor.conf"
EXTRA_DIR="$CONFIG_DIR/extra"

if [ ! -f "$GENERATED_FILE" ]; then
    touch "$GENERATED_FILE"
fi

# 1. Define the shells
declare -A SHELLS
SHELLS=(
    ["1. Default"]="default.conf"
    ["2. Noctalia"]="noctalia.conf"
    ["3. DankMaterial"]="dms.conf"
)

OPTIONS=$(printf "%s\n" "${!SHELLS[@]}" | sort)

# 2. Show Rofi
CHOICE=$(echo -e "$OPTIONS" | rofi -dmenu \
    -p "Choose Shells" \
    -theme-str 'window {width: 400px;} listview {lines: 4;}' \
    -i)

# 3. Logic Switching
if [ -n "$CHOICE" ]; then
    TARGET_FILE="${SHELLS[$CHOICE]}"
    FULL_PATH="$EXTRA_DIR/$TARGET_FILE"

    # Validation
    if [ -f "$FULL_PATH" ]; then
        echo "source = $FULL_PATH" > "$GENERATED_FILE"
        
        hyprctl reload
        
        notify-send -u low "Shells Switched" "Active: $CHOICE"
    else
        notify-send -u critical "Error" "Config file not found: $TARGET_FILE"
    fi
fi


# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
