#!/usr/bin/env bash
# =============================================================================
# BAR MANAGER - Smart Bar Service Controller
# =============================================================================
# Manages multiple bar implementations with companion services
# Usage: bar.sh [start|kill|reload|switch|list|status] [bar_name]
# =============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BAR_DIR="$HOME/.config/hypr/bar"
STATE_FILE="$HOME/.config/hypr/generated/active_bar"
SHELLS_CONF="$HOME/.config/hypr/generated/shells.conf"
EXTRA_DIR="$HOME/.config/hypr/extra"
LOG_FILE="$HOME/.config/hypr/generated/bar.log"

# Ensure state directory exists
mkdir -p "$(dirname "$STATE_FILE")"
mkdir -p "$(dirname "$SHELLS_CONF")"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

# Logging
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*" >> "$LOG_FILE"
}

# Get all available bars by scanning directory
get_available_bars() {
    find "$BAR_DIR" -mindepth 1 -maxdepth 1 -type d | while read -r dir; do
        basename "$dir"
    done | sort
}

# Get active bar from state file
get_active_bar() {
    if [ -f "$STATE_FILE" ]; then
        cat "$STATE_FILE"
    else
        # Default to "default" bar
        echo "default"
    fi
}

# Ensure bar scripts are executable
ensure_executable() {
    local bar="$1"
    local bar_path="$BAR_DIR/$bar"

    for script in start.sh kill.sh reload.sh; do
        if [ -f "$bar_path/$script" ]; then
            chmod +x "$bar_path/$script" 2>/dev/null || log "Warning: Could not chmod $bar/$script"
        fi
    done
}

# Validate bar exists
validate_bar() {
    local bar="$1"

    if [ ! -d "$BAR_DIR/$bar" ]; then
        echo -e "${RED}Error: Bar '$bar' not found${NC}"
        echo -e "${YELLOW}Available bars:${NC}"
        list_bars
        exit 1
    fi
}

# Start a bar
start_bar() {
    local bar="${1:-$(get_active_bar)}"

    validate_bar "$bar"
    ensure_executable "$bar"

    local start_script="$BAR_DIR/$bar/start.sh"

    if [ ! -f "$start_script" ]; then
        echo -e "${RED}Error: $bar/start.sh not found${NC}"
        exit 1
    fi

    echo -e "${BLUE}Starting bar: $bar${NC}"
    log "Starting bar: $bar"

    # Execute start script
    if "$start_script"; then
        # Update state file
        echo "$bar" > "$STATE_FILE"

        # Update shells.conf to source correct extra config
        update_shells_conf "$bar"

        echo -e "${GREEN}✓ Bar started: $bar${NC}"
        log "Bar started successfully: $bar"
        notify-send -u low "Bar Manager" "Started: $bar"
    else
        echo -e "${RED}✗ Failed to start bar: $bar${NC}"
        log "Failed to start bar: $bar"

        # Try fallback to default
        if [ "$bar" != "default" ]; then
            echo -e "${YELLOW}Attempting fallback to default bar...${NC}"
            log "Fallback to default bar"
            start_bar "default"
        fi
        exit 1
    fi
}

# Kill a bar
kill_bar() {
    local bar="${1:-$(get_active_bar)}"

    validate_bar "$bar"
    ensure_executable "$bar"

    local kill_script="$BAR_DIR/$bar/kill.sh"

    if [ ! -f "$kill_script" ]; then
        echo -e "${RED}Error: $bar/kill.sh not found${NC}"
        exit 1
    fi

    echo -e "${BLUE}Stopping bar: $bar${NC}"
    log "Stopping bar: $bar"

    # Execute kill script
    if "$kill_script"; then
        echo -e "${GREEN}✓ Bar stopped: $bar${NC}"
        log "Bar stopped successfully: $bar"
        notify-send -u low "Bar Manager" "Stopped: $bar"
    else
        echo -e "${RED}✗ Failed to stop bar: $bar${NC}"
        log "Failed to stop bar: $bar"
        exit 1
    fi
}

# Reload a bar
reload_bar() {
    local bar="${1:-$(get_active_bar)}"

    validate_bar "$bar"
    ensure_executable "$bar"

    local reload_script="$BAR_DIR/$bar/reload.sh"

    if [ ! -f "$reload_script" ]; then
        # No reload script, skip silently
        log "No reload script for $bar, skipping"
        exit 0
    fi

    echo -e "${BLUE}Reloading bar: $bar${NC}"
    log "Reloading bar: $bar"

    # Execute reload script
    if "$reload_script"; then
        echo -e "${GREEN}✓ Bar reloaded: $bar${NC}"
        log "Bar reloaded successfully: $bar"
    else
        echo -e "${RED}✗ Failed to reload bar: $bar${NC}"
        log "Failed to reload bar: $bar"
        exit 1
    fi
}

# Switch between bars
switch_bar() {
    local new_bar="$1"

    if [ -z "$new_bar" ]; then
        echo -e "${RED}Error: Please specify a bar${NC}"
        echo -e "${YELLOW}Usage: $0 switch <bar_name>${NC}"
        exit 1
    fi

    validate_bar "$new_bar"

    local current_bar=$(get_active_bar)

    if [ "$current_bar" = "$new_bar" ]; then
        echo -e "${YELLOW}Already using bar: $new_bar${NC}"
        exit 0
    fi

    echo -e "${BLUE}Switching bar: $current_bar → $new_bar${NC}"
    log "Switching bar: $current_bar → $new_bar"

    # Kill current bar
    kill_bar "$current_bar"

    # Small delay to ensure clean shutdown
    sleep 0.5

    # Update state BEFORE starting new bar
    echo "$new_bar" > "$STATE_FILE"

    # Update shells.conf to source correct extra config
    update_shells_conf "$new_bar"

    # Start new bar
    start_bar "$new_bar"

    # Reload Hyprland to apply new extra config
    echo -e "${BLUE}Reloading Hyprland to apply new config...${NC}"
    log "Reloading Hyprland after bar switch"
    if command -v uwsm &>/dev/null; then
        uwsm app -- hyprctl reload
    else
        hyprctl reload
    fi

    echo -e "${GREEN}✓ Bar switched to: $new_bar${NC}"
    notify-send -u low "Bar Manager" "Switched to: $new_bar"
}

# List available bars
list_bars() {
    local current_bar=$(get_active_bar)

    echo -e "${BLUE}Available Bars:${NC}"
    echo

    for bar in $(get_available_bars); do
        if [ "$bar" = "$current_bar" ]; then
            echo -e "  ${GREEN}● $bar${NC} ${YELLOW}(active)${NC}"
        else
            echo -e "    $bar"
        fi
    done

    echo
}

# Update generated/shells.conf to source correct extra config
update_shells_conf() {
    local bar="$1"
    local extra_conf="$EXTRA_DIR/${bar}.conf"

    # Create/update shells.conf
    cat > "$SHELLS_CONF" << EOF
# Auto-generated by bar.sh
# Source extra config for: $bar
source = $extra_conf
EOF

    log "Updated shells.conf to source: $extra_conf"
}

# Show status
show_status() {
    local current_bar=$(get_active_bar)

    echo -e "${BLUE}Bar Status${NC"
    echo
    echo -e "${YELLOW}Active Bar:${NC} $current_bar"
    echo -e "${YELLOW}State File:${NC} $STATE_FILE"
    echo -e "${YELLOW}Log File:${NC} $LOG_FILE"
    echo

    # Check if bar is running
    case "$current_bar" in
        default)
            if pgrep -x "waybar" >/dev/null; then
                echo -e "${GREEN}● Waybar is running${NC}"
            else
                echo -e "${RED}✗ Waybar is not running${NC}"
            fi
            ;;
        dms)
            if pgrep -f "dms" >/dev/null; then
                echo -e "${GREEN}● DMS is running${NC}"
            else
                echo -e "${RED}✗ DMS is not running${NC}"
            fi
            ;;
        noctalia)
            if pgrep -f "noctalia" >/dev/null; then
                echo -e "${GREEN}● Noctalia is running${NC}"
            else
                echo -e "${RED}✗ Noctalia is not running${NC}"
            fi
            ;;
    esac
}

# Show help
show_help() {
    cat << EOF
${BLUE}BAR MANAGER${NC}
${GREEN}Usage:${NC} $0 [command] [options]

${YELLOW}Commands:${NC}
  start [bar]       Start a bar (defaults to active)
  kill [bar]        Stop a bar (defaults to active)
  reload [bar]      Reload a bar (defaults to active)
  switch <bar>      Switch to different bar
  list              List all available bars
  status            Show current bar status

${YELLOW}Examples:${NC}
  $0 start                    # Start active bar (or default)
  $0 switch dms               # Switch to DMS bar
  $0 reload                   # Reload current bar
  $0 list                     # List all bars

${YELLOW}Directory:${NC}
  $BAR_DIR

EOF
    list_bars
}

# Main logic
case "$1" in
    start)
        start_bar "$2"
        ;;
    kill|stop)
        kill_bar "$2"
        ;;
    reload)
        reload_bar "$2"
        ;;
    switch)
        switch_bar "$2"
        ;;
    list|--list|-l)
        list_bars
        ;;
    status|--status|-s)
        show_status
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
