#!/usr/bin/env bash

# ==============================================================================
# BRIGHTNESS CONTROL WRAPPER (SLIDER EDITION)
# ==============================================================================

arg="$1"

notify_user() {
    current=$(brightnessctl g)
    max=$(brightnessctl m)
    percent=$(( 100 * current / max ))

    if [ "$percent" -ge 80 ]; then icon="󰃠"; elif [ "$percent" -ge 40 ]; then icon="󰃟"; else icon="󰃞"; fi

    notify-send -h string:x-canonical-private-synchronous:bright_notify -u low "$icon  Brightness" "$percent%" -h int:value:"$percent"
}

case "$arg" in
    --inc) brightnessctl set 5%+; notify_user ;;
    --dec) brightnessctl set 5%-; notify_user ;;
esac


# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
