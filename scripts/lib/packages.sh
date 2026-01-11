#!/bin/bash
# Package installation helpers for uwaysm-dots installer

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
# shellcheck disable=SC1091
source "$SCRIPT_DIR/common.sh"

# Source distro info
# shellcheck source=lib/distro.sh
# shellcheck disable=SC1091
source "$SCRIPT_DIR/distro.sh"

# Install AUR helper (yay/paru) for Arch
install_aur_helper() {
    if [ "$DISTRO_FAMILY" != "arch" ]; then
        return 0
    fi

    if command_exists yay; then
        log_info "yay already installed"
        PACKAGE_MANAGER="yay"
        INSTALL_CMD="yay -S --needed --noconfirm"
        return 0
    fi

    if command_exists paru; then
        log_info "paru already installed"
        PACKAGE_MANAGER="paru"
        INSTALL_CMD="paru -S --needed --noconfirm"
        return 0
    fi

    log_info "Installing AUR helper..."

    # Install base dependencies
    sudo pacman -S --needed --noconfirm base-devel git || {
        log_error "Failed to install base-devel"
        return 1
    }

    # Build and install yay
    local tmp_dir
    tmp_dir=$(mktemp -d)
    cd "$tmp_dir" || return 1

    git clone https://aur.archlinux.org/yay.git || {
        log_error "Failed to clone yay"
        return 1
    }

    cd yay || return 1
    makepkg -si --noconfirm || {
        log_error "Failed to build yay"
        return 1
    }

    cd - || return 1
    rm -rf "$tmp_dir"

    log_success "yay installed successfully"
    PACKAGE_MANAGER="yay"
    INSTALL_CMD="yay -S --needed --noconfirm"
}

# Install NIX package manager (fallback)
install_nix() {
    if command_exists nix; then
        log_info "NIX already installed"
        return 0
    fi

    log_warning "Installing NIX package manager..."
    log_warning "This will install NIX in multi-user mode"

    if ! confirm "Do you want to continue?" "n"; then
        return 1
    fi

    # Download and run NIX installer
    if curl -L https://nixos.org/nix/install | sh -s -- --daemon; then
        log_success "NIX installed successfully"
        # Source NIX
        # shellcheck disable=SC1090
        . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
        return 0
    else
        log_error "Failed to install NIX"
        return 1
    fi
}

# Install fonts
install_fonts() {
    print_section "Installing fonts"

    local font_dir="$HOME/.local/share/fonts"
    ensure_dir "$font_dir"

    case "$DISTRO_FAMILY" in
        arch)
            # Install font packages
            local fonts=(
                "ttf-firacode-nerd"
                "ttf-jetbrains-mono-nerd"
                "noto-fonts"
                "noto-fonts-cjk"
                "noto-fonts-emoji"
            )

            for font in "${fonts[@]}"; do
                if ! is_package_installed "$font"; then
                    log_info "Installing font: $font"
                    install_packages "$font" || log_warning "Failed to install $font"
                fi
            done
            ;;

        debian)
            local fonts=(
                "fonts-firacode"
                "fonts-noto"
                "fonts-noto-cjk"
                "fonts-noto-color-emoji"
            )

            for font in "${fonts[@]}"; do
                if ! is_package_installed "$font"; then
                    log_info "Installing font: $font"
                    install_packages "$font" || log_warning "Failed to install $font"
                fi
            done
            ;;

        fedora)
            local fonts=(
                "fira-code-fonts"
                "jetbrains-mono-fonts"
                "google-noto-sans-cjk-fonts"
                "google-noto-color-emoji-fonts"
            )

            for font in "${fonts[@]}"; do
                if ! is_package_installed "$font"; then
                    log_info "Installing font: $font"
                    install_packages "$font" || log_warning "Failed to install $font"
                fi
            done
            ;;
    esac

    # Update font cache
    if command_exists fc-cache; then
        fc-cache -fv || log_warning "Failed to update font cache"
    fi

    log_success "Fonts installed"
}

# Install Python packages
install_python_packages() {
    print_section "Installing Python packages"

    if ! command_exists pip; then
        log_warning "pip not found, skipping Python packages"
        return 0
    fi

    local packages=(
        "materialyoucolor"
        "pywalfox"
    )

    for pkg in "${packages[@]}"; do
        log_info "Installing Python package: $pkg"
        pip install --user "$pkg" || log_warning "Failed to install $pkg"
    done

    log_success "Python packages installed"
}

# Install Rust/cargo packages
install_cargo_packages() {
    print_section "Installing Rust/cargo packages"

    if ! command_exists cargo; then
        log_warning "cargo not found, skipping cargo packages"
        return 0
    fi

    local packages=()

    for pkg in "${packages[@]}"; do
        log_info "Installing cargo package: $pkg"
        cargo install "$pkg" || log_warning "Failed to install $pkg"
    done

    log_success "Cargo packages installed"
}

# Install npm packages
install_npm_packages() {
    print_section "Installing npm packages"

    if ! command_exists npm; then
        log_warning "npm not found, skipping npm packages"
        return 0
    fi

    local packages=()

    for pkg in "${packages[@]}"; do
        log_info "Installing npm package: $pkg"
        npm install -g "$pkg" || log_warning "Failed to install $pkg"
    done

    log_success "npm packages installed"
}

# Check package dependencies
check_dependencies() {
    print_section "Checking dependencies"

    local missing=()

    for pkg in "${REQUIRED_PACKAGES[@]}"; do
        if ! is_package_installed "$pkg"; then
            missing+=("$pkg")
        fi
    done

    if [ ${#missing[@]} -eq 0 ]; then
        log_success "All required packages are installed"
        return 0
    else
        log_warning "Missing packages: ${missing[*]}"
        return 1
    fi
}

# Export functions
export -f install_aur_helper install_nix install_fonts install_python_packages install_cargo_packages install_npm_packages check_dependencies
