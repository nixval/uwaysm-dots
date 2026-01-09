#!/usr/bin/env bash
# =============================================================================
# DMS SHELL KILL - Quickshell-based Full Shell
# =============================================================================
# Stops: DMS (Quickshell)
# =============================================================================

echo "Stopping DMS shell (Quickshell-based)..."

# Stop DMS/Quickshell
if pgrep -f "quickshell.*dms" >/dev/null; then
    echo "  → Stopping DMS (Quickshell)"
    # Try systemd service first
    if systemctl --user is-active dms.service >/dev/null 2>&1; then
        systemctl --user stop dms.service
    else
        # Kill quickshell processes related to dms
        pkill -f "quickshell.*dms"
    fi
else
    echo "  ✓ DMS not running"
fi

# Also stop any quickshell instances
if pgrep -x "quickshell" >/dev/null; then
    echo "  → Stopping quickshell"
    pkill -x quickshell
fi

sleep 0.5

echo "DMS shell stopped successfully"
exit 0
