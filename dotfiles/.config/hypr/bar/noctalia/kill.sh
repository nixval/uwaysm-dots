#!/usr/bin/env bash
# =============================================================================
# NOCTALIA BAR KILL (DUMMY)
# =============================================================================

echo "Stopping Noctalia bar..."

# TODO: Implement actual Noctalia kill
# Example: pkill -f noctalia or quit via dbus

if pgrep -f "noctalia" >/dev/null; then
    echo "  → Stopping noctalia (placeholder)"
    # pkill -f noctalia
    notify-send -u normal "Bar Manager" "Noctalia bar not yet configured"
else
    echo "  ✓ Noctalia not running"
fi

echo "Noctalia bar stopped (dummy implementation)"
exit 0
