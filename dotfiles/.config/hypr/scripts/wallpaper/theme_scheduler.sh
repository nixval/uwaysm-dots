#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# SMART THEME SCHEDULER V1.0
# -----------------------------------------------------------------------------
# Automatically switches themes based on time of day
# Integrates with systemd user timer for automatic scheduling
# Usage:
#   ./theme_scheduler.sh enable    # Enable automatic scheduling
#   ./theme_scheduler.sh disable   # Disable automatic scheduling
#   ./theme_scheduler.sh now       # Apply theme for current time
#   ./theme_scheduler.sh status    # Show current status
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
THEME_APPLY="$SCRIPT_DIR/theme_apply_v2.sh"
CONFIG_DIR="$HOME/.config/hypr"
SOURCES_FILE="$CONFIG_DIR/wallpaper_sources.json"
STATE_DIR="$CONFIG_DIR/generated"

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

# Theme schedules (can be customized)
MORNING_START=6
MORNING_END=12
AFTERNOON_END=18
EVENING_END=22

# Theme types
MORNING_THEME="scheme-tonal-spot"
DAY_THEME="scheme-vibrant"
EVENING_THEME="scheme-expressive"
NIGHT_THEME="scheme-monochrome"

# Wallpaper folders
MORNING_WALLPAPER="$HOME/Pictures/wallpapers/morning"
DAY_WALLPAPER="$HOME/Pictures/wallpapers/day"
EVENING_WALLPAPER="$HOME/Pictures/wallpapers/evening"
NIGHT_WALLPAPER="$HOME/Pictures/wallpapers/night"

# Get current hour (0-23)
get_current_hour() {
    date +%H
}

# Get time period
get_time_period() {
    local hour=$(get_current_hour)

    if [ "$hour" -ge "$MORNING_START" ] && [ "$hour" -lt "$MORNING_END" ]; then
        echo "morning"
    elif [ "$hour" -ge "$MORNING_END" ] && [ "$hour" -lt "$AFTERNOON_END" ]; then
        echo "day"
    elif [ "$hour" -ge "$AFTERNOON_END" ] && [ "$hour" -lt "$EVENING_END" ]; then
        echo "evening"
    else
        echo "night"
    fi
}

# Get random wallpaper from folder
get_random_wallpaper() {
    local folder="$1"

    if [ ! -d "$folder" ]; then
        # Fallback to default wallpaper folder
        folder="$HOME/Pictures/wallpapers"
    fi

    if [ -d "$folder" ]; then
        find "$folder" -type f \( -iname "*.jpg" -o -iname "*.png" -o -iname "*.jpeg" -o -iname "*.webp" \) | shuf -n 1
    fi
}

# Apply theme for current time
apply_theme_now() {
    local period=$(get_time_period)
    local hour=$(get_current_hour)

    echo -e "${BLUE}Current time: $hour:00${NC}"
    echo -e "${BLUE}Time period: $period${NC}"

    # Determine theme type
    local theme_type
    local wallpaper_folder
    local period_name

    case "$period" in
        morning)
            theme_type="$MORNING_THEME"
            wallpaper_folder="$MORNING_WALLPAPER"
            period_name="Morning"
            ;;
        day)
            theme_type="$DAY_THEME"
            wallpaper_folder="$DAY_WALLPAPER"
            period_name="Day"
            ;;
        evening)
            theme_type="$EVENING_THEME"
            wallpaper_folder="$EVENING_WALLPAPER"
            period_name="Evening"
            ;;
        night)
            theme_type="$NIGHT_THEME"
            wallpaper_folder="$NIGHT_WALLPAPER"
            period_name="Night"
            ;;
    esac

    # Save theme type
    mkdir -p "$STATE_DIR"
    echo "$theme_type" > "$STATE_DIR/matugen_type"

    echo -e "${YELLOW}Theme type: $theme_type${NC}"
    echo -e "${YELLOW}Period: $period_name${NC}"

    # Get wallpaper
    local wallpaper=$(get_random_wallpaper "$wallpaper_folder")

    if [ -z "$wallpaper" ]; then
        echo -e "${RED}Error: No wallpapers found in $wallpaper_folder${NC}"
        exit 1
    fi

    echo -e "${GREEN}Applying wallpaper: $(basename "$wallpaper")${NC}"

    # Apply theme
    uwsm app -- "$THEME_APPLY" "$wallpaper"

    # Send notification
    notify-send -u low "🎨 Theme Update" "Switched to $period_name theme"
}

# Enable systemd timer
enable_scheduler() {
    echo -e "${BLUE}Enabling theme scheduler...${NC}"

    # Create systemd service file
    local service_file="$HOME/.config/systemd/user/theme-scheduler.service"
    local timer_file="$HOME/.config/systemd/user/theme-scheduler.timer"

    mkdir -p "$(dirname "$service_file")"

    cat > "$service_file" << EOF
[Unit]
Description=Smart Theme Scheduler
After=graphical-session.target

[Service]
Type=oneshot
ExecStart=%h/.config/hypr/scripts/wallpaper/theme_scheduler.sh now
EOF

    cat > "$timer_file" << EOF
[Unit]
Description=Run theme scheduler every hour
PartOf=graphical-session.target

[Timer]
OnBootSec=1min
OnUnitActiveSec=1h
EOF

    # Reload systemd and enable timer
    systemctl --user daemon-reload
    systemctl --user enable theme-scheduler.timer
    systemctl --user start theme-scheduler.timer

    echo -e "${GREEN}✓ Theme scheduler enabled${NC}"
    echo -e "${YELLOW}Themes will update automatically every hour${NC}"
}

# Disable systemd timer
disable_scheduler() {
    echo -e "${BLUE}Disabling theme scheduler...${NC}"

    systemctl --user stop theme-scheduler.timer 2>/dev/null
    systemctl --user disable theme-scheduler.timer 2>/dev/null

    echo -e "${GREEN}✓ Theme scheduler disabled${NC}"
}

# Show status
show_status() {
    echo -e "${BLUE}Theme Scheduler Status${NC}"
    echo

    # Check if timer is active
    if systemctl --user is-active theme-scheduler.timer >/dev/null 2>&1; then
        echo -e "${GREEN}Status: Active${NC}"
        echo -e "Next run: $(systemctl --user list-timers theme-scheduler.timer | tail -n 1 | awk '{print $1}')"
    else
        echo -e "${YELLOW}Status: Inactive${NC}"
    fi

    echo
    echo -e "${BLUE}Current Time: $(date '+%H:%M')${NC}"
    echo -e "${BLUE}Time Period: $(get_time_period)${NC}"

    # Show current theme type
    if [ -f "$STATE_DIR/matugen_type" ]; then
        echo -e "${BLUE}Theme Type: $(cat "$STATE_DIR/matugen_type")${NC}"
    fi

    echo
    echo -e "${YELLOW}Schedule:${NC}"
    echo "  Morning ($MORNING_START:00 - $MORNING_END:00): $MORNING_THEME"
    echo "  Day ($MORNING_END:00 - $AFTERNOON_END:00): $DAY_THEME"
    echo "  Evening ($AFTERNOON_END:00 - $EVENING_END:00): $EVENING_THEME"
    echo "  Night ($EVENING_END:00 - $MORNING_START:00): $NIGHT_THEME"
}

# Help function
show_help() {
    cat << EOF
${BLUE}SMART THEME SCHEDULER${NC}
${GREEN}Usage:${NC} $0 [command]

${YELLOW}Commands:${NC}
  enable          Enable automatic theme scheduling
  disable         Disable automatic theme scheduling
  now             Apply theme for current time immediately
  status          Show scheduler status and current configuration

${YELLOW}Theme Schedule:${NC}
  Morning (06:00-12:00):  Light, energetic themes
  Day (12:00-18:00):      Vibrant, productive themes
  Evening (18:00-22:00):  Warm, relaxed themes
  Night (22:00-06:00):    Dark, calm themes

${YELLOW}How it works:${NC}
  - Uses systemd user timer to check every hour
  - Automatically switches wallpaper and color scheme
  - Applies appropriate Matugen theme for time of day

${YELLOW}Customization:${NC}
  Edit this script to change:
  - Time ranges (MORNING_START, etc.)
  - Theme types (MORNING_THEME, etc.)
  - Wallpaper folders (MORNING_WALLPAPER, etc.)

${YELLOW}Examples:${NC}
  $0 enable          # Enable automatic scheduling
  $0 now             # Apply theme for current time
  $0 status          # Check if scheduler is running

EOF
}

# Main logic
case "$1" in
    enable|start)
        enable_scheduler
        ;;
    disable|stop)
        disable_scheduler
        ;;
    now|apply)
        apply_theme_now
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
