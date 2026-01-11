#!/bin/bash
# Distribution detection for uwaysm-dots installer

# Source common functions
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib/common.sh
# shellcheck disable=SC1091
source "$SCRIPT_DIR/common.sh"

# Detected variables (will be set after detect_distro)
DISTRO_ID=""
DISTRO_NAME=""
DISTRO_FAMILY=""
PACKAGE_MANAGER=""
INSTALL_CMD=""

# Supported distribution families
declare -A DISTRO_FAMILIES=(
    ["arch"]="arch"
    ["archarm"]="arch"
    ["endeavouros"]="arch"
    ["cachyos"]="arch"
    ["garuda"]="arch"
    ["manjaro"]="arch"

    ["debian"]="debian"
    ["ubuntu"]="debian"
    ["linuxmint"]="debian"
    ["pop"]="debian"
    ["zorin"]="debian"
    ["elementary"]="debian"

    ["fedora"]="fedora"
    ["nobara"]="fedora"
    ["rhel"]="fedora"
    ["centos"]="fedora"

    ["opensuse"]="opensuse"
    ["opensuse-tumbleweed"]="opensuse"
    ["opensuse-leap"]="opensuse"

    ["gentoo"]="gentoo"
    ["funtoo"]="gentoo"
)

# Detect distribution from /etc/os-release
detect_distro() {
    if [ -f /etc/os-release ]; then
        # shellcheck source=/dev/null
        . /etc/os-release

        DISTRO_ID="$ID"
        DISTRO_NAME="$PRETTY_NAME"

        # Check ID_LIKE for parent distro
        if [ -n "$ID_LIKE" ]; then
            for parent in $ID_LIKE; do
                if [ -n "${DISTRO_FAMILIES[$parent]}" ]; then
                    DISTRO_FAMILY="${DISTRO_FAMILIES[$parent]}"
                    break
                fi
            done
        fi

        # If not found in ID_LIKE, check direct ID
        if [ -z "$DISTRO_FAMILY" ]; then
            DISTRO_FAMILY="${DISTRO_FAMILIES[$ID]:-unknown}"
        fi
    else
        # Fallback for older systems
        if [ -f /etc/arch-release ]; then
            DISTRO_ID="arch"
            DISTRO_FAMILY="arch"
            DISTRO_NAME="Arch Linux"
        elif [ -f /etc/debian_version ]; then
            DISTRO_ID="debian"
            DISTRO_FAMILY="debian"
            DISTRO_NAME="Debian GNU/Linux"
        elif [ -f /etc/fedora-release ]; then
            DISTRO_ID="fedora"
            DISTRO_FAMILY="fedora"
            DISTRO_NAME="Fedora"
        elif [ -f /etc/gentoo-release ]; then
            DISTRO_ID="gentoo"
            DISTRO_FAMILY="gentoo"
            DISTRO_NAME="Gentoo Linux"
        else
            DISTRO_ID="unknown"
            DISTRO_FAMILY="unknown"
            DISTRO_NAME="Unknown Linux Distribution"
        fi
    fi

    # Detect package manager
    detect_package_manager

    log_info "Detected distribution: $DISTRO_NAME"
    log_info "Distribution family: $DISTRO_FAMILY"
    log_info "Package manager: $PACKAGE_MANAGER"
}

# Detect package manager based on distro
detect_package_manager() {
    case "$DISTRO_FAMILY" in
        arch)
            # Prefer yay if available, fallback to pacman
            if command_exists yay; then
                PACKAGE_MANAGER="yay"
                INSTALL_CMD="yay -S --needed --noconfirm"
            else
                PACKAGE_MANAGER="pacman"
                INSTALL_CMD="sudo pacman -S --needed --noconfirm"
            fi
            ;;
        debian)
            PACKAGE_MANAGER="apt"
            INSTALL_CMD="sudo apt install -y"
            ;;
        fedora)
            PACKAGE_MANAGER="dnf"
            INSTALL_CMD="sudo dnf install -y"
            ;;
        opensuse)
            PACKAGE_MANAGER="zypper"
            INSTALL_CMD="sudo zypper install -y"
            ;;
        gentoo)
            PACKAGE_MANAGER="emerge"
            INSTALL_CMD="sudo emerge --ask n -y"
            ;;
        *)
            # Fallback: detect what's available
            if command_exists pacman; then
                PACKAGE_MANAGER="pacman"
                INSTALL_CMD="sudo pacman -S --needed --noconfirm"
            elif command_exists apt; then
                PACKAGE_MANAGER="apt"
                INSTALL_CMD="sudo apt install -y"
            elif command_exists dnf; then
                PACKAGE_MANAGER="dnf"
                INSTALL_CMD="sudo dnf install -y"
            elif command_exists zypper; then
                PACKAGE_MANAGER="zypper"
                INSTALL_CMD="sudo zypper install -y"
            elif command_exists emerge; then
                PACKAGE_MANAGER="emerge"
                INSTALL_CMD="sudo emerge --ask n -y"
            else
                PACKAGE_MANAGER="unknown"
                INSTALL_CMD=""
            fi
            ;;
    esac
}

# Check if distribution is supported
is_supported_distro() {
    case "$DISTRO_FAMILY" in
        arch|debian|fedora|opensuse|gentoo)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

# Get distro-specific package name
# Usage: get_package_name <generic_name>
get_package_name() {
    local generic_name="$1"
    local pkg_file

    pkg_file="$SCRIPT_DIR/../distros/$DISTRO_FAMILY/packages.conf"

    if [ -f "$pkg_file" ]; then
        # shellcheck source=/dev/null
        source "$pkg_file"
        # Get package name from associative array
        local var_name="${DISTRO_FAMILY}_packages[$generic_name]"
        echo "${!var_name}"
    else
        # Return generic name if no mapping found
        echo "$generic_name"
    fi
}

# Install packages using detected package manager
# Usage: install_packages <package1> <package2> ...
install_packages() {
    if [ -z "$INSTALL_CMD" ]; then
        log_error "No package manager detected"
        return 1
    fi

    if [ $# -eq 0 ]; then
        log_warning "No packages specified"
        return 0
    fi

    log_info "Installing packages: $*"

    if eval "$INSTALL_CMD $*"; then
        log_success "Packages installed successfully"
        return 0
    else
        log_error "Failed to install packages"
        return 1
    fi
}

# Check if package is installed
is_package_installed() {
    local package="$1"

    case "$PACKAGE_MANAGER" in
        pacman|yay)
            pacman -Qi "$package" &> /dev/null
            ;;
        apt)
            dpkg -s "$package" &> /dev/null
            ;;
        dnf)
            dnf list installed "$package" &> /dev/null
            ;;
        zypper)
            zypper search --installed-only --match-exact "$package" &> /dev/null
            ;;
        emerge)
            eix_installed "$package" &> /dev/null || emerge --quiet $package &> /dev/null
            ;;
        *)
            return 1
            ;;
    esac
}

# Export variables
export DISTRO_ID DISTRO_NAME DISTRO_FAMILY PACKAGE_MANAGER INSTALL_CMD
