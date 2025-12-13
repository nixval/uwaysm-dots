#!/bin/sh
APP_CLASS="$1"
LAUNCH_CMD="$2"
SPECIAL_WS="$3"
WINDOW_ID=$(hyprctl clients -j | jq -r ".[] | select(.class == \"$APP_CLASS\") | .address")

if [ -z "$WINDOW_ID" ]; then
    $LAUNCH_CMD &
else
    WS_NAME=$(hyprctl clients -j | jq -r ".[] | select(.address == \"$WINDOW_ID\") | .workspace.name")

    if [ "$WS_NAME" = "special:$SPECIAL_WS" ]; then
        hyprctl dispatch movetoworkspace "+0", "address:$WINDOW_ID"
        hyprctl dispatch focuswindow "address:$WINDOW_ID"
    else
        hyprctl dispatch movetoworkspacesilent "special:$SPECIAL_WS", "address:$WINDOW_ID"
    fi
fi

# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
