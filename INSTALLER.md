# uwaysm-dots Installer

Cross-distro installer for uwaysm Hyprland dotfiles.

## Features

- **Cross-distro support**: Arch, Debian, Fedora, openSUSE, Gentoo, and NIX fallback
- **Automatic detection**: Detects your distribution and package manager
- **Modular installation**: Install only what you need
- **Safe backups**: Automatic backup of existing configurations
- **Interactive & non-interactive modes**: Flexible installation options

## Quick Start

```bash
# Clone the repository
git clone https://github.com/nixval/uwaysm-dots.git
cd uwaysm-dots

# Run the installer
./setup install
```

## Usage

```bash
./setup <command> [options]
```

### Commands

- `install` - Install uwaysm-dots (default)
- `update` - Update existing installation
- `uninstall` - Remove uwaysm-dots
- `list` - List stowed files
- `help` - Show help message

### Options

- `-y, --yes` - Run non-interactively (auto-confirm all prompts)
- `-n, --no-backup` - Skip backup of existing configs
- `-v, --verbose` - Verbose output
- `--skip-deps` - Skip dependency installation
- `--skip-stow` - Skip dotfiles stowing
- `--skip-setup` - Skip post-install setup

### Examples

```bash
# Interactive installation
./setup install

# Non-interactive installation
./setup install -y

# Install without dependencies (if already installed)
./setup install --skip-deps

# Update existing installation
./setup update

# Uninstall
./setup uninstall

# List stowed files
./setup list
```

## Installation Steps

The installer performs three main steps:

### 1. Dependencies

Detects your distribution and installs required packages:

- **Core**: Hyprland, UWSM, Waybar, Rofi, SwayNC, Kitty, Fish, Starship
- **Theme**: Matugen, swww
- **Utilities**: brightnessctl, playerctl, pamixer, grim, slurp, wl-clipboard

### 2. Stow

Copies or symlinks dotfiles to appropriate locations:

- `.config/` → `~/.config/`
- Theme and configuration files

### 3. Setup

Post-installation configuration:

- Sets up Fish shell
- Configures Hyprland with UWSM
- Generates initial theme
- Creates startup scripts

## Supported Distributions

### Officially Supported

- **Arch-based**: Arch, EndeavourOS, Cachyos, Garuda, Manjaro
- **Debian-based**: Debian, Ubuntu, Pop!_OS, Linux Mint, Zorin OS
- **Fedora-based**: Fedora, Nobara
- **openSUSE**: Tumbleweed, Leap

### Fallback

For unsupported distributions, the installer will use NIX package manager.

## Directory Structure

```
uwaysm-dots/
├── setup                    # Main installer script
├── scripts/
│   ├── lib/                 # Core libraries
│   │   ├── common.sh        # Utility functions
│   │   ├── distro.sh        # Distribution detection
│   │   ├── packages.sh      # Package management
│   │   └── stow.sh          # Dotfiles management
│   ├── distros/             # Distro-specific installers
│   │   ├── arch/
│   │   ├── debian/
│   │   ├── fedora/
│   │   └── nix/             # Fallback
│   └── steps/               # Installation steps
│       ├── 1-deps.sh        # Install dependencies
│       ├── 2-stow.sh        # Stow dotfiles
│       └── 3-setup.sh       # Post-install setup
└── dotfiles/                # Your dotfiles (or link to ./dots)
```

## Configuration

### Environment Variables

- `DOTFILES_DIR` - Custom dotfiles directory (default: `./dots`)
- `BACKUP_DIR` - Custom backup directory (default: `~/.config/uwaysm-dots/backup`)
- `INTERACTIVE` - Set to `0` for non-interactive mode
- `BACKUP` - Set to `0` to skip backups

### Example

```bash
# Use custom dotfiles directory
DOTFILES_DIR=~/.mydots ./setup install

# Non-interactive with no backup
INTERACTIVE=0 BACKUP=0 ./setup install -y
```

## Troubleshooting

### Installation Fails

1. Check internet connection
2. Ensure you have sudo privileges
3. Try with verbose mode: `./setup install -v`

### Dependencies Not Found

If some packages are not found for your distribution:

1. Install them manually
2. Use `--skip-deps` flag: `./setup install --skip-deps`

### Stow Conflicts

If you have existing configs:

1. The installer will automatically backup them
2. Check `~/.config/uwaysm-dots/backup/` for backups
3. To skip backup: `./setup install -n`

### Hyprland Won't Start

After installation:

1. Log out and log back in (or reboot)
2. Start Hyprland: `uwsm start hyprland`
3. Or select Hyprland from your login manager

## Uninstallation

```bash
# Remove uwaysm-dots
./setup uninstall

# This will:
# - Remove all symlinks
# - Offer to remove backups
# - Restore your original configs (from backups)
```

## Post-Installation

After installation:

1. **Set your wallpaper**:
   ```bash
   ~/.config/hypr/scripts/wallpaper/theme_apply.sh /path/to/wallpaper.jpg
   ```

2. **Customize theme**:
   - Edit `~/.config/hypr/colors.conf`
   - Use the theme selector: `~/.config/hypr/scripts/ui/rofi_theme_selector.sh`

3. **Enable startup apps**:
   - Edit `~/.config/hypr/autostart/startup.sh`

## Contributing

To add support for a new distribution:

1. Create a new directory in `scripts/distros/your-distro/`
2. Add `packages.conf` with package mappings
3. Add `install.sh` with installation logic
4. Update `scripts/lib/distro.sh` to detect your distro

## License

MIT License - See LICENSE file for details

## Credits

Inspired by [end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) installer approach.
