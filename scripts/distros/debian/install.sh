#!/bin/bash
# Debian/Ubuntu dependency installer

# Source libraries
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/distro.sh"
source "$SCRIPT_DIR/../../lib/packages.sh"

# Source package mappings
source "$SCRIPT_DIR/packages.conf"

# Install dependencies for Debian/Ubuntu
install_debian_deps() {
    print_section "Installing Debian/Ubuntu dependencies"

    # Update package databases
    log_info "Updating package databases..."
    sudo apt update || {
        log_error "Failed to update package databases"
        return 1
    }

    # Install essential build tools
    log_info "Installing essential build tools..."
    install_packages "${debian_extra_deps[@]}" || {
        log_error "Failed to install build tools"
        return 1
    }

    # Install available packages from repos
    log_info "Installing packages from official repos..."

    for pkg in "${debian_core_packages[@]}" "${debian_cli_tools[@]}" "${debian_fonts[@]}" "${debian_themes[@]}" "${debian_ui_utils[@]}"; do
        if ! is_package_installed "$pkg"; then
            log_info "Installing: $pkg"
            install_packages "$pkg" || log_warning "Failed to install $pkg"
        else
            log_info "Already installed: $pkg"
        fi
    done

    # Create fd symlink for Debian (package is fd-find)
    if ! command_exists fd && command_exists fdfind; then
        log_info "Creating fd symlink for fdfind..."
        sudo ln -sf /usr/bin/fdfind /usr/local/bin/fd || log_warning "Failed to create fd symlink"
    fi

    # Install packages from external sources
    install_hyprland_debian
    install_matugen_debian
    install_swww_debian

    # Install additional language-specific packages
    install_fonts
    install_python_packages

    log_success "Debian/Ubuntu dependencies installed"
}

# Install Hyprland on Debian/Ubuntu
install_hyprland_debian() {
    if is_package_installed "hyprland"; then
        log_info "Hyprland already installed"
        return 0
    fi

    log_info "Installing Hyprland..."

    # Install dependencies
    install_packages \
        libpango-1.0-0 \
        libcairo2 \
        libglib2.0-0 \
        libpango1.0-dev \
        libcairo2-dev \
        libglib2.0-dev || log_warning "Failed to install Hyprland build deps"

    # Clone and build Hyprland (or use distro package if available)
    local tmp_dir
    tmp_dir=$(mktemp -d)
    cd "$tmp_dir" || return 1

    if ! git clone https://github.com/hyprwm/Hyprland; then
        log_warning "Failed to clone Hyprland, skipping..."
        cd - || return 1
        rm -rf "$tmp_dir"
        return 1
    fi

    cd Hyprland || return 1

    # Build and install
    if make all && sudo make install; then
        log_success "Hyprland installed successfully"
    else
        log_warning "Failed to build Hyprland from source"
    fi

    cd - || return 1
    rm -rf "$tmp_dir"
}

# Install matugen on Debian/Ubuntu
install_matugen_debian() {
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

# Install swww on Debian/Ubuntu
install_swww_debian() {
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
