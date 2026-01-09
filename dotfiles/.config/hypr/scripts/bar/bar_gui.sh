#!/usr/bin/env bash
# =============================================================================
# BAR SELECTOR GUI - Rofi Interface
# =============================================================================
# Visual bar selector and switcher using Rofi
# Usage: bar_gui.sh
# =============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BAR_MANAGER="$SCRIPT_DIR/bar.sh"
BAR_DIR="$HOME/.config/hypr/bar"
STATE_FILE="$HOME/.config/hypr/generated/active_bar"

# Get active bar
get_active_bar() {
    if [ -f "$STATE_FILE" ]; then
        cat "$STATE_FILE"
    else
        echo "default"
    fi
}

# Get all available bars
get_bars() {
    find "$BAR_DIR" -mindepth 1 -maxdepth 1 -type d | while read -r dir; do
        basename "$dir"
    done | sort
}

# Show bar selector
show_bar_selector() {
    local active_bar=$(get_active_bar)
    local bars=($(get_bars))

    if [ ${#bars[@]} -eq 0 ]; then
        notify-send -u critical "Bar Manager" "No bars found!"
        exit 1
    fi

    # Build rofi input
    local rofi_input=""
    for bar in "${bars[@]}"; do
        if [ "$bar" = "$active_bar" ]; then
            rofi_input+="● $bar (active)\n"
        else
            rofi_input+="  $bar\n"
        fi
    done

    # Show rofi menu
    local selected=$(echo -e "$rofi_input" | rofi -dmenu \
        -p "Select Bar" \
        -theme-str 'window { width: 350px; }' \
        -theme-str 'listview { lines: 6; }' \
        -theme-str 'element { padding: 12px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
        -i)

    # Process selection
    if [ -n "$selected" ]; then
        # Remove ● and (active) prefix
        local bar_name=$(echo "$selected" | sed 's/^[● ]*//' | sed 's/ (active)//' | xargs)

        if [ -n "$bar_name" ]; then
            "$BAR_MANAGER" switch "$bar_name"
        fi
    fi
}

# Show action menu
show_action_menu() {
    local active_bar=$(get_active_bar)
    local actions="Switch Bar (Current: $active_bar)\nReload Bar\nRestart Bar\nList Bars\nShow Status"

    local selected=$(echo -e "$actions" | rofi -dmenu \
        -p "Bar Manager" \
        -theme-str 'window { width: 400px; }' \
        -theme-str 'listview { lines: 5; }' \
        -theme-str 'element { padding: 12px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
        -i)

    case "$selected" in
        "Switch Bar"*)
            show_bar_selector
            ;;
        "Reload Bar"*)
            "$BAR_MANAGER" reload
            notify-send -u low "Bar Manager" "Bar reloaded"
            ;;
        "Restart Bar"*)
            "$BAR_MANAGER" kill
            sleep 0.5
            "$BAR_MANAGER" start
            notify-send -u low "Bar Manager" "Bar restarted"
            ;;
        "List Bars"*)
            local bars=$("$BAR_MANAGER" list)
            echo "$bars" | rofi -dmenu \
                -p "Available Bars" \
                -theme-str 'window { width: 400px; }' \
                -theme-str 'listview { lines: 8; }' \
                -theme-str 'element { padding: 10px; }' \
                -theme-str 'element-text { font: "JetBrainsMono Nerd Font 11"; }' \
                -i >/dev/null
            ;;
        "Show Status"*)
            local status=$("$BAR_MANAGER" status)
            echo "$status" | rofi -dmenu \
                -p "Bar Status" \
                -theme-str 'window { width: 500px; }' \
                -theme-str 'element { padding: 8px; }' \
                -theme-str 'element-text { font: "JetBrainsMono Nerd Font 11"; }' \
                -i >/dev/null
            ;;
    esac
}

# Main - decide which menu to show
case "$1" in
    switch|--switch)
        show_bar_selector
        ;;
    *)
        show_action_menu
        ;;
esac
