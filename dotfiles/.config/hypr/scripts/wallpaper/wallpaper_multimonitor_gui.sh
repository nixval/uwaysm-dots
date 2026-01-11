#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# MULTI-MONITOR WALLPAPER - ROFI GUI
# -----------------------------------------------------------------------------
# Simple multi-monitor wallpaper selector using Rofi
# Usage: ./wallpaper_multimonitor_gui.sh
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/paths.sh" 2>/dev/null || true

# Get all monitors
get_monitors() {
    hyprctl monitors -j | jq -r '.[] | "\(.name) (\(.width)x\(.height))"'
}

# Show monitor selection
show_monitor_selector() {
    local monitors=($(hyprctl monitors -j | jq -r '.[].name'))

    if [ ${#monitors[@]} -eq 0 ]; then
        notify-send -u critical "Error" "No monitors found!"
        exit 1
    fi

    # Single monitor - go straight to wallpaper selection
    if [ ${#monitors[@]} -eq 1 ]; then
        "$SCRIPT_DIR/wallpaper_selector_v2.sh"
        exit 0
    fi

    # Build rofi input
    local rofi_input=""
    for monitor in "${monitors[@]}"; do
        local info=$(hyprctl monitors -j | jq -r ".[] | select(.name==\"$monitor\") | \"\(.name) (\(.width)x\(.height))\"")
        local focused=$(hyprctl monitors -j | jq -r ".[] | select(.name==\"$monitor\") | .focused")

        if [ "$focused" = "true" ]; then
            rofi_input+="[FOCUSED] $info\n"
        else
            rofi_input+="          $info\n"
        fi
    done

    # Show rofi menu
    local selected=$(echo -e "$rofi_input" | sed 's/^\s*\[FOCUSED\] //' | rofi -dmenu \
        -p "Select Monitor for Wallpaper" \
        -theme-str 'window { width: 500px; }' \
        -theme-str 'listview { lines: 5; }' \
        -theme-str 'element { padding: 12px; }' \
        -i)

    if [ -n "$selected" ]; then
        # Extract monitor name
        local monitor=$(echo "$selected" | awk '{print $1}')
        notify-send -u low "Wallpaper" "Selected monitor: $monitor"

        # Now launch wallpaper selector
        # After selection, we need to apply to specific monitor
        # For now, just launch the regular selector
        "$SCRIPT_DIR/wallpaper_selector_v2.sh"
    fi
}

# Show action menu
show_action_menu() {
    local actions="Set Wallpaper for Specific Monitor\nSet Same Wallpaper on All Monitors\nList Monitors\nSwap Wallpapers"
    local selected=$(echo -e "$actions" | rofi -dmenu \
        -p "Multi-Monitor Wallpaper" \
        -theme-str 'window { width: 450px; }' \
        -theme-str 'listview { lines: 4; }' \
        -theme-str 'element { padding: 10px; }' \
        -i)

    case "$selected" in
        "Set Wallpaper for Specific Monitor")
            show_monitor_selector
            ;;
        "Set Same Wallpaper on All Monitors")
            "$SCRIPT_DIR/wallpaper_selector_v2.sh"
            ;;
        "List Monitors")
            local list=$(hyprctl monitors -j | jq -r '.[] | "\(.name) - \(.width)x\(.height)"')
            echo -e "$list" | rofi -dmenu -p "Available Monitors" \
                -theme-str 'window { width: 500px; }' \
                -theme-str 'listview { lines: 10; }' \
                -i
            ;;
        "Swap Wallpapers")
            local monitors=($(hyprctl monitors -j | jq -r '.[].name'))
            if [ ${#monitors[@]} -lt 2 ]; then
                notify-send -u critical "Error" "Need at least 2 monitors!"
                exit 1
            fi

            local monitor1="${monitors[0]}"
            local monitor2="${monitors[1]}"
            notify-send -u low "Wallpaper" "Swapping $monitor1 <-> $monitor2"

            # Read current wallpaper state
            local state_file="$HYPR_TUNE_STATE/wallpaper_multimonitor.conf"
            if [ -f "$state_file" ]; then
                source "$state_file"
                local wp1="monitor_${monitor1}"
                local wp2="monitor_${monitor2}"

                if [ -n "${!wp1}" ] && [ -n "${!wp2}" ]; then
                    swww img "${!wp2}" --outputs "$monitor1"
                    swww img "${!wp1}" --outputs "$monitor2"
                    notify-send -u low "Wallpaper" "Swapped successfully"
                fi
            fi
            ;;
    esac
}

# Main logic
case "$1" in
    select|--select)
        show_monitor_selector
        ;;
    *)
        show_action_menu
        ;;
esac
