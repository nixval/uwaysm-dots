#!/usr/bin/env bash
# =============================================================================
# Workspace Cycle Script
# =============================================================================
# Usage:
#   workspace_cycle.sh next   - Cycle to next workspace
#   workspace_cycle.sh prev   - Cycle to previous workspace
#   workspace_cycle.sh goto N - Go to workspace N
# =============================================================================

cycle_workspace() {
    local direction=$1

    case "$direction" in
        next)
            hyprctl dispatch workspace e+1
            ;;
        prev)
            hyprctl dispatch workspace e-1
            ;;
        goto)
            local ws=$2
            if [ -n "$ws" ]; then
                hyprctl dispatch workspace "$ws"
            fi
            ;;
        *)
            echo "Usage: $0 {next|prev|goto <workspace>}"
            exit 1
            ;;
    esac
}

cycle_workspace "$1" "$2"
