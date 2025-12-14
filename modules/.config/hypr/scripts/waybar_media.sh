#!/bin/bash
# Usage: ./spotify_dynamic.sh {--idle|--prev|--toggle|--next}

STATUS=$(playerctl status --player=spotify,chromium,firefox,%any 2>/dev/null)

if [[ "$1" == "--idle" ]]; then
    if [[ -z "$STATUS" || "$STATUS" == "Stopped" ]]; then
        echo '{"text": "", "class": "idle", "tooltip": "L-Click: Spotify\nR-Click: Spicetify Watch"}'
    else
        echo '{"text": ""}' 
    fi
    exit 0
fi
if [[ -z "$STATUS" || "$STATUS" == "Stopped" ]]; then
    echo '{"text": ""}'
    exit 0
fi

case "$1" in
    --prev)
        echo '{"text": "", "class": "controls", "tooltip": "Previous"}'
        ;;
    --toggle)
        if [[ "$STATUS" == "Playing" ]]; then
            echo '{"text": "", "class": "controls playing", "tooltip": "Pause"}'
        else
            echo '{"text": "", "class": "controls paused", "tooltip": "Play"}'
        fi
        ;;
    --next)
        echo '{"text": "", "class": "controls", "tooltip": "Next"}'
        ;;
esac
