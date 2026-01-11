#!/usr/bin/env bash
# =============================================================================
# ROFI THEME SELECTOR
# =============================================================================
# Selects and applies rofi themes from ~/.config/rofi/themes/
# Updates ~/.config/rofi/config.rasi to use selected theme
# =============================================================================

ROFI_THEMES_DIR="$HOME/.config/rofi/themes"
ROFI_CONFIG="$HOME/.config/rofi/config.rasi"
NOTIFY_ICON="${HOME}/.config/hypr/scripts/lib/icons/rofi.png"

# Theme names and descriptions (order matters)
declare -a themes
declare -a theme_names

# Define themes in order (avoid duplicates)
declare -a theme_files=(
    "theme:Classic Wallpaper"
    "custom:Elegant Matugen"
    "custom2:Vibrant Block"
    "custom3:Wallpaper Grid"
    "custom4:Minimalist Card"
    "custom5:Split Horizontal"
    "custom6:Soft Floating"
    "custom7:Bottom Wallpaper"
    "custom8:Glassmorphism"
    "custom9:Top Compact"
    "custom10:Side Drawer"
    "custom11:Full Width Top"
    "custom12:Card Shadow"
)

# Build themes and theme_names arrays
find_themes() {
    if [ ! -d "$ROFI_THEMES_DIR" ]; then
        echo "Themes directory not found: $ROFI_THEMES_DIR"
        exit 1
    fi

    for entry in "${theme_files[@]}"; do
        IFS=':' read -r file name <<< "$entry"

        # Handle theme.rasi (in main rofi dir) vs custom*.rasi (in themes dir)
        local full_path
        if [[ "$file" == "theme" ]]; then
            full_path="$HOME/.config/rofi/${file}.rasi"
        else
            full_path="$ROFI_THEMES_DIR/${file}.rasi"
        fi

        if [ -f "$full_path" ]; then
            themes+=("$full_path")
            theme_names+=("$name")
        fi
    done
}

# Get currently active theme
get_current_theme() {
    grep -v '//' "$ROFI_CONFIG" | grep '@theme' | tail -1 | sed 's/.*@theme "\(.*\)".*/\1/' | sed "s|${HOME}|~|"
}

# Apply selected theme to config.rasi
apply_theme() {
    local theme_path="$1"
    local theme_name="$2"

    # Convert to tilde path
    local tilde_path="~${theme_path#$HOME}"

    # Backup current config
    cp "$ROFI_CONFIG" "${ROFI_CONFIG}.bak"

    # Comment out existing @theme lines and add new one
    if grep -q '@theme' "$ROFI_CONFIG"; then
        # Comment out all @theme lines
        sed -i 's/^\(@theme.*\)/\/\/\1/g' "$ROFI_CONFIG"
    fi

    # Add new theme at the end
    echo "" >> "$ROFI_CONFIG"
    echo "/* Theme selected by rofi_theme_selector: $theme_name */" >> "$ROFI_CONFIG"
    echo "@theme \"$tilde_path\"" >> "$ROFI_CONFIG"

    # Send notification
    if command -v notify-send &>/dev/null; then
        notify-send -u low -i "${NOTIFY_ICON:-dialog-information}" \
            "Rofi Theme Applied" "$theme_name"
    fi

    echo "✓ Applied theme: $theme_name"
}

# Show theme selector with preview
select_theme() {
    local current_theme
    current_theme=$(get_current_theme)

    # Create theme list with current indicator
    local theme_list=""
    local i=0
    local selected_index=0

    for name in "${theme_names[@]}"; do
        local tilde_path="~${themes[$i]#$HOME}"

        if [[ "$current_theme" == "$tilde_path" ]]; then
            theme_list="${theme_list}✓ ${name}\n"
            selected_index=$i
        else
            theme_list="${theme_list}  ${name}\n"
        fi

        ((i++))
    done

    # Show rofi menu
    local current_name=$(basename "$current_theme" .rasi 2>/dev/null || echo "unknown")
    local message="Current: $current_name | <b>Enter</b> apply | <b>Alt+1-9,0</b> quick select (first 10)"

    local selection=$(echo -e "$theme_list" | rofi -dmenu \
        -format i \
        -selected-row "${selected_index}" \
        -p "Rofi Theme" \
        -mesg "$message" \
        -kb-custom-1 "Alt+1" \
        -kb-custom-2 "Alt+2" \
        -kb-custom-3 "Alt+3" \
        -kb-custom-4 "Alt+4" \
        -kb-custom-5 "Alt+5" \
        -kb-custom-6 "Alt+6" \
        -kb-custom-7 "Alt+7" \
        -kb-custom-8 "Alt+8" \
        -kb-custom-9 "Alt+9" \
        -kb-custom-10 "Alt+0" \
        -i)

    local ret=$?

    # Handle quick select (Alt+1-9,0 maps to exit codes 10-19)
    if [ $ret -eq 10 ]; then
        selection=0
    elif [ $ret -eq 11 ]; then
        selection=1
    elif [ $ret -eq 12 ]; then
        selection=2
    elif [ $ret -eq 13 ]; then
        selection=3
    elif [ $ret -eq 14 ]; then
        selection=4
    elif [ $ret -eq 15 ]; then
        selection=5
    elif [ $ret -eq 16 ]; then
        selection=6
    elif [ $ret -eq 17 ]; then
        selection=7
    elif [ $ret -eq 18 ]; then
        selection=8
    elif [ $ret -eq 19 ]; then
        selection=9
    fi

    # Exit on Escape or cancel
    if [ $ret -eq 1 ] || [ -z "$selection" ]; then
        return 1
    fi

    # Apply selected theme
    if [[ "$selection" =~ ^[0-9]+$ ]] && [ $selection -ge 0 ] && [ $selection -lt ${#themes[@]} ]; then
        apply_theme "${themes[$selection]}" "${theme_names[$selection]}"
        return 0
    fi

    return 1
}

# =============================================================================
# MAIN
# =============================================================================

find_themes

if [ ${#themes[@]} -eq 0 ]; then
    rofi -e "No custom themes found in $ROFI_THEMES_DIR"
    exit 1
fi

if select_theme; then
    exit 0
else
    exit 1
fi
