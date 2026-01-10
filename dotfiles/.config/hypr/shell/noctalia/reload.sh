#!/usr/bin/env bash
# =============================================================================
# NOCTALIA BAR RELOAD
# =============================================================================
# Restarts Noctalia service to apply config/theme changes
# =============================================================================

echo "Reloading Noctalia bar..."

if systemctl --user is-active noctalia.service >/dev/null 2>&1; then
    echo "  → Restarting Noctalia service"
    systemctl --user restart noctalia.service
    echo "  ✓ Noctalia reloaded"
else
    echo "  ✗ Noctalia not running via systemd"
    exit 1
fi

echo "Noctalia bar reloaded successfully"
exit 0
