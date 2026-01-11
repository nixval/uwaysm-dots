#!/bin/bash
# Installation Step 2: Stow Dotfiles

# Source libraries
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
source "$SCRIPT_DIR/../lib/stow.sh"

# Stow dotfiles to appropriate locations
stow_dotfiles() {
    print_header "Step 2: Stowing Dotfiles"

    # Check if dotfiles directory exists
    local dots_dir

    if [ -n "$DOTFILES_DIR" ]; then
        dots_dir="$DOTFILES_DIR"
    elif [ -d "$SCRIPT_DIR/../../dotfiles" ]; then
        dots_dir="$SCRIPT_DIR/../../dotfiles"
    elif [ -d "$SCRIPT_DIR/../dots" ]; then
        dots_dir="$SCRIPT_DIR/../dots"
    elif [ -d "$HOME/dotfiles" ]; then
        dots_dir="$HOME/dotfiles"
    else
        log_error "Dotfiles directory not found"
        log_info "Searched in: ./dotfiles, ./dots, ~/dotfiles"
        log_info "You can set DOTFILES_DIR environment variable"
        return 1
    fi

    log_info "Using dotfiles directory: $dots_dir"

    # Ask user for stow method
    local use_symlink="true"

    if [ "$INTERACTIVE" = "1" ]; then
        echo ""
        echo "Choose stow method:"
        echo "  1) Symlink (recommended - changes in repo reflect immediately)"
        echo "  2) Copy (safer - changes don't affect repo)"
        echo ""

        read -rp "Enter choice [1-2] (default: 1): " choice
        choice=${choice:-1}

        case $choice in
            2) use_symlink="false" ;;
            *) use_symlink="true" ;;
        esac
    fi

    # Backup existing configs
    if [ "$BACKUP" != "0" ]; then
        log_info "Backing up existing configurations..."
        # Stow function will handle backup automatically
    fi

    # Perform stowing
    STOW_DIR="$dots_dir"

    if [ "$use_symlink" = "true" ]; then
        log_info "Stowing using symlinks..."
    else
        log_info "Stowing using copy..."
    fi

    stow_all "$use_symlink" || return 1

    # Fix permissions
    log_info "Fixing permissions..."

    # Make scripts executable
    find "$CONFIG_DIR/hypr/scripts" -type f -name "*.sh" -exec chmod +x {} \; 2>/dev/null || true

    # Make fish scripts executable
    find "$CONFIG_DIR/fish" -type f -name "*.fish" -exec chmod +x {} \; 2>/dev/null || true

    log_success "Dotfiles stowed successfully"
    log_info "Backups are saved in: $HOME/.config/uwaysm-dots/backup"

    return 0
}

# Run if executed directly
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    stow_dotfiles "$@"
fi
