#!/bin/bash
# NIX fallback installer (for unsupported distros)

# Source libraries
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../../lib/common.sh"
source "$SCRIPT_DIR/../../lib/distro.sh"
source "$SCRIPT_DIR/../../lib/packages.sh"

# Install dependencies using NIX (fallback)
install_nix_deps() {
    print_section "Installing dependencies using NIX"

    # Check if NIX is installed
    if ! command_exists nix; then
        log_warning "NIX is not installed"
        log_warning "NIX is required for your distribution ($DISTRO_NAME)"

        if ! confirm "Do you want to install NIX?" "y"; then
            log_error "Cannot continue without NIX"
            return 1
        fi

        install_nix || {
            log_error "Failed to install NIX"
            return 1
        }
    fi

    # Source NIX environment
    # shellcheck disable=SC1090
    if [ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]; then
        . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
    fi

    log_info "Installing packages via nix-shell..."

    # Create a temporary nix-shell environment
    local packages=(
        "hyprland"
        "waybar"
        "rofi"
        "swaync"
        "kitty"
        "fish"
        "starship"
        "swww"
        "grim"
        "slurp"
        "wl-clipboard"
        "brightnessctl"
        "playerctl"
    )

    # Create a nix configuration for these packages
    local nix_config="$HOME/.config/nixpkgs/config.nix"
    ensure_dir "$(dirname "$nix_config")"

    cat > "$nix_config" <<EOF
{
  packageOverrides = pkgs: with pkgs; {
    myPackages = with pkgs; [
      hyprland
      waybar
      rofi
      swaynotificationcenter
      kitty
      fish
      starship
      swww
      grim
      slurp
      wl-clipboard
      brightnessctl
      playerctl
    ];
  };
}
EOF

    # Install packages
    nix-env -iA nixpkgs.myPackages || {
        log_warning "Some packages failed to install via NIX"
    }

    # Install additional packages
    install_fonts
    install_python_packages

    log_success "NIX dependencies installed"
    log_info "Note: Some packages may require manual installation"
    log_info "Check https://search.nixos.org for available packages"
}
