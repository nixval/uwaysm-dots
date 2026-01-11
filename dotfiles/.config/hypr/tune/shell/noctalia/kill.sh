#!/usr/bin/env bash
# =============================================================================
# NOCTALIA SHELL KILL - Quickshell-based Desktop Shell
# =============================================================================
# Stops: Noctalia (Quickshell) via systemd, mako
# =============================================================================

echo "Stopping Noctalia shell (Quickshell-based)..."

# Stop Noctalia via systemd
if systemctl --user is-active noctalia.service >/dev/null 2>&1; then
    echo "  → Stopping Noctalia (systemd)"
    systemctl --user disable --now noctalia.service
elif pgrep -f "quickshell.*noctalia" >/dev/null; then
    echo "  → Stopping Noctalia (manual)"
    pkill -f "quickshell.*noctalia"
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
    systemctl --user disable --now mako.service 2>/dev/null || pkill -x mako
else
    echo "  ✓ Mako not running"
fi

sleep 0.5

echo "Noctalia shell stopped successfully"
exit 0
