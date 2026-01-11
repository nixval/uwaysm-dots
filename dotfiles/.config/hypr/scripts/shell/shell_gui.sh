#!/usr/bin/env bash
# =============================================================================
# SHELL SELECTOR GUI - Rofi Interface
# =============================================================================
# Visual shell selector and switcher using Rofi
# Usage: shell_gui.sh
# =============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/paths.sh" 2>/dev/null || true

SHELL_MANAGER="$SCRIPT_DIR/shell.sh"
SHELL_DIR="$HYPR_SHELL"
STATE_FILE="$HYPR_TUNE_STATE/active_shell"

# Get active shell
get_active_shell() {
    if [ -f "$STATE_FILE" ]; then
        cat "$STATE_FILE"
    else
        echo "default"
    fi
}

# Get all available shells
get_shells() {
    find "$SHELL_DIR" -mindepth 1 -maxdepth 1 -type d | while read -r dir; do
        basename "$dir"
    done | sort
}

# Show shell selector
show_shell_selector() {
    local active_shell=$(get_active_shell)
    local shells=($(get_shells))

    if [ ${#shells[@]} -eq 0 ]; then
        notify-send -u critical "Shell Manager" "No shells found!"
        exit 1
    fi

    # Build rofi input
    local rofi_input=""
    for shell in "${shells[@]}"; do
        if [ "$shell" = "$active_shell" ]; then
            rofi_input+="● $shell (active)\n"
        else
            rofi_input+="  $shell\n"
        fi
    done

    # Show rofi menu
    local selected=$(echo -e "$rofi_input" | rofi -dmenu \
        -p "Select Shell" \
        -theme-str 'window { width: 350px; }' \
        -theme-str 'listview { lines: 6; }' \
        -theme-str 'element { padding: 12px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
        -i)

    # Process selection
    if [ -n "$selected" ]; then
        # Remove ● and (active) prefix
        local shell_name=$(echo "$selected" | sed 's/^[● ]*//' | sed 's/ (active)//' | xargs)

        if [ -n "$shell_name" ]; then
            "$SHELL_MANAGER" switch "$shell_name"
        fi
    fi
}

# Show action menu
show_action_menu() {
    local active_shell=$(get_active_shell)
    local actions="Switch Shell (Current: $active_shell)\nReload Shell\nRestart Shell\nList Shells\nShow Status"

    local selected=$(echo -e "$actions" | rofi -dmenu \
        -p "Shell Manager" \
        -theme-str 'window { width: 400px; }' \
        -theme-str 'listview { lines: 5; }' \
        -theme-str 'element { padding: 12px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
        -i)

    case "$selected" in
        "Switch Shell"*)
            show_shell_selector
            ;;
        "Reload Shell"*)
            "$SHELL_MANAGER" reload
            notify-send -u low "Shell Manager" "Shell reloaded"
            ;;
        "Restart Shell"*)
            "$SHELL_MANAGER" kill
            sleep 0.5
            "$SHELL_MANAGER" start
            notify-send -u low "Shell Manager" "Shell restarted"
            ;;
        "List Shells"*)
            local shells=$("$SHELL_MANAGER" list)
            echo "$shells" | rofi -dmenu \
                -p "Available Shells" \
                -theme-str 'window { width: 400px; }' \
                -theme-str 'listview { lines: 8; }' \
                -theme-str 'element { padding: 10px; }' \
                -theme-str 'element-text { font: "JetBrainsMono Nerd Font 11"; }' \
                -i >/dev/null
            ;;
        "Show Status"*)
            local status=$("$SHELL_MANAGER" status)
            echo "$status" | rofi -dmenu \
                -p "Shell Status" \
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
        show_shell_selector
        ;;
    *)
        show_action_menu
        ;;
esac
