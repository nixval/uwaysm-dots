#!/usr/bin/env bash
# =============================================================================
# NOCTALIA BAR STARTUP (DUMMY)
# =============================================================================
# Noctalia - Quickshell-based desktop shell
# May need: mako/dunst for notifications
# =============================================================================

echo "Starting Noctalia bar..."

# TODO: Implement actual Noctalia startup
# Example: noctalia or quickshell --config ~/.config/noctalia

if ! pgrep -f "noctalia" >/dev/null; then
    echo "  → Starting noctalia (placeholder)"
    # noctalia &
    notify-send -u normal "Bar Manager" "Noctalia bar not yet configured"
else
    echo "  ✓ Noctalia already running"
fi

echo "Noctalia bar started (dummy implementation)"
exit 0
