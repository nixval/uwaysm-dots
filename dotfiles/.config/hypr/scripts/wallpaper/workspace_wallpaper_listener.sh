#!/usr/bin/env bash
# Dynamic socket search
SEARCH_PATHS=("/tmp/hypr/" "$XDG_RUNTIME_DIR/hypr/")
for PATH_TO_SEARCH in "${SEARCH_PATHS[@]}"; do
    if [ -d "$PATH_TO_SEARCH" ]; then
        FOUND_PATH=$(find "$PATH_TO_SEARCH" -type s -name ".socket2*" 2>/dev/null | head -n 1)
        if [ -S "$FOUND_PATH" ]; then
            HYPRLAND_EVENT_SOCKET="$FOUND_PATH"
            break
        fi
    fi
done
[ -z "$HYPRLAND_EVENT_SOCKET" ] && echo "Socket not found" && exit 1

change_wallpaper() {
    local ws="$1"
    local wp_path="$HOME/Pictures/wallpapers/ws${ws}.gif"
    [ ! -f "$wp_path" ] && wp_path="$HOME/Pictures/wallpapers/default.gif"
    $HOME/.config/hypr/scripts/wallpaper/theme_apply.sh "$wp_path" "$ws"
}

current_ws=$(hyprctl activeworkspace -j | jq '.id')
change_wallpaper "$current_ws"

socat - UNIX-CONNECT:"$HYPRLAND_EVENT_SOCKET" | while read -r line; do
    [[ "$line" == workspace* ]] && new_ws="${line##*>>}" && change_wallpaper "$new_ws"
done
