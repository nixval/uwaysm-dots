#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# ANIMATION PRESET SELECTOR - ROFI GUI
# -----------------------------------------------------------------------------
# Visual animation preset selector using Rofi
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PRESETS_DIR="$SCRIPT_DIR/../ui/animation_presets"
SWITCHER_SCRIPT="$SCRIPT_DIR/../ui/animation_switcher.sh"

# Get all available presets
get_presets() {
    find "$PRESETS_DIR" -name "*.conf" -exec basename {} .conf \; 2>/dev/null | sort
}

# Get preset description
get_preset_desc() {
    local preset="$1"
    local preset_file="$PRESETS_DIR/${preset}.conf"

    if [ -f "$preset_file" ]; then
        # Get first line comment
        grep "# --- Preset" "$preset_file" 2>/dev/null | sed 's/# --- Preset [0-9]*: //' | sed 's/ ---.*//' | head -1 | xargs || echo "$preset"
    else
        echo "Custom preset"
    fi
}

# Show preset selector in Rofi
show_preset_selector() {
    local presets=($(get_presets))

    if [ ${#presets[@]} -eq 0 ]; then
        notify-send -u critical "Animation Presets" "No presets found!"
        exit 1
    fi

    # Build rofi input
    local rofi_input=""
    for preset in "${presets[@]}"; do
        rofi_input+="$preset\n"
    done

    # Show rofi menu
    local selected=$(echo -e "$rofi_input" | rofi -dmenu \
        -p "Select Animation Preset" \
        -theme-str 'window { width: 350px; }' \
        -theme-str 'listview { lines: 5; }' \
        -theme-str 'element { padding: 12px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
        -i)

    if [ -n "$selected" ]; then
        bash "$SWITCHER_SCRIPT" "$selected"
    fi
}

# Show list with descriptions
show_preset_list() {
    local presets=($(get_presets))
    local list_text=""
    for preset in "${presets[@]}"; do
        local desc=$(get_preset_desc "$preset")
        list_text+="▸ $preset\n"
        list_text+="  $desc\n\n"
    done

    echo -e "$list_text" | rofi -dmenu -p "Animation Presets" \
        -theme-str 'window { width: 500px; }' \
        -theme-str 'listview { lines: 10; }' \
        -theme-str 'element { padding: 8px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 11"; }' \
        -i
}

# Main logic
case "$1" in
    list|--list)
        show_preset_list
        ;;
    *)
        show_preset_selector
        ;;
esac
