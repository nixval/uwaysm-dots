#!/usr/bin/env bash
# =============================================================================
# DMS SHELL KILL
# =============================================================================
# Stops: DMS (Quickshell), quickshell
# =============================================================================

echo "Stopping DMS shell (Quickshell-based)..."

# Stop DMS via systemd
if systemctl --user is-active dms.service >/dev/null 2>&1; then
    echo "  → Stopping DMS (systemd)"
    systemctl --user disable --now dms.service 2>/dev/null
elif pgrep -f "quickshell.*dms" >/dev/null; then
    echo "  → Stopping DMS (manual)"
    pkill -f "quickshell.*dms" 2>/dev/null
else
    echo "  ✓ DMS not running"
fi

# Stop any quickshell instances
if pgrep -x "quickshell" >/dev/null; then
    echo "  → Stopping quickshell"
    pkill -x quickshell 2>/dev/null
fi

echo "DMS shell stopped successfully"
exit 0
