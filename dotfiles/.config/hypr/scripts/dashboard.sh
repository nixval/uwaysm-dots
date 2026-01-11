#!/usr/bin/env bash

# =============================================================================
# HYPRLAND DASHBOARD - Unified Control Center
# =============================================================================
# Central launcher for all GUI scripts and utilities
# Usage: SUPER + \
# =============================================================================

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# MENU ENTRIES
# =============================================================================

MENU_ITEMS="\
🎨 Visual Settings
🎨 Rofi Theme Selector
🎨 Border Color
🎬 Animation Presets
🎨 Theme Switcher
🖼️ Wallpaper
🐚 Shell Switcher
📱 System Tools
⚙️ Modes
⚙️ Zen Mode
⚙️ Focus Mode
⚙️ Game Mode"

# =============================================================================
# ACTION HANDLERS
# =============================================================================

launch_action() {
    case "$1" in
        "🎨 Visual Settings")
            # GTK dashboard with sliders (gaps, opacity, blur)
            "$SCRIPT_DIR/ui/settings.py"
            ;;
        "🎨 Rofi Theme Selector")
            # Live rofi theme preview and selection
            "$SCRIPT_DIR/ui/rofi_theme_selector.sh"
            ;;
        "🎨 Border Color")
            "$SCRIPT_DIR/ui/border_color.sh" --gui
            ;;
        "🎬 Animation Presets")
            "$SCRIPT_DIR/ui/animation_switcher.sh" --gui
            ;;
        "🎨 Theme Switcher")
            "$SCRIPT_DIR/wallpaper/theme_switch.sh"
            ;;
        "🖼️ Wallpaper")
            # Open wallpaper submenu
            "$0" --wallpaper
            ;;
        "🐚 Shell Switcher")
            "$SCRIPT_DIR/shell/shell_gui.sh"
            ;;
        "📱 System Tools")
            # Open system submenu
            "$0" --system
            ;;
        "⚙️ Modes")
            # Open modes submenu
            "$0" --modes
            ;;
        "⚙️ Zen Mode")
            "$SCRIPT_DIR/ui/zenmode.sh"
            ;;
        "⚙️ Focus Mode")
            "$SCRIPT_DIR/system/focusmode.sh"
            ;;
        "⚙️ Game Mode")
            "$SCRIPT_DIR/system/gamemode.sh"
            ;;
        *)
            echo "Unknown action: $1"
            exit 1
            ;;
    esac
}

# =============================================================================
# SUBMENUS
# =============================================================================

show_wallpaper_menu() {
    WALL_MENU="\
🖼️ Select Wallpaper
🖼️ Multi-Monitor
🖼️ Random Wallpaper
🔙 Back to Main"

    CHOICE=$(echo "$WALL_MENU" | rofi -dmenu -i -p "Wallpaper")

    case "$CHOICE" in
        "🖼️ Select Wallpaper")
            "$SCRIPT_DIR/wallpaper/wallpaper_selector_v3.sh"
            ;;
        "🖼️ Multi-Monitor")
            "$SCRIPT_DIR/wallpaper/wallpaper_multimonitor.sh" select
            ;;
        "🖼️ Random Wallpaper")
            "$SCRIPT_DIR/wallpaper/random_wallpaper.sh"
            ;;
        "🔙 Back to Main")
            exec "$0"
            ;;
    esac
}

show_system_menu() {
    SYS_MENU="\
📱 Keybinds Hint
📱 Startup Manager
📱 Theme Profile
📱 Dotfiles Manager
🔙 Back to Main"

    CHOICE=$(echo "$SYS_MENU" | rofi -dmenu -i -p "System Tools")

    case "$CHOICE" in
        "📱 Keybinds Hint")
            "$SCRIPT_DIR/launcher/keybinds_hint.sh"
            ;;
        "📱 Startup Manager")
            "$SCRIPT_DIR/system/startup_manager.sh" --gui
            ;;
        "📱 Theme Profile")
            "$SCRIPT_DIR/ui/theme_profile.sh" --gui
            ;;
        "📱 Dotfiles Manager")
            "$SCRIPT_DIR/launcher/dotfiles_gui.sh"
            ;;
        "🔙 Back to Main")
            exec "$0"
            ;;
    esac
}

show_modes_menu() {
    MODES_MENU="\
⚙️ Zen Mode
⚙️ Focus Mode
⚙️ Game Mode
🔙 Back to Main"

    CHOICE=$(echo "$MODES_MENU" | rofi -dmenu -i -p "Modes")

    case "$CHOICE" in
        "⚙️ Zen Mode")
            "$SCRIPT_DIR/ui/zenmode.sh"
            ;;
        "⚙️ Focus Mode")
            "$SCRIPT_DIR/system/focusmode.sh"
            ;;
        "⚙️ Game Mode")
            "$SCRIPT_DIR/system/gamemode.sh"
            ;;
        "🔙 Back to Main")
            exec "$0"
            ;;
    esac
}

# =============================================================================
# MAIN MENU
# =============================================================================

main() {
    # Check if called with submenu flag
    case "$1" in
        --wallpaper)
            show_wallpaper_menu
            ;;
        --system)
            show_system_menu
            ;;
        --modes)
            show_modes_menu
            ;;
        *)
            # Show main menu
            CHOICE=$(echo "$MENU_ITEMS" | rofi -dmenu -i -p "Dashboard")

            [ -z "$CHOICE" ] && exit 0  # Exit if cancelled

            launch_action "$CHOICE"
            ;;
    esac
}

main "$@"

# =============================================================================
# NOTES
# =============================================================================
#
# Main Menu:
#   - Visual Settings: GTK dashboard with sliders (gaps, opacity, blur)
#   - Rofi Theme Selector: Live preview & select rofi themes
#   - Border Color: Quick border color picker
#   - Animation Presets: Switch between animation styles
#   - Theme Switcher: Change matugen color scheme
#   - Wallpaper: Wallpaper submenu
#   - Shell Switcher: Switch between shell configurations
#   - System Tools: System submenu
#   - Modes: Mode toggles (Zen, Focus, Game)
#
# Wallpaper submenu includes:
#   - Select Wallpaper: Full wallpaper selector with previews
#   - Multi-Monitor: Per-monitor wallpaper setup
#   - Random Wallpaper: Quick random wallpaper
#
# Quick visual adjustments (use keybinds):
#   - Gaps:     SUPER + G / SUPER + ALT + G
#   - Opacity:  SUPER + O
#   - Blur:     SUPER + B / SUPER + ALT + B
#   - Border:   SUPER + H
#
 =============================================================================
