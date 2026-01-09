#!/usr/bin/env bash
# =============================================================================
# DEFAULT BAR KILL - Waybar + Companion Services
# =============================================================================
# Stops: Waybar, swaync, hypridle
# =============================================================================

echo "Stopping default bar (Waybar + companion services)..."

# 1. Stop Waybar
if pgrep -x "waybar" >/dev/null; then
    echo "  → Stopping waybar"
    # Try systemctl first, fallback to pkill
    if systemctl --user is-active waybar.service >/dev/null 2>&1; then
        systemctl --user stop waybar.service
    else
        pkill -x waybar
    fi
else
    echo "  ✓ Waybar not running"
fi

# 2. Stop Swaync
if pgrep -x "swaync" >/dev/null; then
    echo "  → Stopping swaync"
    # Try systemctl first, fallback to pkill
    if systemctl --user is-active swaync.service >/dev/null 2>&1; then
        systemctl --user stop swaync.service
    else
        pkill -x swaync
    fi
else
    echo "  ✓ Swaync not running"
fi

# 3. Stop Hypridle
if pgrep -x "hypridle" >/dev/null; then
    echo "  → Stopping hypridle"
    pkill -x hypridle
else
    echo "  ✓ Hypridle not running"
fi

# Wait for processes to terminate
sleep 0.5

echo "Default bar stopped successfully"
exit 0
