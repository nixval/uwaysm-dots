#!/bin/bash
# Installation Step 1: Install Dependencies

# Source libraries
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/common.sh"
source "$SCRIPT_DIR/../lib/distro.sh"
source "$SCRIPT_DIR/../lib/packages.sh"

# Install dependencies based on detected distribution
install_dependencies() {
    print_header "Step 1: Installing Dependencies"

    # Detect distribution
    detect_distro

    # Check if distro is supported
    if ! is_supported_distro; then
        log_warning "Your distribution ($DISTRO_NAME) is not officially supported"
        log_info "Falling back to NIX package manager..."

        if [ -f "$SCRIPT_DIR/../distros/nix/install.sh" ]; then
            source "$SCRIPT_DIR/../distros/nix/install.sh"
            install_nix_deps || return 1
        else
            log_error "NIX installer not found"
            return 1
        fi
    else
        # Use distro-specific installer
        local distro_script="$SCRIPT_DIR/../distros/$DISTRO_FAMILY/install.sh"

        if [ ! -f "$distro_script" ]; then
            log_error "No installer found for $DISTRO_FAMILY"
            return 1
        fi

        # Source and run distro-specific installer
        source "$distro_script"

        case "$DISTRO_FAMILY" in
            arch)
                install_arch_deps || return 1
                ;;
            debian)
                install_debian_deps || return 1
                ;;
            fedora)
                install_fedora_deps || return 1
                ;;
            nix)
                install_nix_deps || return 1
                ;;
            *)
                log_error "Unknown distribution family: $DISTRO_FAMILY"
                return 1
                ;;
        esac
    fi

    # Verify critical packages
    log_info "Verifying installation..."

    local critical_packages=(
        "hyprland"
        "waybar"
        "kitty"
        "fish"
        "swww"
    )

    local missing_critical=()
    for pkg in "${critical_packages[@]}"; do
        if ! command_exists "$pkg"; then
            missing_critical+=("$pkg")
        fi
    done

    if [ ${#missing_critical[@]} -gt 0 ]; then
        log_warning "Some critical packages are missing: ${missing_critical[*]}"
        log_warning "You may need to install them manually"
    else
        log_success "All critical packages verified"
    fi

    log_success "Dependencies installed successfully"
    return 0
}

# Run if executed directly
if [ "${BASH_SOURCE[0]}" = "${0}" ]; then
    install_dependencies "$@"
fi
