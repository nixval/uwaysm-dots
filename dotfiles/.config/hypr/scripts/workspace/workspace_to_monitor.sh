#!/usr/bin/env bash
# =============================================================================
# Move Workspace to Monitor Script
# =============================================================================
# Usage:
#   workspace_to_monitor.sh     - Interactive select workspace and monitor
#   workspace_to_monitor.sh 1 1 - Move workspace 1 to monitor 1
# =============================================================================

move_workspace() {
    local workspace=$1
    local monitor=$2

    if [ -z "$workspace" ] || [ -z "$monitor" ]; then
        echo "Usage: $0 <workspace> <monitor>"
        exit 1
    fi

    hyprctl keyword workspace "$workspace,monitor:$monitor"
    notify-send -u low "Workspace" "WS $workspace → Monitor $monitor"
}

# Interactive mode
if [ $# -eq 0 ]; then
    # Get workspaces
    WORKSPACES=$(hyprctl workspaces -j | jq -r '.[].id' | sort -n)

    # Get monitors
    MONITORS=$(hyprctl monitors -j | jq -r '.[].name')

    # Select workspace
    WS=$(echo "$WORKSPACES" | rofi -dmenu -p "Workspace")
    [ -z "$WS" ] && exit 0

    # Select monitor
    MON=$(echo "$MONITORS" | rofi -dmenu -p "Monitor")
    [ -z "$MON" ] && exit 0

    move_workspace "$WS" "$MON"
else
    move_workspace "$1" "$2"
fi
