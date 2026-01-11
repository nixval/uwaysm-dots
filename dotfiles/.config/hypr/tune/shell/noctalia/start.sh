#!/usr/bin/env bash
# =============================================================================
# NOCTALIA SHELL STARTUP - Quickshell-based Desktop Shell
# =============================================================================
# Noctalia - Quickshell-based desktop environment
# Needs: mako for notifications
# Has: wallpaper via Quickshell
# Starts: quickshell (Noctalia) via systemd, mako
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
    systemctl --user stop hypridle.service 2>/dev/null || pkill -x hypridle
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
    systemctl --user enable --now mako.service 2>/dev/null || mako &
else
    echo "  ✓ Mako already running"
fi

# 5. Start Noctalia via systemd
if ! pgrep -f "quickshell.*noctalia" >/dev/null; then
    echo "  → Starting Noctalia (systemd)"
    systemctl --user enable --now noctalia.service
else
    echo "  ✓ Noctalia already running"
fi

echo "Noctalia shell started successfully"
exit 0
