#!/usr/bin/env bash
# ==============================================================================
# HYPRLAND LAYOUT SWITCHER (MINIMAL)
# ==============================================================================
# Usage: 
#   ./layout.sh --next          (Toggle Dwindle <-> Master)
#   ./layout.sh --set dwindle   (Force Dwindle)
#   ./layout.sh --set master    (Force Master)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/../lib/paths.sh" 2>/dev/null || true

LAYOUT_CONF="$HYPR_TUNE_STATE/layout.conf"

# 1. Available Layouts (Minimal)
# Uncomment "scrolling" or "hy3" if you install those plugins later.
LAYOUTS=(
    "dwindle"
    "master"
    # "scrolling"
    # "hy3"
)

# 2. Parse Arguments
ACTION=""
TARGET=""

while [[ "$#" -gt 0 ]]; do
    case $1 in
        --next) ACTION="next" ;;
        --set)  ACTION="set"; TARGET="$2"; shift ;;
        *) echo "Usage: $0 --next | --set <layout>"; exit 1 ;;
    esac
    shift
done

# 3. Helper: Get Current Index
get_index() {
    local current=$1
    for i in "${!LAYOUTS[@]}"; do
        if [[ "${LAYOUTS[$i]}" == "$current" ]]; then
            echo "$i"
            return
        fi
    done
    echo "0" # Default to 0 if unknown
}

# 4. Determine New Layout
CURRENT=$(hyprctl getoption general:layout -j | jq -r '.str')
CURRENT_IDX=$(get_index "$CURRENT")
TOTAL=${#LAYOUTS[@]}

if [ "$ACTION" == "set" ]; then
    # Validasi input target
    VALID=0
    for l in "${LAYOUTS[@]}"; do
        if [[ "$l" == "$TARGET" ]]; then VALID=1; break; fi
    done
    
    if [ "$VALID" -eq 1 ]; then
        NEW_LAYOUT=$TARGET
    else
        notify-send -u critical "Layout Error" "Invalid layout: $TARGET"
        exit 1
    fi

elif [ "$ACTION" == "next" ]; then
    # Cycle logic
    NEW_IDX=$(( (CURRENT_IDX + 1) % TOTAL ))
    NEW_LAYOUT=${LAYOUTS[$NEW_IDX]}
fi

# 5. Apply & Persist
if [ "$NEW_LAYOUT" != "$CURRENT" ]; then
    echo ":: Switching to: $NEW_LAYOUT"
    
    # Save State
    if [ ! -f "$LAYOUT_CONF" ]; then touch "$LAYOUT_CONF"; fi
    echo "general:layout = $NEW_LAYOUT" > "$LAYOUT_CONF"
    
    # Apply
    hyprctl reload
    notify-send -u low -t 1500 "Layout" "Switched to: ${NEW_LAYOUT^^}"
else
    echo ":: Already on $NEW_LAYOUT"
fi    case $1 in
        --set)
            TARGET="$2"
            shift
            ;;
        --next)
            # Find index of current
            for i in "${!LAYOUTS[@]}"; do
               if [[ "${LAYOUTS[$i]}" = "${CURRENT_LAYOUT}" ]]; then
                   NEXT_INDEX=$(( (i + 1) % ${#LAYOUTS[@]} ))
                   TARGET="${LAYOUTS[$NEXT_INDEX]}"
                   break
               fi
            done
            ;;
        *)
            echo "Usage: $0 --set <dwindle|master|hy3|scrolling> | --next"
            exit 1
            ;;
    esac
    shift
done

# If logic failed to find target (e.g. current layout invalid), default to dwindle
if [ -z "$TARGET" ]; then TARGET="dwindle"; fi

# ------------------------------------------------------------------------------
# 3. EXECUTE
# ------------------------------------------------------------------------------
# Only apply if changing (Optimization)
if [ "$TARGET" != "$CURRENT_LAYOUT" ]; then
    apply_layout "$TARGET"
else
    echo "Already on $TARGET"
fi

