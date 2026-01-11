#!/bin/bash
# Stow management for uwaysm-dots installer

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
# shellcheck disable=SC1091
source "$SCRIPT_DIR/common.sh"

# Directory variables
CONFIG_DIR="${CONFIG_DIR:-$HOME/.config}"

# Try to find dotfiles directory in multiple locations
if [ -z "$DOTFILES_DIR" ]; then
    # Check in order: ./dotfiles, ./dots, ~/dotfiles
    if [ -d "$SCRIPT_DIR/../../dotfiles" ]; then
        DOTFILES_DIR="$SCRIPT_DIR/../../dotfiles"
    elif [ -d "$SCRIPT_DIR/../dots" ]; then
        DOTFILES_DIR="$SCRIPT_DIR/../dots"
    elif [ -d "$HOME/dotfiles" ]; then
        DOTFILES_DIR="$HOME/dotfiles"
    else
        DOTFILES_DIR="$SCRIPT_DIR/../../dotfiles"
    fi
fi

STOW_DIR="${STOW_DIR:-$DOTFILES_DIR}"

# Stow a directory
# Usage: stow_dir <source_dir> <target_dir> [use_symlink]
stow_dir() {
    local source_dir="$1"
    local target_dir="$2"
    local use_symlink="${3:-true}"

    if [ ! -d "$source_dir" ]; then
        log_error "Source directory not found: $source_dir"
        return 1
    fi

    # Create target directory if it doesn't exist
    ensure_dir "$target_dir"

    # Iterate through files in source directory
    for item in "$source_dir"/*; do
        local item_name
        item_name=$(basename "$item")

        local target_path="$target_dir/$item_name"

        # Handle existing files
        if [ -e "$target_path" ] || [ -L "$target_path" ]; then
            # Check if it's already a symlink to our source
            if [ -L "$target_path" ]; then
                local link_target
                link_target=$(readlink "$target_path")
                if [ "$link_target" = "$item" ]; then
                    log_info "Already linked: $item_name"
                    continue
                fi
            fi

            # Backup existing file
            backup_file "$target_path"
            rm -rf "$target_path"
        fi

        # Create symlink or copy
        if [ "$use_symlink" = "true" ]; then
            ln -s "$item" "$target_path"
            log_success "Linked: $item_name -> $target_path"
        else
            cp -r "$item" "$target_path"
            log_success "Copied: $item_name -> $target_path"
        fi
    done
}

# Unstow a directory
# Usage: unstow_dir <source_dir> <target_dir>
unstow_dir() {
    local source_dir="$1"
    local target_dir="$2"

    if [ ! -d "$source_dir" ]; then
        log_error "Source directory not found: $source_dir"
        return 1
    fi

    # Iterate through files in source directory
    for item in "$source_dir"/*; do
        local item_name
        item_name=$(basename "$item")

        local target_path="$target_dir/$item_name"

        # Only remove if it's a symlink to our source
        if [ -L "$target_path" ]; then
            local link_target
            link_target=$(readlink "$target_path")
            if [ "$link_target" = "$item" ]; then
                rm "$target_path"
                log_success "Removed link: $target_path"
            fi
        fi
    done
}

# Stow all dotfiles
# Usage: stow_all [use_symlink]
stow_all() {
    local use_symlink="${1:-true}"

    print_section "Stowing dotfiles"

    local stow_source="${STOW_DIR:-$DOTFILES_DIR}"

    if [ ! -d "$stow_source" ]; then
        log_error "Dotfiles directory not found: $stow_source"
        return 1
    fi

    log_info "Stowing from: $stow_source"
    log_info "Stowing to: $CONFIG_DIR"

    # Stow .config directory
    if [ -d "$stow_source/.config" ]; then
        stow_dir "$stow_source/.config" "$CONFIG_DIR" "$use_symlink"
    fi

    # Stow home directory files (if any)
    if [ -d "$stow_source/home" ]; then
        stow_dir "$stow_source/home" "$HOME" "$use_symlink"
    fi

    log_success "Dotfiles stowed successfully"
}

# Unstow all dotfiles
# Usage: unstow_all
unstow_all() {
    print_section "Unstowing dotfiles"

    local stow_source="${STOW_DIR:-$DOTFILES_DIR}"

    if [ ! -d "$stow_source" ]; then
        log_error "Dotfiles directory not found: $stow_source"
        return 1
    fi

    # Unstow .config directory
    if [ -d "$stow_source/.config" ]; then
        unstow_dir "$stow_source/.config" "$CONFIG_DIR"
    fi

    # Unstow home directory files (if any)
    if [ -d "$stow_source/home" ]; then
        unstow_dir "$stow_source/home" "$HOME"
    fi

    log_success "Dotfiles unstowed successfully"
}

# List stowed files
# Usage: list_stowed
list_stowed() {
    local stow_source="${STOW_DIR:-$DOTFILES_DIR}"

    if [ ! -d "$stow_source" ]; then
        log_error "Dotfiles directory not found: $stow_source"
        return 1
    fi

    print_section "Stowed files"

    if [ -d "$stow_source/.config" ]; then
        echo "Config files:"
        for item in "$stow_source/.config"/*; do
            local item_name
            item_name=$(basename "$item")

            local target_path="$CONFIG_DIR/$item_name"

            if [ -L "$target_path" ]; then
                local link_target
                link_target=$(readlink "$target_path")
                if [ "$link_target" = "$item" ]; then
                    echo "  [LINKED] $item_name"
                else
                    echo "  [MISMATCH] $item_name -> $link_target"
                fi
            elif [ -e "$target_path" ]; then
                echo "  [NOT LINKED] $item_name"
            else
                echo "  [NOT FOUND] $item_name"
            fi
        done
    fi

    if [ -d "$stow_source/home" ]; then
        echo "Home files:"
        for item in "$stow_source/home"/*; do
            local item_name
            item_name=$(basename "$item")

            local target_path="$HOME/$item_name"

            if [ -L "$target_path" ]; then
                local link_target
                link_target=$(readlink "$target_path")
                if [ "$link_target" = "$item" ]; then
                    echo "  [LINKED] $item_name"
                else
                    echo "  [MISMATCH] $item_name -> $link_target"
                fi
            elif [ -e "$target_path" ]; then
                echo "  [NOT LINKED] $item_name"
            else
                echo "  [NOT FOUND] $item_name"
            fi
        done
    fi
}

# Export functions
export -f stow_dir unstow_dir stow_all unstow_all list_stowed
