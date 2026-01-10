#!/usr/bin/env bash
# =============================================================================
# DMS SHELL KILL - Quickshell-based Full Shell
# =============================================================================
# Stops: DMS (Quickshell) via systemd
# =============================================================================

echo "Stopping DMS shell (Quickshell-based)..."

# Stop DMS via systemd
if systemctl --user is-active dms.service >/dev/null 2>&1; then
    echo "  → Stopping DMS (systemd)"
    systemctl --user disable --now dms.service
elif pgrep -f "quickshell.*dms" >/dev/null; then
    echo "  → Stopping DMS (manual)"
    pkill -f "quickshell.*dms"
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
