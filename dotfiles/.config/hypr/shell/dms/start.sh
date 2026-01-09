#!/usr/bin/env bash
# =============================================================================
# DMS SHELL STARTUP - Quickshell-based Full Shell
# =============================================================================
# DMS (Dank Material Shell) - Full-featured Quickshell shell
# Has built-in: notifications, launcher, wallpaper, greetd, idle
# Starts: quickshell (DMS)
# Stops: waybar, swaync, hypridle, swww, awewww, mpvpaper, mako, dunst
# =============================================================================

echo "Starting DMS shell (Quickshell-based)..."

# 1. Stop Waybar ecosystem
if pgrep -x "waybar" >/dev/null; then
    echo "  → Stopping waybar"
    systemctl --user stop waybar.service 2>/dev/null || pkill -x waybar
fi
if pgrep -x "swaync" >/dev/null; then
    echo "  → Stopping swaync"
    systemctl --user stop swaync.service 2>/dev/null || pkill -x swaync
fi
if pgrep -x "hypridle" >/dev/null; then
    echo "  → Stopping hypridle"
    pkill -x hypridle
fi

# 2. Stop wallpaper backends (DMS handles wallpaper via Quickshell)
if pgrep -x "swww-daemon" >/dev/null; then
    echo "  → Stopping swww-daemon"
    pkill -x swww-daemon
fi
if pgrep -x "awewww" >/dev/null; then
    echo "  → Stopping awewww"
    pkill -x awewww
fi
if pgrep -f "mpvpaper" >/dev/null; then
    echo "  → Stopping mpvpaper"
    pkill -f mpvpaper
fi

# 3. Stop other notification daemons
if pgrep -x "mako" >/dev/null; then
    echo "  → Stopping mako"
    pkill -x mako
fi
if pgrep -x "dunst" >/dev/null; then
    echo "  → Stopping dunst"
    pkill -x dunst
fi

# 4. Start DMS (Quickshell)
if ! pgrep -f "quickshell.*dms" >/dev/null; then
    echo "  → Starting DMS (Quickshell)"
    # Check if DMS has a systemd service
    if systemctl --user is-enabled dms.service >/dev/null 2>&1; then
        systemctl --user start dms.service
    else
        # Try starting via uwsm or direct
        if command -v uwsm &>/dev/null; then
            uwsm app -- quickshell --config "$HOME/.config/dms" &
        else
            quickshell --config "$HOME/.config/dms" &
        fi
    fi
else
    echo "  ✓ DMS already running"
fi

echo "DMS shell started successfully"
exit 0
