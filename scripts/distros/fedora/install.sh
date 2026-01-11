#!/bin/bash
# Fedora dependency installer

# Source libraries
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/distro.sh"
source "$SCRIPT_DIR/../../lib/packages.sh"

# Source package mappings
source "$SCRIPT_DIR/packages.conf"

# Install dependencies for Fedora
install_fedora_deps() {
    print_section "Installing Fedora dependencies"

    # Update package databases
    log_info "Updating package databases..."
    sudo dnf makecache || {
        log_error "Failed to update package databases"
        return 1
    }

    # Install essential build tools
    log_info "Installing essential build tools..."
    install_packages "${fedora_extra_deps[@]}" || {
        log_error "Failed to install build tools"
        return 1
    }

    # Enable COPR repos if needed
    log_info "Enabling COPR repos..."

    # Hyprland COPR (if available)
    if sudo dnf copr list | grep -q "hyprland"; then
        log_info "Hyprland COPR already enabled"
    else
        sudo dnf copr enable atim/hyprland -y 2>/dev/null || \
            log_warning "Failed to enable Hyprland COPR (may not exist yet)"
    fi

    # Install available packages from repos
    log_info "Installing packages from official repos..."

    for pkg in "${fedora_core_packages[@]}" "${fedora_cli_tools[@]}" "${fedora_fonts[@]}" "${fedora_themes[@]}" "${fedora_ui_utils[@]}"; do
        if ! is_package_installed "$pkg"; then
            log_info "Installing: $pkg"
            install_packages "$pkg" || log_warning "Failed to install $pkg"
        else
            log_info "Already installed: $pkg"
        fi
    done

    # Create fd symlink for Fedora (package is fd-find)
    if ! command_exists fd && command_exists fdfind; then
        log_info "Creating fd symlink for fdfind..."
        sudo ln -sf /usr/bin/fdfind /usr/local/bin/fd || log_warning "Failed to create fd symlink"
    fi

    # Install packages from external sources
    install_matugen_fedora
    install_swww_fedora

    # Install additional language-specific packages
    install_fonts
    install_python_packages

    log_success "Fedora dependencies installed"
}

# Install matugen on Fedora
install_matugen_fedora() {
    if command_exists matugen; then
        log_info "matugen already installed"
        return 0
    fi

    log_info "Installing matugen..."

    # Install via cargo
    if command_exists cargo; then
        cargo install matugen || log_warning "Failed to install matugen via cargo"
    else
        # Try to download pre-built binary
        local tmp_dir
        tmp_dir=$(mktemp -d)
        cd "$tmp_dir" || return 1

        if curl -L "https://github.com/InioX/matugen/releases/latest/download/matugen-x86_64-unknown-linux-gnu" -o matugen; then
            chmod +x matugen
            sudo mv matugen /usr/local/bin/
            log_success "matugen installed successfully"
        else
            log_warning "Failed to download matugen"
        fi

        cd - || return 1
        rm -rf "$tmp_dir"
    fi
}

# Install swww on Fedora
install_swww_fedora() {
    if command_exists swww; then
        log_info "swww already installed"
        return 0
    fi

    log_info "Installing swww..."

    # Install via cargo
    if command_exists cargo; then
        cargo install swww || log_warning "Failed to install swww via cargo"
    else
        # Try to download pre-built binary
        local tmp_dir
        tmp_dir=$(mktemp -d)
        cd "$tmp_dir" || return 1

        if curl -L "https://github.com/LGFae/swww/releases/latest/download/swww-static" -o swww; then
            chmod +x swww
            sudo mv swww /usr/local/bin/
            log_success "swww installed successfully"
        else
            log_warning "Failed to download swww"
        fi

        cd - || return 1
        rm -rf "$tmp_dir"
    fi
}
