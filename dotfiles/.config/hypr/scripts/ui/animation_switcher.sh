#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# ANIMATION PRESET SWITCHER V2.0 (UNIFIED GUI + CLI)
# -----------------------------------------------------------------------------
# Switch between animation presets
# Usage: ./animation_switcher.sh [preset_name|gui|list]
#        ./animation_switcher.sh --gui          # Launch GUI mode
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Source paths
source "$SCRIPT_DIR/../lib/paths.sh" 2>/dev/null || true

PRESETS_DIR="$SCRIPT_DIR/animation_presets"
GENERATED_FILE="$HYPR_TUNE_STATE/animations.conf"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

# List available presets
list_presets() {
    echo -e "${BLUE}Available Presets:${NC}"
    echo
    for preset in "$PRESETS_DIR"/*.conf; do
        if [ -f "$preset" ]; then
            local basename=$(basename "$preset" .conf)
            local desc=$(grep "# --- Preset" "$preset" | sed 's/# --- Preset [0-9]*: //' | sed 's/ ---.*//' | head -1)
            echo -e "  ${GREEN}$basename${NC} - $desc"
        fi
    done
    echo
}

# Apply preset
apply_preset() {
    local preset_name="$1"
    local preset_file="$PRESETS_DIR/${preset_name}.conf"

    if [ ! -f "$preset_file" ]; then
        echo -e "${RED}Error: Preset not found: $preset_name${NC}"
        echo -e "${YELLOW}Available presets:${NC}"
        list_presets
        exit 1
    fi

    echo -e "${BLUE}Applying preset: $preset_name${NC}"

    # Copy preset to generated file
    cp "$preset_file" "$GENERATED_FILE"

    # Reload Hyprland
    hyprctl reload

    echo -e "${GREEN}✓ Preset applied: $preset_name${NC}"
    notify-send -u low "Animation Preset" "Applied: $preset_name"
}

# =============================================================================
# GUI FUNCTIONS (Rofi-based)
# =============================================================================

# Get all available presets
get_presets() {
    find "$PRESETS_DIR" -name "*.conf" -exec basename {} .conf \; 2>/dev/null | sort
}

# Get preset description
get_preset_desc() {
    local preset="$1"
    local preset_file="$PRESETS_DIR/${preset}.conf"

    if [ -f "$preset_file" ]; then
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

    local rofi_input=""
    for preset in "${presets[@]}"; do
        rofi_input+="$preset\n"
    done

    local selected=$(echo -e "$rofi_input" | rofi -dmenu \
        -p "Select Animation Preset" \
        -theme-str 'window { width: 350px; }' \
        -theme-str 'listview { lines: 5; }' \
        -theme-str 'element { padding: 12px; }' \
        -theme-str 'element-text { font: "JetBrainsMono Nerd Font 12"; }' \
        -i)

    if [ -n "$selected" ]; then
        apply_preset "$selected"
    fi
}

# Launch GUI mode
launch_gui() {
    show_preset_selector
}

# Main logic
case "$1" in
    list|--list|-l)
        list_presets
        ;;
    gui|--gui)
        launch_gui
        ;;
    "")
        echo -e "${BLUE}ANIMATION PRESET SWITCHER${NC}"
        echo
        list_presets
        echo -e "${YELLOW}Usage:${NC} $0 [preset_name|gui|list]"
        echo
        echo -e "${YELLOW}Examples:${NC}"
        echo "  $0 default          # Apply 'default' preset"
        echo "  $0 gui             # Launch GUI selector"
        echo "  $0 list            # List all presets"
        ;;
    *)
        apply_preset "$1"
        ;;
esac
