#!/bin/bash
# Arch Linux dependency installer

# Source libraries
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/distro.sh"
source "$SCRIPT_DIR/../../lib/packages.sh"

# Source package mappings
source "$SCRIPT_DIR/packages.conf"

# Install dependencies for Arch Linux
install_arch_deps() {
    print_section "Installing Arch Linux dependencies"

    # Update package databases
    log_info "Updating package databases..."
    sudo pacman -Sy || {
        log_error "Failed to update package databases"
        return 1
    }

    # Install AUR helper if needed
    install_aur_helper || {
        log_error "Failed to install AUR helper"
        return 1
    }

    # Install core packages from repos
    log_info "Installing core packages from official repos..."

    for pkg in "${arch_core_packages[@]}" "${arch_cli_tools[@]}" "${arch_fonts[@]}" "${arch_themes[@]}" "${arch_ui_utils[@]}" "${arch_extra_deps[@]}"; do
        if ! is_package_installed "$pkg"; then
            log_info "Installing: $pkg"
            install_packages "$pkg" || log_warning "Failed to install $pkg"
        else
            log_info "Already installed: $pkg"
        fi
    done

    # Install AUR packages
    if [ "$PACKAGE_MANAGER" = "yay" ] || [ "$PACKAGE_MANAGER" = "paru" ]; then
        log_info "Installing AUR packages..."

        for pkg in "${arch_aur_packages[@]}"; do
            if ! is_package_installed "$pkg"; then
                log_info "Installing AUR package: $pkg"
                install_packages "$pkg" || log_warning "Failed to install $pkg"
            else
                log_info "Already installed: $pkg"
            fi
        done

        # Optional AUR packages
        log_info "Installing optional AUR packages..."
        for pkg in "${arch_aur_optional[@]}"; do
            if ! is_package_installed "$pkg"; then
                log_info "Installing optional AUR package: $pkg (may fail if not available)"
                install_packages "$pkg" 2>/dev/null || log_warning "Failed to install $pkg (optional)"
            else
                log_info "Already installed: $pkg"
            fi
        done
    else
        log_warning "No AUR helper found, skipping AUR packages"
        log_warning "Please install yay or paru and run: ${arch_aur_packages[*]}"
    fi

    # Install additional language-specific packages
    install_python_packages

    log_success "Arch Linux dependencies installed"
}
