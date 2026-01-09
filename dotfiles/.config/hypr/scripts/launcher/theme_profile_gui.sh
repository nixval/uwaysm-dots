#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# THEME PROFILE SELECTOR - ROFI GUI (FIXED FORMATTING)
# -----------------------------------------------------------------------------
# Visual theme profile selector using Rofi
# Usage: ./theme_profile_gui.sh
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROFILES_DIR="$HOME/.config/hypr/profiles"
THEME_PROFILE_SCRIPT="$SCRIPT_DIR/../ui/theme_profile.sh"

# Get all available profiles
get_profiles() {
    find "$PROFILES_DIR" -name "*.conf" -exec basename {} .conf \; 2>/dev/null | sort
}

# Get profile description
get_profile_desc() {
    local profile="$1"
    local profile_file="$PROFILES_DIR/${profile}.conf"

    if [ -f "$profile_file" ]; then
        # Get first line comment after "Theme Profile:"
        grep "# Theme Profile:" "$profile_file" 2>/dev/null | sed 's/# Theme Profile: //' | xargs || echo "$profile"
    else
        echo "Custom profile"
    fi
}

# Show profile selector in Rofi
show_profile_selector() {
    local profiles=($(get_profiles))

    if [ ${#profiles[@]} -eq 0 ]; then
        notify-send -u critical "Theme Profiles" "No profiles found!"
        exit 1
    fi

    # Build rofi input with proper formatting - NO separator
    # Just show profile names, descriptions in tooltip
    local rofi_input=""
    for profile in "${profiles[@]}"; do
        rofi_input+="$profile\n"
    done

    # Show rofi menu - simple and clean
    local selected=$(echo -e "$rofi_input" | rofi -dmenu \
        -p "Load Theme Profile" \
        -theme-str 'window { width: 400px; }' \
        -theme-str 'listview { lines: 6; }' \
        -theme-str 'element { padding: 12px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
        -i)

    if [ -n "$selected" ]; then
        bash "$THEME_PROFILE_SCRIPT" load "$selected"
        notify-send -u low "Theme Profile" "Loaded: $selected"
    fi
}

# Show action menu
show_action_menu() {
    local actions="Load Profile\nSave Current Profile\nList Profiles\nDelete Profile"
    local selected=$(echo -e "$actions" | rofi -dmenu \
        -p "Theme Profile Manager" \
        -theme-str 'window { width: 350px; }' \
        -theme-str 'listview { lines: 4; }' \
        -theme-str 'element { padding: 12px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
        -i)

    case "$selected" in
        "Load Profile")
            show_profile_selector
            ;;
        "Save Current Profile")
            local name=$(echo "" | rofi -dmenu -p "Enter profile name:" \
                -theme-str 'window { width: 400px; }' \
                -theme-str 'entry { padding: 10px; }' \
                -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }')

            if [ -n "$name" ]; then
                bash "$THEME_PROFILE_SCRIPT" save "$name"
                notify-send -u low "Theme Profile" "Saved: $name"
            fi
            ;;
        "List Profiles")
            local profiles=($(get_profiles))
            local list_text=""
            for profile in "${profiles[@]}"; do
                local desc=$(get_profile_desc "$profile")
                list_text+="▸ $profile\n"
                list_text+="  $desc\n\n"
            done

            echo -e "$list_text" | rofi -dmenu -p "Available Profiles" \
                -theme-str 'window { width: 500px; }' \
                -theme-str 'listview { lines: 10; }' \
                -theme-str 'element { padding: 8px; }' \
                -theme-str 'element-text { font: "JetBrainsMono Nerd Font 11"; }' \
                -i
            ;;
        "Delete Profile")
            local profiles=($(get_profiles))
            local rofi_input=""
            for profile in "${profiles[@]}"; do
                rofi_input+="$profile\n"
            done

            local profile=$(echo -e "$rofi_input" | rofi -dmenu -p "Delete Profile:" \
                -theme-str 'window { width: 400px; }' \
                -theme-str 'listview { lines: 6; }' \
                -theme-str 'element { padding: 12px; }' \
                -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
                -i)

            if [ -n "$profile" ]; then
                # Confirm deletion
                local confirm=$(echo -e "Yes, Delete\nCancel" | rofi -dmenu -p "Delete '$profile'?" \
                    -theme-str 'window { width: 300px; }' \
                    -theme-str 'listview { lines: 2; }' \
                    -theme-str 'element { padding: 10px; }' \
                    -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
                    -i)

                if [[ "$confirm" == *"Yes"* ]]; then
                    rm -f "$PROFILES_DIR/${profile}.conf"
                    notify-send -u low "Theme Profile" "Deleted: $profile"
                fi
            fi
            ;;
    esac
}

# Main logic
case "$1" in
    load|--load)
        show_profile_selector
        ;;
    *)
        show_action_menu
        ;;
esac
