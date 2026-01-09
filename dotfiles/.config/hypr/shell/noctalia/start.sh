#!/usr/bin/env bash
# =============================================================================
# NOCTALIA SHELL STARTUP - Quickshell-based Desktop Shell
# =============================================================================
# Noctalia - Quickshell-based desktop environment
# Needs: mako/dunst for notifications (user preference)
# Has: wallpaper via Quickshell
# Starts: quickshell (Noctalia), mako (notification)
# Stops: waybar, swaync, hypridle, swww, awewww, mpvpaper, dunst
# =============================================================================

echo "Starting Noctalia shell (Quickshell-based)..."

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

# 2. Stop wallpaper backends (Noctalia handles wallpaper via Quickshell)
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

# 3. Stop other notification daemons (mako will be started)
if pgrep -x "dunst" >/dev/null; then
    echo "  → Stopping dunst"
    pkill -x dunst
fi

# 4. Start Mako (notification daemon for Noctalia)
if ! pgrep -x "mako" >/dev/null; then
    echo "  → Starting mako"
    if command -v uwsm &>/dev/null; then
        uwsm app -- mako &
    else
        mako &
    fi
else
    echo "  ✓ Mako already running"
fi

# 5. Start Noctalia (Quickshell)
if ! pgrep -f "quickshell.*noctalia" >/dev/null; then
    echo "  → Starting Noctalia (Quickshell)"
    # Check if Noctalia has a systemd service
    if systemctl --user is-enabled noctalia.service >/dev/null 2>&1; then
        systemctl --user start noctalia.service
    else
        # Try starting via uwsm or direct
        if command -v uwsm &>/dev/null; then
            uwsm app -- quickshell --config "$HOME/.config/noctalia" &
        else
            quickshell --config "$HOME/.config/noctalia" &
        fi
    fi
else
    echo "  ✓ Noctalia already running"
fi

echo "Noctalia shell started successfully"
exit 0
