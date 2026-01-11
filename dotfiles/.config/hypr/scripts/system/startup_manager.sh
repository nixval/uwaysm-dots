#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# STARTUP APPLICATION MANAGER V2.0 (UNIFIED GUI + CLI)
# -----------------------------------------------------------------------------
# Manage startup applications with profiles
# Usage: ./startup_manager.sh [profile|edit|list|status|gui]
#        ./startup_manager.sh --gui              # Launch GUI mode
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/paths.sh" 2>/dev/null || true

CONFIG_DIR="$HYPR_STARTUP"
PROFILES_FILE="$CONFIG_DIR/profiles.conf"
ACTIVE_PROFILE="$CONFIG_DIR/active.conf"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

# Ensure config directory exists
mkdir -p "$CONFIG_DIR"

# Initialize profiles file if not exists
if [ ! -f "$PROFILES_FILE" ]; then
    cat > "$PROFILES_FILE" << EOF
# Startup Profiles Configuration
# Format: app_name:command:profile1,profile2,...

# System Essentials (all profiles)
waybar:waybar
swaync:swaync
hypridle:hypridle

# Default Profile Apps
firefox:firefox:default,productivity
discord:discord:default,productivity
spotify:spotify:default

# Gaming Profile (minimal distractions)
steam:steam:gaming
heroic:heroic-games-launcher:gaming
mangohud:mangohud:gaming

# Productivity Profile
obsidian:obsidian:productivity
code:code:productivity
thunderbird:thunderbird:productivity
EOF
fi

# Get active profile
get_active_profile() {
    if [ -f "$ACTIVE_PROFILE" ]; then
        cat "$ACTIVE_PROFILE"
    else
        echo "default"
    fi
}

# Set active profile
set_profile() {
    local profile="$1"

    if [ -z "$profile" ]; then
        echo -e "${RED}Error: Please specify a profile${NC}"
        exit 1
    fi

    echo "$profile" > "$ACTIVE_PROFILE"
    echo -e "${GREEN}✓ Active profile set to: $profile${NC}"
    echo -e "${YELLOW}Restart Hyprland or run '$0 launch' to apply${NC}"
}

# Launch apps for active profile
launch_apps() {
    local profile=$(get_active_profile)

    echo -e "${BLUE}Launching applications for profile: $profile${NC}"

    # Read profiles file
    while IFS=':' read -r app_name command profiles; do
        # Skip comments and empty lines
        [[ "$app_name" =~ ^#.*$ ]] && continue
        [[ -z "$app_name" ]] && continue

        # Check if app belongs to active profile
        if [[ ",$profiles," == *",$profile,"* ]] || [[ ",$profiles," == *,all,* ]]; then
            # Check if app is already running
            if ! pgrep -x "$app_name" >/dev/null 2>&1; then
                echo -e "  ${GREEN}Launching${NC}: $app_name"
                uwsm app -- "$command" &
            else
                echo -e "  ${YELLOW}Already running${NC}: $app_name"
            fi
        fi
    done < "$PROFILES_FILE"

    echo -e "${GREEN}✓ Startup complete${NC}"
}

# Kill all apps in current profile
kill_apps() {
    local profile=$(get_active_profile)

    echo -e "${BLUE}Stopping applications for profile: $profile${NC}"

    while IFS=':' read -r app_name command profiles; do
        [[ "$app_name" =~ ^#.*$ ]] && continue
        [[ -z "$app_name" ]] && continue

        if [[ ",$profiles," == *",$profile,"* ]] || [[ ",$profiles," == *,all,* ]]; then
            if pgrep -x "$app_name" >/dev/null 2>&1; then
                echo -e "  ${YELLOW}Stopping${NC}: $app_name"
                pkill "$app_name"
            fi
        fi
    done < "$PROFILES_FILE"

    echo -e "${GREEN}✓ All profile apps stopped${NC}"
}

# Edit profiles
edit_profiles() {
    ${EDITOR:-nano} "$PROFILES_FILE"
    echo -e "${GREEN}✓ Profiles edited${NC}"
}

# List profiles
list_profiles() {
    echo -e "${BLUE}Available Profiles:${NC}"
    echo

    # Extract unique profiles from config
    grep -v '^#' "$PROFILES_FILE" | grep -v '^$' | cut -d':' -f3 | tr ',' '\n' | sort -u | while read -r profile; do
        if [ "$profile" == "$(get_active_profile)" ]; then
            echo -e "  ${GREEN}* $profile${NC} ${YELLOW}(active)${NC}"
        else
            echo -e "    $profile"
        fi
    done

    echo
    echo -e "${YELLOW}Current profile: $(get_active_profile)${NC}"
}

# Show status
show_status() {
    local profile=$(get_active_profile)

    echo -e "${BLUE}Startup Status - Profile: $profile${NC}"
    echo

    echo -e "${YELLOW}Running Apps:${NC}"
    local running=0
    while IFS=':' read -r app_name command profiles; do
        [[ "$app_name" =~ ^#.*$ ]] && continue
        [[ -z "$app_name" ]] && continue

        if [[ ",$profiles," == *",$profile,"* ]] || [[ ",$profiles," == *,all,* ]]; then
            if pgrep -x "$app_name" >/dev/null 2>&1; then
                echo -e "  ${GREEN}✓${NC} $app_name"
                ((running++))
            else
                echo -e "  ${RED}✗${NC} $app_name"
            fi
        fi
    done < "$PROFILES_FILE"

    echo
    echo -e "Running: ${GREEN}$running${NC} apps"
}

# Help function
show_help() {
    cat << EOF
${BLUE}STARTUP APPLICATION MANAGER${NC}
${GREEN}Usage:${NC} $0 [command] [options]

${YELLOW}Commands:${NC}
  launch              Launch all apps for active profile
  kill                Stop all apps for active profile
  set <profile>       Set active profile (default/gaming/productivity)
  edit                Edit startup profiles
  list                List available profiles
  status              Show running apps status
  restart             Kill and relaunch all apps

${YELLOW}Profiles:${NC}
  default             Standard daily driver apps
  gaming              Minimal distractions for gaming
  productivity        Work-focused applications
  all                 Apps that run in all profiles

${YELLOW}Examples:${NC}
  $0 launch                    # Launch apps for current profile
  $0 set gaming                # Switch to gaming profile
  $0 status                    # Check what's running

${YELLOW}Config File:${NC}
  $PROFILES_FILE

EOF
}

# =============================================================================
# GUI FUNCTIONS (Rofi-based)
# =============================================================================

# Get all available profiles
get_available_profiles() {
    grep -v '^#' "$PROFILES_FILE" | grep -v '^$' | cut -d':' -f3 | tr ',' '\n' | sort -u
}

# Show profile switcher
show_profile_switcher() {
    local profiles=($(get_available_profiles))
    local current_profile=$(get_active_profile)

    if [ ${#profiles[@]} -eq 0 ]; then
        notify-send -u critical "Startup Manager" "No profiles found!"
        exit 1
    fi

    local rofi_input=""
    for profile in "${profiles[@]}"; do
        if [ "$profile" == "$current_profile" ]; then
            rofi_input+="✓ $profile\n"
        else
            rofi_input+="  $profile\n"
        fi
    done

    local selected=$(echo -e "$rofi_input" | rofi -dmenu \
        -p "Select Startup Profile" \
        -theme-str 'window { width: 350px; }' \
        -theme-str 'listview { lines: 5; }' \
        -theme-str 'element { padding: 12px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
        -i)

    if [ -n "$selected" ]; then
        # Remove ✓ prefix if present
        local profile=$(echo "$selected" | sed 's/^[✓ ]*//')
        set_profile "$profile"
        notify-send -u low "Startup Profile" "Switched to: $profile"
    fi
}

# Show action menu
show_action_menu() {
    local current_profile=$(get_active_profile)
    local actions="Switch Profile (Current: $current_profile)\nLaunch Apps\nStop Apps\nRestart Apps\nShow Status"

    local selected=$(echo -e "$actions" | rofi -dmenu \
        -p "Startup Manager" \
        -theme-str 'window { width: 400px; }' \
        -theme-str 'listview { lines: 5; }' \
        -theme-str 'element { padding: 12px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
        -i)

    case "$selected" in
        "Switch Profile"*)
            show_profile_switcher
            ;;
        "Launch Apps"*)
            launch_apps
            notify-send -u low "Startup Manager" "Apps launched"
            ;;
        "Stop Apps"*)
            kill_apps
            notify-send -u low "Startup Manager" "Apps stopped"
            ;;
        "Restart Apps"*)
            kill_apps
            sleep 1
            launch_apps
            notify-send -u low "Startup Manager" "Apps restarted"
            ;;
        "Show Status"*)
            show_status | rofi -dmenu \
                -p "Startup Status" \
                -theme-str 'window { width: 500px; }' \
                -theme-str 'element { padding: 8px; }' \
                -theme-str 'element-text { font: "JetBrainsMono Nerd Font 11"; }' \
                -i >/dev/null
            ;;
    esac
}

# Launch GUI mode
launch_gui() {
    show_action_menu
}

# Main logic
case "$1" in
    launch|start)
        launch_apps
        ;;
    kill|stop)
        kill_apps
        ;;
    set|switch)
        set_profile "$2"
        ;;
    restart|reload)
        kill_apps
        sleep 1
        launch_apps
        ;;
    edit)
        edit_profiles
        ;;
    list|--list|-l)
        list_profiles
        ;;
    status|--status|-s)
        show_status
        ;;
    gui|--gui)
        launch_gui
        ;;
    help|--help|-h|"")
        show_help
        ;;
    *)
        echo -e "${RED}Error: Unknown command '$1'${NC}"
        echo
        show_help
        exit 1
        ;;
esac
