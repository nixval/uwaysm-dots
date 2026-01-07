#!/usr/bin/env bash
# Path: .config/hypr/scripts/main/ui-media.sh

# ==============================================================================
# MEDIA CONTROLLER (Volume, Mic, Brightness)
# ==============================================================================
# Usage:
#   ./ui-media.sh --vol --inc [step] | --dec [step] | --toggle | --set <val>
#   ./ui-media.sh --mic --inc [step] | --dec [step] | --toggle | --set <val>
#   ./ui-media.sh --bri --inc [step] | --dec [step] | --set <val>
# ==============================================================================

TYPE=$1
ACTION=$2
STEP=${3:-5} # Default step is 5 if not provided

# ------------------------------------------------------------------------------
# HELPER: Notification (Minimal OSD)
# ------------------------------------------------------------------------------
notify_user() {
    if [ "$TYPE" == "--vol" ]; then
        # Speaker Logic
        VOL=$(pamixer --get-volume)
        MUTE=$(pamixer --get-mute)
        
        if [ "$MUTE" == "true" ]; then
            ICON="󰝟"
            TEXT="Muted"
        else
            if [ "$VOL" -lt 30 ]; then ICON="󰕿";
            elif [ "$VOL" -lt 70 ]; then ICON="󰖀";
            else ICON="󰕾"; fi
            TEXT="${VOL}%"
        fi
        
        notify-send -u low -t 1500 -h string:x-canonical-private-synchronous:volume "$ICON  Volume" "$TEXT"
        
    elif [ "$TYPE" == "--mic" ]; then
        # Microphone Logic
        VOL=$(pamixer --default-source --get-volume)
        MUTE=$(pamixer --default-source --get-mute)
        
        if [ "$MUTE" == "true" ]; then
            ICON="󰍭"
            TEXT="Muted"
        else
            ICON="󰍬"
            TEXT="${VOL}%"
        fi
        
        notify-send -u low -t 1500 -h string:x-canonical-private-synchronous:mic "$ICON  Microphone" "$TEXT"

    elif [ "$TYPE" == "--bri" ]; then
        # Brightness Logic
        VAL=$(brightnessctl -m | awk -F, '{print $4}' | tr -d %)
        ICON="󰃠"
        notify-send -u low -t 1500 -h string:x-canonical-private-synchronous:brightness "$ICON  Brightness" "${VAL}%"
    fi
}

# ------------------------------------------------------------------------------
# LOGIC
# ------------------------------------------------------------------------------
case $TYPE in
    --vol)
        case $ACTION in
            --inc) pamixer -i "$STEP" ;;
            --dec) pamixer -d "$STEP" ;;
            --set) pamixer --set-volume "$STEP" ;;
            --toggle) pamixer -t ;;
        esac
        notify_user
        ;;
    
    --mic)
        case $ACTION in
            --inc) pamixer --default-source -i "$STEP" ;;
            --dec) pamixer --default-source -d "$STEP" ;;
            --set) pamixer --default-source --set-volume "$STEP" ;;
            --toggle) pamixer --default-source -t ;;
        esac
        notify_user
        ;;
        
    --bri)
        case $ACTION in
            --inc) brightnessctl s "+$STEP%" ;;
            --dec) brightnessctl s "$STEP%-" ;;
            --set) brightnessctl s "$STEP%" ;; 
        esac
        notify_user
        ;;
esac
