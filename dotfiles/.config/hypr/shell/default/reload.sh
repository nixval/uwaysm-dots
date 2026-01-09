#!/usr/bin/env bash
# =============================================================================
# DEFAULT BAR RELOAD - Waybar + Companion Services
# =============================================================================
# Reloads: Waybar (config/theme), swaync (config/theme)
# Note: Hypridle doesn't need reload
# =============================================================================

echo "Reloading default bar (Waybar + swaync)..."

# 1. Reload Waybar
if pgrep -x "waybar" >/dev/null; then
    echo "  → Reloading waybar"
    # Try systemctl reload first, fallback to SIGUSR1
    if systemctl --user is-active waybar.service >/dev/null 2>&1; then
        systemctl --user reload waybar.service 2>/dev/null || pkill -SIGUSR1 waybar
    else
        pkill -SIGUSR1 waybar
    fi
    echo "  ✓ Waybar reloaded"
else
    echo "  ✗ Waybar not running"
fi

# 2. Reload Swaync
if pgrep -x "swaync" >/dev/null; then
    echo "  → Reloading swaync"
    # Try systemctl reload first, fallback to swaync-client
    if systemctl --user is-active swaync.service >/dev/null 2>&1; then
        systemctl --user reload swaync.service 2>/dev/null || swaync-client --reload-css
    else
        swaync-client --reload-css
    fi
    echo "  ✓ Swaync reloaded"
else
    echo "  ✗ Swaync not running"
fi

echo "Default bar reloaded successfully"
exit 0
