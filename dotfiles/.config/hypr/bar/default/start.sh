#!/usr/bin/env bash
# =============================================================================
# DEFAULT BAR STARTUP - Waybar + Companion Services
# =============================================================================
# Starts: Waybar, swaync, hypridle
# =============================================================================

echo "Starting default bar (Waybar + companion services)..."

# 1. Start Hypridle (idle daemon)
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

# 2. Start Swaync (notification daemon)
if ! pgrep -x "swaync" >/dev/null; then
    echo "  → Starting swaync"
    if command -v uwsm &>/dev/null; then
        # swaync usually runs as service
        systemctl --user start swaync.service 2>/dev/null || swaync &
    else
        swaync &
    fi
else
    echo "  ✓ Swaync already running"
fi

# 3. Start Waybar (status bar)
if ! pgrep -x "waybar" >/dev/null; then
    echo "  → Starting waybar"
    if command -v uwsm &>/dev/null; then
        # Check if running as service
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

echo "Default bar started successfully"
exit 0
