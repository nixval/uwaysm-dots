#!/usr/bin/env bash
# =============================================================================
# DEFAULT SHELL STARTUP - Waybar + Companion Services
# =============================================================================
# Starts: swww (wallpaper), Waybar, swaync, hypridle
# Stops: quickshell, mako, dunst
# =============================================================================

echo "Starting default shell (Waybar + companion services)..."

# 1. Stop Quickshell-based shells (conflict with waybar)
if pgrep -x "quickshell" >/dev/null; then
    echo "  → Stopping quickshell"
    pkill -x quickshell
    sleep 0.5
fi

# 2. Stop other notification daemons (prevent conflicts)
if pgrep -x "mako" >/dev/null; then
    echo "  → Stopping mako"
    pkill -x mako
fi
if pgrep -x "dunst" >/dev/null; then
    echo "  → Stopping dunst"
    pkill -x dunst
fi

# 3. Start swww (wallpaper daemon for waybar)
if ! pgrep -x "swww-daemon" >/dev/null; then
    echo "  → Starting swww-daemon"
    swww-daemon &
else
    echo "  ✓ swww-daemon already running"
fi

# 4. Start Hypridle (idle daemon)
if ! pgrep -x "hypridle" >/dev/null; then
    echo "  → Starting hypridle"
    if command -v uwsm &>/dev/null; then
        uwsm app -- hypridle &
    else
        hypridle &
    fi
else
    echo "  ✓ Hypridle already running"
fi

# 5. Start Swaync (notification daemon)
if ! pgrep -x "swaync" >/dev/null; then
    echo "  → Starting swaync"
    if command -v uwsm &>/dev/null; then
        systemctl --user start swaync.service 2>/dev/null || swaync &
    else
        swaync &
    fi
else
    echo "  ✓ Swaync already running"
fi

# 6. Start Waybar (status bar)
if ! pgrep -x "waybar" >/dev/null; then
    echo "  → Starting waybar"
    if command -v uwsm &>/dev/null; then
        if systemctl --user is-enabled waybar.service >/dev/null 2>&1; then
            systemctl --user start waybar.service
        else
            uwsm app -- waybar &
        fi
    else
        waybar &
    fi
else
    echo "  ✓ Waybar already running"
fi

echo "Default shell started successfully"
exit 0
