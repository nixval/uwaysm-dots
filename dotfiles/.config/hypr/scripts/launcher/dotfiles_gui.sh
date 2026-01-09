#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# DOTFILES MANAGER - ROFI GUI
# -----------------------------------------------------------------------------
# Visual dotfiles manager using Rofi
# Usage: ./dotfiles_gui.sh
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_SCRIPT="$SCRIPT_DIR/../system/dotfiles_manager.sh"

# Show action menu
show_main_menu() {
    local actions="Create Backup\nRestore Backup\nList Backups\nClean Old Backups\nSync to GitHub\nView Status\nView Changes"
    local selected=$(echo -e "$actions" | rofi -dmenu \
        -p "Dotfiles Manager" \
        -theme-str 'window { width: 400px; }' \
        -theme-str 'listview { lines: 7; }' \
        -theme-str 'element { padding: 10px; }' \
        -i)

    case "$selected" in
        "Create Backup")
            bash "$DOTFILES_SCRIPT" backup
            notify-send -u low "Dotfiles" "Backup created successfully"
            ;;
        "Restore Backup")
            # Get list of backups
            local backups=($(ls -t ~/.cache/dotfiles_backups/backup_*.tar.gz 2>/dev/null | xargs -n 1 basename))

            if [ ${#backups[@]} -eq 0 ]; then
                notify-send -u critical "Dotfiles" "No backups found!"
                exit 1
            fi

            # Show backup selector
            local backup=$(printf "%s\n" "${backups[@]}" | sed 's/backup_//;s/.tar.gz//' | rofi -dmenu \
                -p "Select Backup to Restore" \
                -theme-str 'window { width: 500px; }' \
                -theme-str 'listview { lines: 8; }' \
                -i)

            if [ -n "$backup" ]; then
                bash "$DOTFILES_SCRIPT" restore "backup_$backup"
            fi
            ;;
        "List Backups")
            local list=$(bash "$DOTFILES_SCRIPT" list)
            echo -e "$list" | rofi -dmenu -p "Available Backups" \
                -theme-str 'window { width: 600px; }' \
                -theme-str 'listview { lines: 10; }' \
                -i
            ;;
        "Clean Old Backups")
            bash "$DOTFILES_SCRIPT" clean
            notify-send -u low "Dotfiles" "Old backups cleaned"
            ;;
        "Sync to GitHub")
            bash "$DOTFILES_SCRIPT" sync
            notify-send -u low "Dotfiles" "Synced to GitHub"
            ;;
        "View Status")
            local status=$(bash "$DOTFILES_SCRIPT" status)
            echo -e "$status" | rofi -dmenu -p "Git Status" \
                -theme-str 'window { width: 800px; }' \
                -theme-str 'listview { lines: 20; }' \
                -i
            ;;
        "View Changes")
            local diff=$(bash "$DOTFILES_SCRIPT" diff)
            echo -e "$diff" | rofi -dmenu -p "Uncommitted Changes" \
                -theme-str 'window { width: 800px; }' \
                -theme-str 'listview { lines: 20; }' \
                -i
            ;;
    esac
}

# Quick backup action
quick_backup() {
    bash "$DOTFILES_SCRIPT" backup
    local result=$?
    if [ $result -eq 0 ]; then
        notify-send -u low "Dotfiles" "Backup created successfully"
    else
        notify-send -u critical "Dotfiles" "Backup failed!"
    fi
}

# Main logic
case "$1" in
    backup|--backup)
        quick_backup
        ;;
    *)
        show_main_menu
        ;;
esac
