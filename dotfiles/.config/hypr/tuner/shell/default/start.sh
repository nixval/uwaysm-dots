#!/usr/bin/env bash
# =============================================================================
# DEFAULT SHELL STARTUP - Waybar + Companion Services
# =============================================================================
# Starts: swww, Waybar, mako
# =============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/paths.sh" 2>/dev/null || true

echo "Starting default shell (Waybar + mako)..."

# 1. Start swww-daemon
if ! pgrep -x "swww-daemon" >/dev/null; then
    echo "  → Starting swww-daemon"
    swww-daemon &
else
    echo "  ✓ swww-daemon already running"
fi

# 2. Start mako with config from tuner dir
if ! pgrep -x "mako" >/dev/null; then
    echo "  → Starting mako"
    # Use config file from tuner dir if exists, otherwise use defaults
    if [ -f "$MAKO_CONFIG" ]; then
        mako --config "$MAKO_CONFIG" &
    else
        # Inline config as fallback
        mako \
            --border-size=2 \
            --border-radius=12 \
            --default-timeout=5000 &
    fi
else
    echo "  ✓ Mako already running"
fi

# 3. Start waybar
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
