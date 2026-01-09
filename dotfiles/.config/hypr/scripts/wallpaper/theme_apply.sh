#!/usr/bin/env bash

# -----------------------------------------------------------------------------
# Theme Applicator V2.3 (OPTIMIZED + CONFIGURABLE)
# -----------------------------------------------------------------------------
# 1. Visuals apply via wallpaper_backend.sh
# 2. Matugen caching (skip if same wallpaper)
# 3. Parallelized operations
# 4. Spicetify in background (non-blocking)
# 5. Centralized configuration file
# -----------------------------------------------------------------------------

# Script Directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_FILE="$SCRIPT_DIR/theme_config.conf"

# Load Configuration
if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
else
    echo "ERROR: Config file not found: $CONFIG_FILE"
    notify-send -u critical "Theme Error" "Config file missing!"
    exit 1
fi

# Variables
WALLPAPER_PATH="$1"
WB_DIR="$HOME/.config/waybar"
TYPE_FILE="$MATUGEN_TYPE_FILE"
SCRIPT_BACKEND="$HOME/.config/hypr/scripts/wallpaper/wallpaper_backend.sh"

# Smart Notification Function
smart_notify() {
    [ "$SMART_NOTIFY" != "true" ] && return 0
    local urgency="$1"
    local title="$2"
    local msg="$3"
    if pgrep -x swaync >/dev/null || pgrep -x mako >/dev/null || pgrep -x dunst >/dev/null; then
        notify-send -u "$urgency" "$title" "$msg"
    fi
}

# 1. Validation
if [ -z "$WALLPAPER_PATH" ] || [ ! -f "$WALLPAPER_PATH" ]; then
    smart_notify "critical" "Theme Error" "Invalid wallpaper path."
    exit 1
fi

# 2. Source Backend Library
if [ -f "$SCRIPT_BACKEND" ]; then
    source "$SCRIPT_BACKEND"
else
    smart_notify "critical" "Error" "Backend script not found!"
    exit 1
fi

# Check if video
IS_VIDEO=false
MIME=$(file -b --mime-type "$WALLPAPER_PATH")
if [[ "$MIME" == video/* ]]; then IS_VIDEO=true; fi

# 3. Detect Monitor
if [ "$AUTO_DETECT_MONITOR" = "true" ]; then
    FOCUSED_MONITOR=$(hyprctl monitors -j | jq -r '.[] | select(.focused) | .name')
    [ -z "$FOCUSED_MONITOR" ] && FOCUSED_MONITOR="$FALLBACK_MONITOR"
else
    FOCUSED_MONITOR="$FALLBACK_MONITOR"
fi

# -----------------------------------------------------------------------------
# MATUGEN CACHING CHECK
# -----------------------------------------------------------------------------
WALLPAPER_HASH=$(echo -n "$WALLPAPER_PATH" | md5sum | awk '{print $1}')
SKIP_MATUGEN=false

if [ -f "$MATUGEN_HASH_FILE" ]; then
    LAST_HASH=$(cat "$MATUGEN_HASH_FILE")
    if [ "$LAST_HASH" = "$WALLPAPER_HASH" ]; then
        SKIP_MATUGEN=true
    fi
fi

# -----------------------------------------------------------------------------
# PARALLEL EXECUTION
# -----------------------------------------------------------------------------

# TASK A: Apply Wallpaper (Visuals)
(
    set_wallpaper_backend "$WALLPAPER_PATH" "$FOCUSED_MONITOR"
) &
PID_VISUAL=$!

# TASK B & C: Cache & Rofi Background (SEQUENTIAL in Background)
(
    # 1. Generate Static Cache (For Matugen)
    if [[ "$WALLPAPER_PATH" != "$CACHE_IMG" ]]; then
        rm -f "$CACHE_IMG"
        if [ "$IS_VIDEO" = true ]; then
             ffmpeg -y -ss 00:00:01 -i "$WALLPAPER_PATH" -vframes 1 -q:v 2 "$CACHE_IMG" >/dev/null 2>&1
        else
             if command -v magick &>/dev/null; then
                 magick "$WALLPAPER_PATH[0]" "$CACHE_IMG"
             else
                 cp -f "$WALLPAPER_PATH" "$CACHE_IMG"
             fi
        fi
    fi

    # 2. Generate Rofi Header Background (MUST SUCCEED)
    if command -v magick &>/dev/null; then
        magick "$CACHE_IMG" \
            -gravity center \
            -extent "${ROFI_WIDTH}x${ROFI_HEIGHT}" \
            -strip \
            -quality "$IMAGE_QUALITY" \
            "$ROFI_BG"
    else
        cp -f "$CACHE_IMG" "$ROFI_BG"
    fi
) &
PID_GENERATION=$!

# TASK D: Parallel GTK Theme Refresh (runs while matugen processes)
(
    if [ "$GTK_THEME_REFRESH" = "true" ]; then
        gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
        current_theme=$(gsettings get org.gnome.desktop.interface gtk-theme)
        if [[ "$current_theme" == *'adw-gtk3'* ]]; then
            gsettings set org.gnome.desktop.interface gtk-theme 'Adwaita'
            gsettings set org.gnome.desktop.interface gtk-theme "$current_theme"
        else
            gsettings set org.gnome.desktop.interface gtk-theme "$DEFAULT_GTK_THEME"
        fi
    fi
) &
PID_GTK=$!

# -----------------------------------------------------------------------------
# MAIN THREAD: GENERATE COLORS (Optimized with Caching)
# -----------------------------------------------------------------------------

if [ -f "$TYPE_FILE" ]; then
    CURRENT_TYPE=$(cat "$TYPE_FILE")
else
    CURRENT_TYPE="$DEFAULT_MATUGEN_TYPE"
fi

# Skip matugen if wallpaper hasn't changed
if [ "$SKIP_MATUGEN" = false ]; then
    # Logic:
    # If Video -> Must wait for Cache Generation (Matugen can't read mp4)
    # If Image -> Try direct source first (Faster), fallback to cache if fail
    if [ "$IS_VIDEO" = true ]; then
        wait $PID_GENERATION
        matugen image "$CACHE_IMG" -t "$CURRENT_TYPE"
    else
        if ! matugen image "$WALLPAPER_PATH" -t "$CURRENT_TYPE" 2>/dev/null; then
            wait $PID_GENERATION
            matugen image "$CACHE_IMG" -t "$CURRENT_TYPE"
        fi
    fi
    # Save hash for next time
    echo "$WALLPAPER_HASH" > "$MATUGEN_HASH_FILE"
fi

# -----------------------------------------------------------------------------
# RELOAD SERVICES (Optimized)
# -----------------------------------------------------------------------------

# Waybar CSS backup (for debugging/rollback)
if [ -f "$WB_DIR/colors.css" ]; then
    cp -a "$WB_DIR/colors.css" "$WB_DIR/colors.css.bak" 2>/dev/null || true
fi

# Reload Apps (parallelized)
pkill -SIGUSR1 kitty &

# Shell reload - Smart reload based on active shell (waybar, dms, noctalia, etc.)
# This handles the shell and its companion services (swaync, etc.)
$HOME/.config/hypr/scripts/shell/shell.sh reload &

# Hyprland reload
uwsm app -- hyprctl reload &

# Spicetify and Pywalfox - SLOW operations, run in background
# These don't block the script from finishing
(
    if [ "$SPICETIFY_INTEGRATION" = "true" ]; then
        if pgrep -x spotify >/dev/null 2>&1; then
            spicetify apply -n >/dev/null 2>&1
        fi
    fi
) &
(
    if [ "$PYWALFOX_INTEGRATION" = "true" ]; then
        pywalfox update >/dev/null 2>&1
    fi
) &

# CRUCIAL: Wait for critical tasks before exit
wait $PID_GENERATION $PID_GTK 2>/dev/null

smart_notify "low" "Theme Applied" "Rofi Background Updated"
