#!/usr/bin/env bash
# =============================================================================
# NOCTALIA SHELL KILL
# =============================================================================
# Stops: Quickshell Noctalia, mako
# =============================================================================

echo "Stopping Noctalia shell..."

# Stop Noctalia
if systemctl --user is-active noctalia.service >/dev/null 2>&1; then
    echo "  → Stopping Noctalia"
    systemctl --user disable --now noctalia.service 2>/dev/null
elif pgrep -f "quickshell.*noctalia" >/dev/null; then
    echo "  → Stopping Noctalia (manual)"
    pkill -f "quickshell.*noctalia" 2>/dev/null
else
    echo "  ✓ Noctalia not running"
fi

# Stop quickshell
if pgrep -x "quickshell" >/dev/null; then
    echo "  → Stopping quickshell"
    pkill -x quickshell 2>/dev/null
fi

# Stop mako
if pgrep -x "mako" >/dev/null; then
    echo "  → Stopping mako"
    makoctl dismiss --all 2>/dev/null || true
    pkill -x mako 2>/dev/null || true
fi

echo "Noctalia shell stopped successfully"
exit 0
