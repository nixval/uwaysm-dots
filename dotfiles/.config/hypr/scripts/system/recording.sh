#!/usr/bin/env bash
# =============================================================================
# Screen Recording Script for Hyprland
# =============================================================================
# Usage:
#   recording.sh           - Toggle recording
#   recording.sh region    - Record region
#   recording.sh stop      - Stop recording
# =============================================================================

TIME=$(date +%Y%m%d_%H%M%S)
DIR="$HOME/Videos/Screenshots"
mkdir -p "$DIR"
PID_FILE="$HOME/.cache/recording.pid"
STATUS_FILE="$HOME/.cache/recording_status"

notify() {
    if command -v notify-send &>/dev/null; then
        notify-send -u low -t 2000 -h string:x-canonical-private-synchronous:recording "Recording" "$1"
    fi
}

# Check if recording
is_recording() {
    if [ -f "$PID_FILE" ]; then
        PID=$(cat "$PID_FILE")
        if kill -0 "$PID" 2>/dev/null; then
            return 0
        fi
    fi
    return 1
}

# Stop recording
stop_recording() {
    if is_recording; then
        PID=$(cat "$PID_FILE")
        kill -SIGTERM "$PID" 2>/dev/null
        # Wait a bit for graceful shutdown
        sleep 0.5
        # Force kill if still running
        if kill -0 "$PID" 2>/dev/null; then
            kill -SIGKILL "$PID" 2>/dev/null
        fi
        rm -f "$PID_FILE"
        rm -f "$STATUS_FILE"
        notify "Stopped" "Recording saved to $DIR"
        return 0
    fi
    return 1
}

# Start recording
start_recording() {
    local mode=$1

    # Check if already recording - stop it first (toggle behavior)
    if is_recording; then
        stop_recording
        # If this was just a toggle (no specific mode), exit after stopping
        if [ -z "$mode" ]; then
            exit 0
        fi
        # Wait a bit before starting new recording
        sleep 1
    fi

    # Don't start if we just stopped (for toggle mode)
    if [ -z "$mode" ] && is_recording; then
        exit 0
    fi

    local FILE="$DIR/recording_${TIME}.mp4"

    case "$mode" in
        region)
            # Get region with slurp
            GEOM=$(slurp)
            if [ -z "$GEOM" ]; then
                exit 0
            fi
            wf-recorder -g "$GEOM" -f "$FILE" &
            ;;
        stop)
            # Handled above
            exit 0
            ;;
        *)
            # Fullscreen recording (default)
            wf-recorder -f "$FILE" &
            ;;
    esac

    # Save PID
    echo $! > "$PID_FILE"
    echo "$FILE" > "$STATUS_FILE"

    if [ "$mode" = "region" ]; then
        notify "Started" "Region recording"
    else
        notify "Started" "Fullscreen recording"
    fi
}

# Main
case "$1" in
    status)
        if is_recording; then
            echo "Recording: $(cat $STATUS_FILE)"
        else
            echo "Not recording"
        fi
        ;;
    *)
        start_recording "$1"
        ;;
esac
