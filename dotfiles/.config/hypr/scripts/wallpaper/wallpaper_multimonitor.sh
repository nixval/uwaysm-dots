#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# MULTI-MONITOR WALLPAPER SYSTEM V1.0
# -----------------------------------------------------------------------------
# Set different wallpapers for each monitor
# Usage: ./wallpaper_multimonitor.sh [monitor] [wallpaper_path]
#        ./wallpaper_multimonitor.sh --sync [wallpaper_path]  # Same on all
#        ./wallpaper_multimonitor.sh --swap                   # Swap monitors
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/paths.sh" 2>/dev/null || true

STATE_DIR="$HYPR_TUNE_STATE"
WALLPAPER_STATE="$STATE_DIR/wallpaper_multimonitor.conf"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

# Ensure state directory exists
mkdir -p "$STATE_DIR"

# Initialize state file if not exists
if [ ! -f "$WALLPAPER_STATE" ]; then
    cat > "$WALLPAPER_STATE" << EOF
# Multi-Monitor Wallpaper State
[monitors]
EOF
fi

# Get all monitors
get_monitors() {
    hyprctl monitors -j | jq -r '.[].name' | sort
}

# Get focused monitor
get_focused_monitor() {
    hyprctl monitors -j | jq -r '.[] | select(.focused) | .name'
}

# Set wallpaper for specific monitor
set_wallpaper() {
    local monitor="$1"
    local wallpaper="$2"

    if [ ! -f "$wallpaper" ]; then
        echo -e "${RED}Error: Wallpaper not found: $wallpaper${NC}"
        exit 1
    fi

    echo -e "${BLUE}Setting wallpaper for $monitor${NC}"
    swww img "$wallpaper" --outputs "$monitor"

    # Update state
    update_state "$monitor" "$wallpaper"

    # Apply theme (optional - can be disabled for faster switching)
    read -p "Apply theme to new wallpaper? (y/N) " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        uwsm app -- "$SCRIPT_DIR/theme_apply.sh" "$wallpaper"
    fi

    echo -e "${GREEN}✓ Wallpaper set${NC}"
}

# Set same wallpaper on all monitors
set_wallpaper_sync() {
    local wallpaper="$1"

    if [ ! -f "$wallpaper" ]; then
        echo -e "${RED}Error: Wallpaper not found: $wallpaper${NC}"
        exit 1
    fi

    echo -e "${BLUE}Setting wallpaper on all monitors${NC}"

    for monitor in $(get_monitors); do
        swww img "$wallpaper" --outputs "$monitor"
        update_state "$monitor" "$wallpaper"
    done

    # Apply theme
    uwsm app -- "$SCRIPT_DIR/theme_apply.sh" "$wallpaper"

    echo -e "${GREEN}✓ Wallpaper set on all monitors${NC}"
}

# Swap wallpapers between monitors
swap_wallpapers() {
    local monitors=($(get_monitors))

    if [ ${#monitors[@]} -lt 2 ]; then
        echo -e "${RED}Error: Need at least 2 monitors to swap${NC}"
        exit 1
    fi

    echo -e "${BLUE}Swapping wallpapers between monitors${NC}"

    # Read current state
    declare -A current_wallpapers
    while IFS='=' read -r key value; do
        if [[ $key =~ ^monitor_ ]]; then
            local monitor_name=$(echo "$key" | sed 's/monitor_//')
            current_wallpapers[$monitor_name]="$value"
        fi
    done < <(grep -E '^monitor_' "$WALLPAPER_STATE" | sed 's/"//g')

    # Swap wallpapers (first two monitors)
    local monitor1="${monitors[0]}"
    local monitor2="${monitors[1]}"
    local wallpaper1="${current_wallpapers[$monitor1]}"
    local wallpaper2="${current_wallpapers[$monitor2]}"

    if [ -n "$wallpaper1" ] && [ -n "$wallpaper2" ]; then
        swww img "$wallpaper2" --outputs "$monitor1"
        swww img "$wallpaper1" --outputs "$monitor2"
        update_state "$monitor1" "$wallpaper2"
        update_state "$monitor2" "$wallpaper1"
        echo -e "${GREEN}✓ Swapped $monitor1 <-> $monitor2${NC}"
    else
        echo -e "${YELLOW}Warning: Could not swap - missing wallpaper state${NC}"
    fi
}

# Update state file
update_state() {
    local monitor="$1"
    local wallpaper="$2"

    # Remove old entry for this monitor
    sed -i "/^monitor_${monitor}=/d" "$WALLPAPER_STATE"

    # Add new entry
    echo "monitor_${monitor}=\"${wallpaper}\"" >> "$WALLPAPER_STATE"
}

# Show current state
show_state() {
    echo -e "${BLUE}Current Multi-Monitor Wallpaper State:${NC}"
    echo

    echo -e "${YELLOW}Monitors:${NC}"
    hyprctl monitors -j | jq -r '.[] | "\(.name) (\(.width)x\(.height))"'
    echo

    echo -e "${YELLOW}Wallpapers:${NC}"
    if [ -f "$WALLPAPER_STATE" ]; then
        grep -E "^monitor_" "$WALLPAPER_STATE" | while read -r line; do
            local monitor=$(echo "$line" | cut -d'=' -f1 | sed 's/monitor_//')
            local path=$(echo "$line" | cut -d'"' -f2)
            local filename=$(basename "$path")
            echo -e "  ${GREEN}$monitor${NC}: $filename"
            echo -e "    → $path"
        done
    else
        echo -e "  ${YELLOW}No state found${NC}"
    fi
}

# Interactive wallpaper selector
interactive_select() {
    local monitor="$1"

    if [ -z "$monitor" ]; then
        monitor=$(get_focused_monitor)
    fi

    echo -e "${BLUE}Selecting wallpaper for: $monitor${NC}"

    # Launch wallpaper selector and capture output
    local selected_wallpaper=$("$SCRIPT_DIR/wallpaper_selector_v2.sh" 2>&1)

    if [ -n "$selected_wallpaper" ] && [ -f "$selected_wallpaper" ]; then
        set_wallpaper "$monitor" "$selected_wallpaper"
    else
        echo -e "${YELLOW}No wallpaper selected${NC}"
    fi
}

# Help function
show_help() {
    cat << EOF
${BLUE}MULTI-MONITOR WALLPAPER SYSTEM${NC}
${GREEN}Usage:${NC} $0 [command] [options]

${YELLOW}Commands:${NC}
  set <monitor> <path>       Set wallpaper for specific monitor
  sync <path>                Set same wallpaper on all monitors
  swap                       Swap wallpapers between monitors
  select [monitor]           Interactive select wallpaper for monitor
  state                      Show current wallpaper state
  list                       List all monitors

${YELLOW}Examples:${NC}
  $0 set eDP-1 ~/Pictures/wallpaper1.png        # Set for eDP-1
  $0 sync ~/Pictures/wallpaper.png              # Same on all
  $0 swap                                       # Swap between monitors
  $0 select HDMI-A-1                            # Interactive for HDMI-A-1

${YELLOW}Monitor Names:${NC}
  Use 'list' command to see available monitors

EOF
}

# Main logic
case "$1" in
    set)
        set_wallpaper "$2" "$3"
        ;;
    sync)
        set_wallpaper_sync "$2"
        ;;
    swap)
        swap_wallpapers
        ;;
    select)
        interactive_select "$2"
        ;;
    state|status)
        show_state
        ;;
    list|--list|-l)
        echo -e "${BLUE}Available Monitors:${NC}"
        hyprctl monitors -j | jq -r '.[] | "\(.name) (\(.width)x\(.height)) - \(.focused == "true" ? "[FOCUSED]" : "")"'
        ;;
    help|--help|-h|"")
        show_help
        ;;
    *)
        echo -e "${RED}Error: Unknown command '$1'${NC}"
        echo
        show_help
        exit 1
        ;;
esac
