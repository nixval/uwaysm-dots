#!/bin/bash
# Common utility functions for uwaysm-dots installer

# Colors for output
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly BOLD='\033[1m'
readonly NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Print header
print_header() {
    local text="$1"
    echo -e "${BOLD}${BLUE}"
    echo "================================"
    echo "  $text"
    echo "================================"
    echo -e "${NC}"
}

# Print section
print_section() {
    local text="$1"
    echo -e "\n${BOLD}>>> $text${NC}\n"
}

# Error handler with option to continue or exit
# Usage: x command "error message"
x() {
    local output
    local ret=0

    output=$("$@" 2>&1) || ret=$?
    if [ $ret -ne 0 ]; then
        log_error "$1 failed with exit code $ret"
        echo "$output"
        return $ret
    fi
    return 0
}

# Verbose mode - run command and show output
v() {
    log_info "Running: $*"
    if ! "$@"; then
        log_error "Command failed: $*"
        return 1
    fi
}

# Check if command exists
command_exists() {
    command -v "$1" &> /dev/null
}

# Confirm with user
confirm() {
    local prompt="$1"
    local default="${2:-n}"

    if [ "$INTERACTIVE" != "1" ]; then
        return 0
    fi

    local yn
    if [ "$default" = "y" ]; then
        prompt="$prompt [Y/n]"
    else
        prompt="$prompt [y/N]"
    fi

    while true; do
        read -rp "$prompt " yn
        yn=${yn:-$default}
        case $yn in
            [Yy]*) return 0 ;;
            [Nn]*) return 1 ;;
            *) echo "Please answer yes or no." ;;
        esac
    done
}

# Backup file
backup_file() {
    local file="$1"
    local backup_dir="${BACKUP_DIR:-$HOME/.config/uwaysm-dots/backup}"

    if [ -e "$file" ]; then
        mkdir -p "$backup_dir"
        local backup_path="$backup_dir/$(basename "$file").backup.$(date +%Y%m%d_%H%M%S)"
        cp -r "$file" "$backup_path"
        log_info "Backed up $file to $backup_path"
    fi
}

# Create directory if not exists
ensure_dir() {
    local dir="$1"
    if [ ! -d "$dir" ]; then
        mkdir -p "$dir"
        log_info "Created directory: $dir"
    fi
}

# Detect if running in Wayland
is_wayland() {
    [ -n "$WAYLAND_DISPLAY" ] || [ "$XDG_SESSION_TYPE" = "wayland" ]
}

# Detect if running in X11
is_x11() {
    [ -n "$DISPLAY" ] && [ "$XDG_SESSION_TYPE" != "wayland" ]
}

# Get script directory
get_script_dir() {
    local source="${BASH_SOURCE[0]}"
    while [ -h "$source" ]; do
        local dir="$(cd -P "$(dirname "$source")" && pwd)"
        source="$(readlink "$source")"
        [[ $source != /* ]] && source="$dir/$source"
    done
    cd -P "$(dirname "$source")" && pwd
}

# Keep sudo alive
keep_sudo_alive() {
    if ! sudo -n true 2>/dev/null; then
        log_warning "Requesting sudo access..."
        sudo -v || return 1
    fi

    # Keep sudo alive in background
    while true; do
        sudo -n true
        sleep 60
        kill -0 "$$" || return
    done 2>/dev/null &
}

# Stop sudo keepalive
stop_sudo_alive() {
    pkill -f "sudo -n true"
}

# Check if running as root
is_root() {
    [ "$EUID" -eq 0 ]
}

# Require root
require_root() {
    if ! is_root; then
        log_error "This script must be run as root"
        exit 1
    fi
}

# Check internet connection
check_internet() {
    if ! ping -c 1 8.8.8.8 &> /dev/null; then
        log_error "No internet connection detected"
        return 1
    fi
    return 0
}

# Detect architecture
get_arch() {
    case "$(uname -m)" in
        x86_64) echo "x86_64" ;;
        aarch64) echo "aarch64" ;;
        armv7l) echo "armv7l" ;;
        *) echo "unknown" ;;
    esac
}

# Spinner for long operations
spinner() {
    local pid=$1
    local message="$2"
    local delay=0.1
    local spinstr='|/-\'

    echo -n "$message "

    while [ "$(ps a | awk '{print $1}' | grep $pid)" ]; do
        local temp=${spinstr#?}
        printf " [%c]  " "$spinstr"
        local spinstr=$temp${spinstr%"$temp"}
        sleep $delay
        printf "\b\b\b\b\b\b"
    done

    printf "    \b\b\b\b"
}

# List of required binaries for the dotfiles
# This will be used by distro-specific installers
declare -ra REQUIRED_PACKAGES=(
    # Core
    "hyprland"
    "uwsm"
    "waybar"
    "rofi"
    "swaync"
    "kitty"
    "fish"
    "starship"

    # Theme
    "matugen"
    "swww"

    # System utilities
    "brightnessctl"
    "playerctl"
    "pamixer"
    "grim"
    "slurp"
    "wl-clipboard"
    "python-materialyoucolor"
)

# Optional packages
declare -ra OPTIONAL_PACKAGES=(
    "spicetify-cli"
    "python-pywalfox"
)
