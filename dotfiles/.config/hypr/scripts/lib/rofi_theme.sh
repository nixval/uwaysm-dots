#!/usr/bin/env bash
# =============================================================================
# ROFI THEME DYNAMIC VARIABLES
# =============================================================================
# Updates rofi themes with current hyprland rounding/border values
# Safe: skips if rofi not installed or themes don't exist
# =============================================================================

ROFI_DIR="$HOME/.config/rofi"
ROFI_THEMES_DIR="$ROFI_DIR/themes"
ROFI_MAIN_THEME="$ROFI_DIR/theme.rasi"

# Check if rofi is installed
_rofi_theme_check_rofi() {
    if ! command -v rofi &>/dev/null; then
        return 1
    fi
    return 0
}

# Check if rofi themes directory exists
_rofi_theme_check_themes() {
    if [ ! -d "$ROFI_THEMES_DIR" ]; then
        return 1
    fi
    return 0
}

# Update border-radius in rofi themes
# Usage: _rofi_theme_update_rounding <value>
_rofi_theme_update_rounding() {
    local rounding_value=$1

    # Safety checks
    if ! _rofi_theme_check_rofi; then
        return 0
    fi

    if ! _rofi_theme_check_themes; then
        return 0
    fi

    # Update all .rasi files in themes directory
    for theme_file in "$ROFI_THEMES_DIR"/*.rasi; do
        if [ -f "$theme_file" ]; then
            # Use sed for safe in-place replacement
            # Handles both "border-radius: XXpx;" and "border-radius: XX;" formats
            sed -i "s/border-radius: [0-9]*px;/border-radius: ${rounding_value}px;/g" "$theme_file" 2>/dev/null
            sed -i "s/border-radius: [0-9]*;/border-radius: ${rounding_value}px;/g" "$theme_file" 2>/dev/null
        fi
    done

    # Also update main theme.rasi (default for all scripts)
    if [ -f "$ROFI_MAIN_THEME" ]; then
        sed -i "s/border-radius: [0-9]*px;/border-radius: ${rounding_value}px;/g" "$ROFI_MAIN_THEME" 2>/dev/null
        sed -i "s/border-radius: [0-9]*;/border-radius: ${rounding_value}px;/g" "$ROFI_MAIN_THEME" 2>/dev/null
    fi

    return 0
}

# Update border size in rofi themes
# Usage: _rofi_theme_update_border <value>
# Only updates window border, not element borders
_rofi_theme_update_border() {
    local border_value=$1

    # Safety checks
    if ! _rofi_theme_check_rofi; then
        return 0
    fi

    if ! _rofi_theme_check_themes; then
        return 0
    fi

    # Update all .rasi files in themes directory
    for theme_file in "$ROFI_THEMES_DIR"/*.rasi; do
        if [ -f "$theme_file" ]; then
            # Only update border in window {} block (outer edge only)
            # This preserves element borders (list items, inputbar, etc.)
            awk '
            /^window \{/ { in_window=1 }
            /^}/ { if(in_window) in_window=0 }
            {
                if(in_window && /border: [0-9]*px;/) {
                    gsub(/border: [0-9]*px;/, "border: '"$border_value"'px;")
                }
                if(in_window && /border: [0-9]*;/) {
                    gsub(/border: [0-9]*;/, "border: '"$border_value"'px;")
                }
                print
            }
            ' "$theme_file" > "${theme_file}.tmp" && mv "${theme_file}.tmp" "$theme_file"
        fi
    done

    # Also update main theme.rasi (default for all scripts)
    if [ -f "$ROFI_MAIN_THEME" ]; then
        awk '
        /^window \{/ { in_window=1 }
        /^}/ { if(in_window) in_window=0 }
        {
            if(in_window && /border: [0-9]*px;/) {
                gsub(/border: [0-9]*px;/, "border: '"$border_value"'px;")
            }
            if(in_window && /border: [0-9]*;/) {
                gsub(/border: [0-9]*;/, "border: '"$border_value"'px;")
            }
            print
        }
        ' "$ROFI_MAIN_THEME" > "${ROFI_MAIN_THEME}.tmp" && mv "${ROFI_MAIN_THEME}.tmp" "$ROFI_MAIN_THEME"
    fi

    return 0
}

# Main update function for rounding
# Call this from rounding.sh
update_rofi_themes() {
    local rounding_value=$1

    # Only update if value is provided and is a number
    if [[ -z "$rounding_value" || ! "$rounding_value" =~ ^[0-9]+$ ]]; then
        return 0
    fi

    _rofi_theme_update_rounding "$rounding_value"
    return 0
}

# Main update function for border size
# Call this from border_size.sh
update_rofi_themes_border() {
    local border_value=$1

    # Only update if value is provided and is a number
    if [[ -z "$border_value" || ! "$border_value" =~ ^[0-9]+$ ]]; then
        return 0
    fi

    _rofi_theme_update_border "$border_value"
    return 0
}
