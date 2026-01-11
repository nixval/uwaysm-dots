#!/usr/bin/env bash
# =============================================================================
# DMS BAR RELOAD
# =============================================================================
# Restarts DMS service to apply config/theme changes
# =============================================================================

echo "Reloading DMS bar..."

if systemctl --user is-active dms.service >/dev/null 2>&1; then
    echo "  → Restarting DMS service"
    systemctl --user restart dms.service
    echo "  ✓ DMS reloaded"
else
    echo "  ✗ DMS not running via systemd"
    exit 1
fi

echo "DMS bar reloaded successfully"
exit 0
