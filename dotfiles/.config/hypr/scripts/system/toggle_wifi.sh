#!/usr/bin/env bash
# =============================================================================
# WiFi Toggle Script
# =============================================================================

get_wifi_status() {
    if rfkill list wifi | grep -q "Soft blocked: yes"; then
        echo "off"
    else
        echo "on"
    fi
}

toggle_wifi() {
    CURRENT=$(get_wifi_status)

    if [ "$CURRENT" = "on" ]; then
        rfkill block wifi
        notify-send -u low "WiFi" "Disabled"
    else
        rfkill unblock wifi
        notify-send -u low "WiFi" "Enabled"
    fi
}

case "$1" in
    status) get_wifi_status ;;
    *) toggle_wifi ;;
esac
