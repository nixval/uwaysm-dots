#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# ANIMATION PRESET SWITCHER
# -----------------------------------------------------------------------------
# Switch between animation presets
# Usage: ./animation_switcher.sh [preset_name]
# -----------------------------------------------------------------------------

PRESETS_DIR="$HOME/.config/hypr/scripts/ui/animation_presets"
GENERATED_FILE="$HOME/.config/hypr/generated/animations.conf"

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

# Main logic
case "$1" in
    list|--list|-l)
        list_presets
        ;;
    "")
        echo -e "${BLUE}ANIMATION PRESET SWITCHER${NC}"
        echo
        list_presets
        echo -e "${YELLOW}Usage:${NC} $0 [preset_name]"
        echo
        echo -e "${YELLOW}Example:${NC} $0 default"
        ;;
    *)
        apply_preset "$1"
        ;;
esac
