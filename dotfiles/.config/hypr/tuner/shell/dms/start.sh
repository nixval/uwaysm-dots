#!/usr/bin/env bash
# =============================================================================
# DMS SHELL STARTUP - Quickshell-based Full Shell
# =============================================================================
# DMS (Dank Material Shell) - Full-featured Quickshell shell
# Starts: quickshell (DMS) via systemd
# This script ONLY starts services. Stopping other shells is handled by switcher
# =============================================================================

echo "Starting DMS shell (Quickshell-based)..."

# Start DMS via systemd
if ! pgrep -f "quickshell.*dms" >/dev/null; then
    echo "  → Starting DMS (systemd)"
    systemctl --user enable --now dms.service 2>/dev/null || {
        echo "  ⚠ Failed to start DMS service"
        echo "    (make sure dms.service exists in ~/.config/systemd/user/)"
        exit 1
    }
else
    echo "  ✓ DMS already running"
fi

echo "DMS shell started successfully"
exit 0
