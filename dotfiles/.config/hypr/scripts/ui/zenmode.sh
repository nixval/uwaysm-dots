#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# ZEN MODE V2.0 (Stateful Restoration)
# -----------------------------------------------------------------------------
# Saves current visual state before enabling zen mode
# Restores exact values without reloading entire config
# -----------------------------------------------------------------------------

# --- PATH RESOLUTION ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(dirname "$(dirname "$SCRIPT_DIR")")"
STATE_FILE="$REPO_ROOT/generated/zenmode.state"
SAVED_VALUES="$REPO_ROOT/generated/zenmode_saved.conf"

# Ensure State File exists
if [ ! -f "$STATE_FILE" ]; then echo "0" > "$STATE_FILE"; fi
STATE=$(cat "$STATE_FILE")

# --- HELPER FUNCTIONS ---
save_visual_state() {
    # Save current visual values to file
    hyprctl getoption general:gaps_in:0 | awk '{print $2}' > "$SAVED_VALUES"
    hyprctl getoption general:gaps_out:0 | awk '{print $2}' >> "$SAVED_VALUES"
    hyprctl getoption decoration:rounding:0 | awk '{print $2}' >> "$SAVED_VALUES"
    hyprctl getoption general:border_size:0 | awk '{print $2}' >> "$SAVED_VALUES"
}

restore_visual_state() {
    # Read saved values and restore
    if [ -f "$SAVED_VALUES" ]; then
        mapfile -t VALUES < "$SAVED_VALUES"
        hyprctl keyword general:gaps_in "${VALUES[0]}"
        hyprctl keyword general:gaps_out "${VALUES[1]}"
        hyprctl keyword decoration:rounding "${VALUES[2]}"
        hyprctl keyword general:border_size "${VALUES[3]}"
    fi
}

# --- TOGGLE LOGIC ---
if [ "$STATE" -eq 0 ]; then
    # [ ENABLE ZEN MODE ]
    echo "1" > "$STATE_FILE"

    # 1. Save current visual state
    save_visual_state

    # 2. Apply zen mode settings (zero everything)
    hyprctl keyword general:gaps_in 0
    hyprctl keyword general:gaps_out 0
    hyprctl keyword decoration:rounding 0
    hyprctl keyword general:border_size 0

    # 3. Hide Waybar
    killall -SIGUSR1 waybar 2>/dev/null

    notify-send -u low "Zen Mode" "ENABLED"

else
    # [ DISABLE ZEN MODE ]
    echo "0" > "$STATE_FILE"

    # 1. Restore Waybar visibility
    killall -SIGUSR1 waybar 2>/dev/null

    # 2. Restore saved visual values (NO RELOAD NEEDED)
    restore_visual_state

    # 3. Clean up saved values file
    rm -f "$SAVED_VALUES"

    notify-send -u low "Zen Mode" "DISABLED"
fi
