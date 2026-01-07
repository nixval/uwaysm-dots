#!/usr/bin/env bash

# ==============================================================================
# VOLUME CONTROL WRAPPER (PAMIXER + NOTIFY)
# ==============================================================================

# Get arguments
arg="$1"

# Notification function
notify_user() {
    vol=$(pamixer --get-volume)
    mute=$(pamixer --get-mute)
    
    if [ "$mute" == "true" ]; then
        icon="󰝟"
        notify-send -h string:x-canonical-private-synchronous:vol_notify -u low "$icon  Muted" "Volume: $vol%" -h int:value:0
    else
        if [ "$vol" -gt 70 ]; then icon=""; elif [ "$vol" -gt 30 ]; then icon=""; else icon=""; fi
        
        notify-send -h string:x-canonical-private-synchronous:vol_notify -u low "$icon  Volume" "$vol%" -h int:value:"$vol"
    fi
}

notify_mic() {
    vol=$(pamixer --default-source --get-volume)
    mute=$(pamixer --default-source --get-mute)

    if [ "$mute" == "true" ]; then
        icon=""
        notify-send -h string:x-canonical-private-synchronous:mic_notify -u low "$icon  Mic Muted" "Level: $vol%" -h int:value:0
    else
        icon=""
        notify-send -h string:x-canonical-private-synchronous:mic_notify -u low "$icon  Mic" "Level: $vol%" -h int:value:"$vol"
    fi
}

case "$arg" in
    --inc) pamixer -i 5; notify_user ;;
    --dec) pamixer -d 5; notify_user ;;
    --toggle) pamixer -t; notify_user ;;
    --toggle-mic) pamixer --default-source -t; notify_mic ;;
    --mic-inc) pamixer --default-source -i 5; notify_mic ;;
    --mic-dec) pamixer --default-source -d 5; notify_mic ;;
esac

# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================

