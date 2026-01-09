#!/usr/bin/env bash
# =============================================================================
# NOCTALIA SHELL KILL - Quickshell-based Desktop Shell
# =============================================================================
# Stops: Noctalia (Quickshell), mako
# =============================================================================

echo "Stopping Noctalia shell (Quickshell-based)..."

# Stop Noctalia/Quickshell
if pgrep -f "quickshell.*noctalia" >/dev/null; then
    echo "  → Stopping Noctalia (Quickshell)"
    # Try systemd service first
    if systemctl --user is-active noctalia.service >/dev/null 2>&1; then
        systemctl --user stop noctalia.service
    else
        # Kill quickshell processes related to noctalia
        pkill -f "quickshell.*noctalia"
    fi
else
    echo "  ✓ Noctalia not running"
fi

# Also stop any quickshell instances
if pgrep -x "quickshell" >/dev/null; then
    echo "  → Stopping quickshell"
    pkill -x quickshell
fi

# Stop Mako
if pgrep -x "mako" >/dev/null; then
    echo "  → Stopping mako"
    pkill -x mako
else
    echo "  ✓ Mako not running"
fi

sleep 0.5

echo "Noctalia shell stopped successfully"
exit 0
