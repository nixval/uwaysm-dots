#!/bin/bash
# Installation Step 3: Post-Install Setup

# Source libraries
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
source "$SCRIPT_DIR/../lib/distro.sh"

# Setup user services and configurations
setup_system() {
    print_header "Step 3: Post-Install Setup"

    # 1. Setup user directories
    log_info "Setting up user directories..."
    xdg-user-dirs-update || {
        log_warning "Failed to update XDG user directories"
    }

    # 2. Setup fish shell
    setup_fish

    # 3. Setup Hyprland with UWSM
    setup_hyprland

    # 4. Generate initial theme
    setup_theme

    # 5. Setup startup applications
    setup_startup

    log_success "Post-install setup completed"

    # Print next steps
    print_next_steps
}

# Setup fish shell
setup_fish() {
    print_section "Setting up Fish shell"

    if ! command_exists fish; then
        log_warning "Fish not installed, skipping"
        return 0
    fi

    # Add fish to /etc/shells if not already
    if ! grep -q "$(which fish)" /etc/shells 2>/dev/null; then
        log_info "Adding fish to /etc/shells..."
        echo "$(which fish)" | sudo tee -a /etc/shells >/dev/null || \
            log_warning "Failed to add fish to /etc/shells (may need sudo)"
    fi

    # Set fish as default shell (ask user)
    if [ "$INTERACTIVE" = "1" ]; then
        local current_shell
        current_shell=$(basename "$SHELL")

        if [ "$current_shell" != "fish" ]; then
            if confirm "Set fish as your default shell?" "n"; then
                chsh -s "$(which fish)" || log_warning "Failed to change shell"
            fi
        fi
    fi

    log_success "Fish shell configured"
}

# Setup Hyprland with UWSM
setup_hyprland() {
    print_section "Setting up Hyprland"

    if ! command_exists hyprland; then
        log_warning "Hyprland not installed, skipping"
        return 0
    fi

    if ! command_exists uwsm; then
        log_warning "UWSM not installed, skipping"
        return 0
    fi

    # Initialize UWSM
    log_info "Initializing UWSM..."
    uwsm check || {
        log_warning "UWSM check failed"
    }

    # Create Hyprland session
    log_info "Creating Hyprland session..."

    # Try to register the Hyprland session with UWSM
    if uwsm register hyprland &>/dev/null; then
        log_success "Hyprland session registered with UWSM"
    else
        log_warning "Failed to register Hyprland session (may already exist)"
    fi

    log_info "You can start Hyprland with: uwsm start hyprland"
}

# Generate initial theme
setup_theme() {
    print_section "Setting up theme system"

    if ! command_exists matugen; then
        log_warning "matugen not installed, skipping theme generation"
        return 0
    fi

    if ! command_exists swww; then
        log_warning "swww not installed, skipping theme generation"
        return 0
    fi

    # Check if there's a default wallpaper
    local wallpaper_dir="$HOME/.config/hypr/wallpapers"
    local default_wallpaper="$wallpaper_dir/default.jpg"

    if [ -f "$default_wallpaper" ]; then
        log_info "Generating initial theme from default wallpaper..."

        # Generate theme
        matugen image "$default_wallpaper" || \
            log_warning "Failed to generate theme"

        # Set wallpaper with swww
        swww init || log_warning "Failed to initialize swww"
        swww img "$default_wallpaper" || log_warning "Failed to set wallpaper"

        log_success "Theme initialized"
    else
        log_warning "No default wallpaper found at $default_wallpaper"
        log_info "You can generate a theme later using: matugen image /path/to/wallpaper"
    fi
}

# Setup startup applications
setup_startup() {
    print_section "Setting up startup applications"

    local autostart_dir="$HOME/.config/hypr/autostart"
    ensure_dir "$autostart_dir"

    # Create startup script if it doesn't exist
    local startup_script="$autostart_dir/startup.sh"

    if [ ! -f "$startup_script" ]; then
        log_info "Creating startup script..."

        cat > "$startup_script" <<'EOF'
#!/bin/bash
# Startup applications for Hyprland

# Initialize swww
swww init &

# Start waybar
waybar &

# Start swaync
swaync &

# Other startup apps can be added here
EOF

        chmod +x "$startup_script"
        log_success "Startup script created"
    else
        log_info "Startup script already exists"
    fi
}

# Print next steps
print_next_steps() {
    print_section "Installation Complete!"

    echo -e "${GREEN}Your uwaysm-dots installation is complete!${NC}\n"

    echo "Next steps:"
    echo "  1. ${BOLD}Log out and log back in${NC} (or reboot)"
    echo "  2. ${BOLD}Start Hyprland${NC} with: uwsm start hyprland"
    echo "     (or select Hyprland from your login manager)"
    echo "  3. ${BOLD}Set your wallpaper${NC}:"
    echo "     - Use the wallpaper script in ~/.config/hypr/scripts/wallpaper/"
    echo "     - Or run: matugen image /path/to/your/wallpaper"
    echo ""
    echo "Useful commands:"
    echo "  - Update dots: ./setup update"
    echo "  - Uninstall:   ./setup uninstall"
    echo "  - List stowed: ./setup list"
    echo ""
    echo "For more information, visit the repository wiki or README"
}

# Run if executed directly
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    setup_system "$@"
fi
