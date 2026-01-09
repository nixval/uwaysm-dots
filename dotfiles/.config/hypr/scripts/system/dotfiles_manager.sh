#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# DOTFILES MANAGER V1.0
# -----------------------------------------------------------------------------
# Backup, restore, and sync your dotfiles with ease
# Usage: ./dotfiles_manager.sh [command] [options]
# -----------------------------------------------------------------------------

# Configuration
DOTFILES_DIR="$HOME/github/repo/nixval/rice/uwaysm-dots/dotfiles"
BACKUP_DIR="$HOME/.cache/dotfiles_backups"
CONFIG_DIR="$HOME/.config"
MAX_BACKUPS=10
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Ensure backup directory exists
mkdir -p "$BACKUP_DIR"

# Help function
show_help() {
    cat << EOF
${BLUE}DOTFILES MANAGER${NC}
${GREEN}Usage:${NC} $0 [command] [options]

${YELLOW}Commands:${NC}
  backup              Create backup of current dotfiles
  restore <timestamp> Restore from backup (use 'list' to see timestamps)
  list                List all available backups
  clean               Remove old backups (keep last $MAX_BACKUPS)
  sync                Commit and push changes to git
  status              Show git status of dotfiles
  diff                Show uncommitted changes

${YELLOW}Examples:${NC}
  $0 backup                    # Create backup
  $0 restore 20240109_120000    # Restore specific backup
  $0 list                      # List all backups
  $0 clean                     # Clean old backups
  $0 sync                      # Sync to GitHub

EOF
}

# Backup function
backup_dotfiles() {
    local backup_name="backup_${TIMESTAMP}"
    local backup_path="$BACKUP_DIR/$backup_name.tar.gz"

    echo -e "${BLUE}Creating backup: $backup_name${NC}"
    echo -e "${YELLOW}Backing up .config directory...${NC}"

    # Create tarball of .config
    tar -czf "$backup_path" \
        -C "$CONFIG_DIR" \
        hypr waybar kitty rofi swaync matugen fish gtk-3.0 gtk-4.0 wlogout uwsm starship.toml \
        2>/dev/null

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✓ Backup created successfully!${NC}"
        echo -e "  Location: $backup_path"
        echo -e "  Size: $(du -h "$backup_path" | cut -f1)"
    else
        echo -e "${RED}✗ Backup failed!${NC}"
        exit 1
    fi

    # Clean old backups
    clean_old_backups
}

# Restore function
restore_dotfiles() {
    if [ -z "$1" ]; then
        echo -e "${RED}Error: Please provide a backup timestamp${NC}"
        echo -e "${YELLOW}Use '$0 list' to see available backups${NC}"
        exit 1
    fi

    local backup_name="$1"
    local backup_path="$BACKUP_DIR/$backup_name.tar.gz"

    if [ ! -f "$backup_path" ]; then
        echo -e "${RED}Error: Backup not found: $backup_name${NC}"
        exit 1
    fi

    echo -e "${YELLOW}Warning: This will overwrite your current dotfiles!${NC}"
    read -p "Continue? (y/N) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${BLUE}Restore cancelled${NC}"
        exit 0
    fi

    echo -e "${BLUE}Restoring from: $backup_name${NC}"

    # Extract to temp location first
    local temp_dir="/tmp/dotfiles_restore_$TIMESTAMP"
    mkdir -p "$temp_dir"

    tar -xzf "$backup_path" -C "$temp_dir"

    # Copy files back
    cp -rf "$temp_dir"/* "$CONFIG_DIR/"

    # Cleanup
    rm -rf "$temp_dir"

    echo -e "${GREEN}✓ Restore completed successfully!${NC}"
    echo -e "${YELLOW}Note: Some applications may need to be restarted${NC}"
}

# List backups
list_backups() {
    echo -e "${BLUE}Available Backups:${NC}"
    echo

    if [ ! -d "$BACKUP_DIR" ] || [ -z "$(ls -A $BACKUP_DIR)" ]; then
        echo -e "${YELLOW}No backups found${NC}"
        exit 0
    fi

    local backups=($(ls -t "$BACKUP_DIR"/backup_*.tar.gz 2>/dev/null))

    if [ ${#backups[@]} -eq 0 ]; then
        echo -e "${YELLOW}No backups found${NC}"
        exit 0
    fi

    for backup in "${backups[@]}"; do
        local basename=$(basename "$backup")
        local timestamp=$(echo "$basename" | sed 's/backup_//;s/.tar.gz//')
        local size=$(du -h "$backup" | cut -f1)
        local date=$(echo "$timestamp" | sed 's/_/ /;s/\([0-9]\{8\}\)/\1/;s/\([0-9]\{6\}\)/\1/')

        echo -e "${GREEN}$timestamp${NC} ($size)"
        echo -e "  Created: $date"
        echo
    done
}

# Clean old backups
clean_old_backups() {
    local backups=($(ls -t "$BACKUP_DIR"/backup_*.tar.gz 2>/dev/null))

    if [ ${#backups[@]} -gt $MAX_BACKUPS ]; then
        echo -e "${YELLOW}Cleaning old backups (keeping last $MAX_BACKUPS)...${NC}"

        # Remove old backups
        for ((i=$MAX_BACKUPS; i<${#backups[@]}; i++)); do
            rm -f "${backups[$i]}"
            echo -e "  Removed: $(basename ${backups[$i]})"
        done

        echo -e "${GREEN}✓ Cleanup completed${NC}"
    fi
}

# Sync to git
sync_to_git() {
    cd "$DOTFILES_DIR"

    echo -e "${BLUE}Syncing dotfiles to GitHub...${NC}"
    echo

    # Check if we're in a git repo
    if ! git rev-parse --git-dir > /dev/null 2>&1; then
        echo -e "${RED}Error: Not a git repository${NC}"
        exit 1
    fi

    # Show status
    echo -e "${YELLOW}Git Status:${NC}"
    git status --short
    echo

    # Ask for commit message
    read -p "Enter commit message (or leave empty for auto-generate): " commit_msg

    if [ -z "$commit_msg" ]; then
        commit_msg="Update dotfiles - $TIMESTAMP"
    fi

    # Add, commit, and push
    git add .
    git commit -m "$commit_msg"
    git push

    echo
    echo -e "${GREEN}✓ Sync completed successfully!${NC}"
}

# Show git status
show_status() {
    cd "$DOTFILES_DIR"

    echo -e "${BLUE}Dotfiles Git Status:${NC}"
    echo
    git status
}

# Show diff
show_diff() {
    cd "$DOTFILES_DIR"

    echo -e "${BLUE}Uncommitted Changes:${NC}"
    echo
    git diff
}

# Main script logic
case "$1" in
    backup)
        backup_dotfiles
        ;;
    restore)
        restore_dotfiles "$2"
        ;;
    list)
        list_backups
        ;;
    clean)
        clean_old_backups
        ;;
    sync)
        sync_to_git
        ;;
    status)
        show_status
        ;;
    diff)
        show_diff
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
