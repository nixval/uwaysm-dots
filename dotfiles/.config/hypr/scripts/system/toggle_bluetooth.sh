#!/usr/bin/env bash
# =============================================================================
# Bluetooth Toggle Script
# =============================================================================

get_bluetooth_status() {
    if rfkill list bluetooth | grep -q "Soft blocked: yes"; then
        echo "off"
    else
        echo "on"
    fi
}

toggle_bluetooth() {
    CURRENT=$(get_bluetooth_status)

    if [ "$CURRENT" = "on" ]; then
        rfkill block bluetooth
        notify-send -u low "Bluetooth" "Disabled"
    else
        rfkill unblock bluetooth
        notify-send -u low "Bluetooth" "Enabled"
    fi
}

case "$1" in
    status) get_bluetooth_status ;;
    *) toggle_bluetooth ;;
esac
