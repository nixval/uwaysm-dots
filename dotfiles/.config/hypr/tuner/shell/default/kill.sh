#!/usr/bin/env bash
# =============================================================================
# DEFAULT SHELL KILL
# =============================================================================
# Stops: swww, mako, waybar
# =============================================================================

echo "Stopping default shell..."

# Stop waybar
if pgrep -x "waybar" >/dev/null; then
    echo "  → Stopping waybar"
    systemctl --user stop waybar.service 2>/dev/null || true
    pkill -x waybar 2>/dev/null || true
fi

# Stop mako
if pgrep -x "mako" >/dev/null; then
    echo "  → Stopping mako"
    makoctl dismiss --all 2>/dev/null || true
    pkill -x mako 2>/dev/null || true
fi

# Stop swww-daemon
if pgrep -x "swww-daemon" >/dev/null; then
    echo "  → Stopping swww-daemon"
    pkill -x swww-daemon 2>/dev/null || true
fi

echo "Default shell stopped"
exit 0
