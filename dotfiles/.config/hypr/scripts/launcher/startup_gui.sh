#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# STARTUP MANAGER - ROFI GUI (FIXED FORMATTING)
# -----------------------------------------------------------------------------
# Visual startup profile manager using Rofi
# Usage: ./startup_gui.sh
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STARTUP_SCRIPT="$SCRIPT_DIR/../system/startup_manager.sh"
CONFIG_DIR="$HOME/.config/hypr/startup"
PROFILES_FILE="$CONFIG_DIR/profiles.conf"
ACTIVE_PROFILE="$CONFIG_DIR/active_profile"

# Get available profiles
get_profiles() {
    grep -v '^#' "$PROFILES_FILE" 2>/dev/null | grep -v '^$' | cut -d':' -f3 | tr ',' '\n' | sort -u
}

# Get active profile
get_active_profile() {
    if [ -f "$ACTIVE_PROFILE" ]; then
        cat "$ACTIVE_PROFILE"
    else
        echo "default"
    fi
}

# Show profile selector with launch option
show_profile_selector() {
    local profiles=($(get_profiles))

    if [ ${#profiles[@]} -eq 0 ]; then
        notify-send -u critical "Startup Manager" "No profiles found!"
        exit 1
    fi

    local active=$(get_active_profile)

    # Build rofi input with indicator - CLEAN FORMAT
    local rofi_input=""
    for profile in "${profiles[@]}"; do
        if [ "$profile" = "$active" ]; then
            rofi_input+="✓ $profile [ACTIVE]\n"
        else
            rofi_input+="  $profile\n"
        fi
    done

    # First, select profile
    local selected=$(echo -e "$rofi_input" | sed 's/ \[ACTIVE\]$//' | rofi -dmenu \
        -p "Switch Startup Profile" \
        -theme-str 'window { width: 350px; }' \
        -theme-str 'listview { lines: 6; }' \
        -theme-str 'element { padding: 12px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
        -i)

    if [ -z "$selected" ]; then
        exit 0
    fi

    # Clean up the selection (remove checkmark if present)
    selected=$(echo "$selected" | sed 's/^✓ //')

    # Set the profile
    bash "$STARTUP_SCRIPT" set "$selected" 2>/dev/null
    notify-send -u low "Startup Manager" "Profile: $selected"

    # Ask if user wants to launch apps
    local actions="Yes, Launch Apps Now\nNo, Just Switch Profile"
    local launch_choice=$(echo -e "$actions" | rofi -dmenu \
        -p "Launch apps for '$selected'?" \
        -theme-str 'window { width: 300px; }' \
        -theme-str 'listview { lines: 2; }' \
        -theme-str 'element { padding: 10px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
        -i)

    if [[ "$launch_choice" == *"Yes"* ]]; then
        bash "$STARTUP_SCRIPT" launch
        notify-send -u low "Startup Manager" "Apps launched"
    fi
}

# Show action menu
show_action_menu() {
    local actions="Switch Profile\nLaunch Apps\nStop Apps\nCheck Status\nEdit Profiles"
    local selected=$(echo -e "$actions" | rofi -dmenu \
        -p "Startup Manager" \
        -theme-str 'window { width: 350px; }' \
        -theme-str 'listview { lines: 5; }' \
        -theme-str 'element { padding: 12px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
        -i)

    case "$selected" in
        "Switch Profile")
            show_profile_selector
            ;;
        "Launch Apps")
            bash "$STARTUP_SCRIPT" launch
            notify-send -u low "Startup Manager" "Apps launching..."
            ;;
        "Stop Apps")
            bash "$STARTUP_SCRIPT" kill
            notify-send -u low "Startup Manager" "Apps stopped"
            ;;
        "Check Status")
            local status=$(bash "$STARTUP_SCRIPT" status 2>&1)
            echo -e "$status" | rofi -dmenu -p "Startup Status" \
                -theme-str 'window { width: 600px; }' \
                -theme-str 'listview { lines: 15; }' \
                -theme-str 'element { padding: 8px; }' \
                -theme-str 'element-text { font: "JetBrainsMono Nerd Font 11"; }' \
                -i
            ;;
        "Edit Profiles")
            bash "$STARTUP_SCRIPT" edit
            ;;
    esac
}

# Main logic
case "$1" in
    switch|--switch)
        show_profile_selector
        ;;
    *)
        show_action_menu
        ;;
esac
