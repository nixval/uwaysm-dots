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
SCRIPT_BACKEND="$SCRIPT_DIR/wallpaper_backend.sh"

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
    # 1. Generate Static Cache (For Matugen - OPTIMIZED with libvips)
    if [[ "$WALLPAPER_PATH" != "$CACHE_IMG" ]]; then
        rm -f "$CACHE_IMG"
        if [ "$IS_VIDEO" = true ]; then
             ffmpeg -y -ss 00:00:01 -i "$WALLPAPER_PATH" -vframes 1 -q:v 2 "$CACHE_IMG" >/dev/null 2>&1
        else
             # Use libvips for resize (Fastest! 5-10x faster than ImageMagick)
             # Used by YouTube, Instagram for large-scale image processing
             if command -v vips &>/dev/null; then
                 vips thumbnail "$WALLPAPER_PATH" "$CACHE_IMG" 1920 \
                     --height=1920 \
                     --size=both \
                     --quality=90 \
                     2>/dev/null || \
                 # Fallback to FFmpeg if vips fails
                 ffmpeg -y -i "$WALLPAPER_PATH" \
                     -vf "scale='min(1920,iw)':'min(1920,ih)'" \
                     -q:v 2 \
                     "$CACHE_IMG" >/dev/null 2>&1 || \
                 # Last resort: ImageMagick
                 if command -v magick &>/dev/null; then
                     magick "$WALLPAPER_PATH[0]" \
                         -resize "1920x1920>" \
                         -strip \
                         -quality 90 \
                         "$CACHE_IMG"
                 else
                     cp -f "$WALLPAPER_PATH" "$CACHE_IMG"
                 fi
             else
                 # vips not found, try FFmpeg
                 ffmpeg -y -i "$WALLPAPER_PATH" \
                     -vf "scale='min(1920,iw)':'min(1920,ih)'" \
                     -q:v 2 \
                     "$CACHE_IMG" >/dev/null 2>&1 || \
                 if command -v magick &>/dev/null; then
                     magick "$WALLPAPER_PATH[0]" \
                         -resize "1920x1920>" \
                         -strip \
                         -quality 90 \
                         "$CACHE_IMG"
                 else
                     cp -f "$WALLPAPER_PATH" "$CACHE_IMG"
                 fi
             fi
        fi
    fi

    # 2. Generate Rofi Header Background (libvips with blur effect)
    # Resize to 700x200 for instant rofi loading + blur for elegance
    # ALWAYS regenerate rofi bg (even if wallpaper same) to apply theme changes

    # Check if we need to regenerate (force regeneration for rofi bg updates)
    ROFI_HASH=$(echo -n "${WALLPAPER_PATH}_rofi" | md5sum | awk '{print $1}')
    REGENERATE_ROFI=true

    if [ -f "$CACHE_DIR/rofi_hash" ]; then
        LAST_ROFI_HASH=$(cat "$CACHE_DIR/rofi_hash")
        if [ "$LAST_ROFI_HASH" = "$ROFI_HASH" ]; then
            REGENERATE_ROFI=false
        fi
    fi

    if [ "$REGENERATE_ROFI" = true ]; then
        # Use config dimensions (1920x1080) - large enough to prevent repeating
        # Rofi will display a portion of this centered image
        ROFI_IMG_WIDTH="$ROFI_WIDTH"
        ROFI_IMG_HEIGHT="$ROFI_HEIGHT"

        # Get original image dimensions to preserve aspect ratio
        if command -v vips &>/dev/null; then
            # Use vips to get dimensions (more reliable)
            DIMS=$(vips img_sizes "$CACHE_IMG" 2>/dev/null) || DIMS=""
            if [ -n "$DIMS" ]; then
                ORIGINAL_WIDTH=$(echo "$DIMS" | awk '{print $1}')
                ORIGINAL_HEIGHT=$(echo "$DIMS" | awk '{print $2}')
            else
                # Fallback to identify (ImageMagick)
                DIMS=$(identify -format "%w %h" "$CACHE_IMG" 2>/dev/null) || DIMS="1920 1080"
                ORIGINAL_WIDTH=$(echo "$DIMS" | awk '{print $1}')
                ORIGINAL_HEIGHT=$(echo "$DIMS" | awk '{print $2}')
            fi
        elif command -v magick &>/dev/null; then
            DIMS=$(identify -format "%w %h" "$CACHE_IMG" 2>/dev/null) || DIMS="1920 1080"
            ORIGINAL_WIDTH=$(echo "$DIMS" | awk '{print $1}')
            ORIGINAL_HEIGHT=$(echo "$DIMS" | awk '{print $2}')
        else
            # Default dimensions if we can't detect
            ORIGINAL_WIDTH=1920
            ORIGINAL_HEIGHT=1080
        fi

        # Calculate target dimensions maintaining original aspect ratio
        # Use bc for floating point calculation
        if [ "$ORIGINAL_WIDTH" -gt 0 ]; then
            CALC_HEIGHT=$(echo "scale=0; $ROFI_IMG_WIDTH * $ORIGINAL_HEIGHT / $ORIGINAL_WIDTH" | bc 2>/dev/null || echo "$ROFI_IMG_HEIGHT")
            # Ensure we use the larger of calculated or configured height to prevent repeating
            if [ "$CALC_HEIGHT" -gt "$ROFI_IMG_HEIGHT" ]; then
                TARGET_HEIGHT=$CALC_HEIGHT
            else
                TARGET_HEIGHT=$ROFI_IMG_HEIGHT
            fi
        else
            TARGET_HEIGHT=$ROFI_IMG_HEIGHT
        fi

        # Generate rofi background with proper dimensions and elegant blur
        if command -v vips &>/dev/null; then
            # Resize with proper aspect ratio, no cropping
            vips thumbnail "$CACHE_IMG" "$ROFI_BG" "$ROFI_IMG_WIDTH" \
                --height="$TARGET_HEIGHT" \
                --size=both \
                2>/dev/null

            # Apply elegant gaussian blur using FFmpeg
            # Using gblur instead of boxblur for smoother, more elegant effect
            # sigma=8 gives nice frosted glass effect without being too blurry
            ffmpeg -y -i "$ROFI_BG" \
                -vf "gblur=sigma=8" \
                -q:v 4 \
                "${ROFI_BG}.tmp" >/dev/null 2>&1 && \
            mv "${ROFI_BG}.tmp" "$ROFI_BG" 2>/dev/null || \
            # Fallback to regenerate with FFmpeg + blur if blur fails
            ffmpeg -y -i "$CACHE_IMG" \
                -vf "scale=${ROFI_IMG_WIDTH}:-2,gblur=sigma=8" \
                -q:v 4 \
                "$ROFI_BG" >/dev/null 2>&1 || \
            # Last resort: ImageMagick with gaussian blur
            if command -v magick &>/dev/null; then
                magick "$CACHE_IMG" \
                    -resize "${ROFI_IMG_WIDTH}x" \
                    -blur 0x8 \
                    -strip \
                    -quality 85 \
                    "$ROFI_BG"
            else
                # If blur fails but thumbnail worked, keep the thumbnail
                true
            fi
        else
            # vips not found, use FFmpeg with elegant gaussian blur
            ffmpeg -y -i "$CACHE_IMG" \
                -vf "scale=${ROFI_IMG_WIDTH}:-2,gblur=sigma=8" \
                -q:v 4 \
                "$ROFI_BG" >/dev/null 2>&1 || \
            if command -v magick &>/dev/null; then
                magick "$CACHE_IMG" \
                    -resize "${ROFI_IMG_WIDTH}x" \
                    -blur 0x8 \
                    -strip \
                    -quality 85 \
                    "$ROFI_BG"
            else
                cp -f "$CACHE_IMG" "$ROFI_BG"
            fi
        fi

        # Save rofi hash
        echo "$ROFI_HASH" > "$CACHE_DIR/rofi_hash"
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
"$SCRIPT_DIR/../shell/shell.sh" reload &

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

# CRUCIAL: Wait for CRITICAL tasks only (GTK theme, NOT rofi bg generation)
# Rofi bg runs in background, doesn't block theme application
wait $PID_GTK 2>/dev/null

# Rofi bg generation continues in background - notify immediately
smart_notify "low" "Theme Applied" "Colors Updated"
