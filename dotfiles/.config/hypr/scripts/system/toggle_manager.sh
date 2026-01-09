#!/usr/bin/env bash
# =============================================================================
# TOGGLE MANAGER - Unified System Toggle Script
# =============================================================================
# Handles: bluetooth, wifi, airplane, and more
# Usage: ./toggle_manager.sh [service] [status|toggle]
# =============================================================================

get_status() {
    local service="$1"

    case "$service" in
        bluetooth|bt)
            if rfkill list bluetooth 2>/dev/null | grep -q "Soft blocked: yes"; then
                echo "off"
            else
                echo "on"
            fi
            ;;
        wifi|wlan)
            if rfkill list wifi 2>/dev/null | grep -q "Soft blocked: yes"; then
                echo "off"
            else
                echo "on"
            fi
            ;;
        *)
            echo "unknown"
            ;;
    esac
}

toggle_service() {
    local service="$1"

    case "$service" in
        bluetooth|bt)
            CURRENT=$(get_status bluetooth)

            if [ "$CURRENT" = "on" ]; then
                rfkill block bluetooth
                notify-send -u low "Bluetooth" "Disabled 󰂲"
                echo "off"
            else
                rfkill unblock bluetooth
                notify-send -u low "Bluetooth" "Enabled 󰂯"
                echo "on"
            fi
            ;;
        wifi|wlan)
            CURRENT=$(get_status wifi)

            if [ "$CURRENT" = "on" ]; then
                rfkill block wifi
                notify-send -u low "WiFi" "Disabled 󰖪"
                echo "off"
            else
                rfkill unblock wifi
                notify-send -u low "WiFi" "Enabled 󰖩"
                echo "on"
            fi
            ;;
        *)
            echo "Error: Unknown service '$service'"
            exit 1
            ;;
    esac
}

# Show help
show_help() {
    cat << EOF
${BLUE}TOGGLE MANAGER${NC}
${GREEN}Usage:${NC} $0 [service] [command]

${YELLOW}Services:${NC}
  bluetooth, bt              Toggle Bluetooth
  wifi, wlan                 Toggle WiFi

${YELLOW}Commands:${NC}
  status, --status, -s       Show current status
  toggle, --toggle, -t       Toggle service (default)
  help, --help, -h           Show this help

${YELLOW}Examples:${NC}
  $0 bluetooth               Toggle Bluetooth
  $0 wifi status             Check WiFi status
  $0 bt toggle               Toggle Bluetooth (short form)

EOF
}

# Colors
BLUE='\033[0;34m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

# Main logic
SERVICE="$1"
COMMAND="$2"

# Check if service provided
if [ -z "$SERVICE" ]; then
    echo -e "${RED}Error: No service specified${NC}"
    echo
    show_help
    exit 1
fi

# Handle help
case "$SERVICE" in
    help|--help|-h|"")
        show_help
        exit 0
        ;;
esac

# Execute command
case "$COMMAND" in
    status|--status|-s)
        get_status "$SERVICE"
        ;;
    toggle|--toggle|-t|"")
        toggle_service "$SERVICE"
        ;;
    *)
        echo -e "${RED}Error: Unknown command '$COMMAND'${NC}"
        show_help
        exit 1
        ;;
esac
