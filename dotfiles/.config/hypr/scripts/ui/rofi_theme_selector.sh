#!/usr/bin/env bash
# =============================================================================
# ROFI THEME SELECTOR (Live Preview)
# =============================================================================
# Selects and applies rofi themes with live preview
# Navigate: arrows | Preview: Enter | Accept: Alt+a | Cancel: Esc
# =============================================================================

ROFI_THEMES_DIR="$HOME/.config/rofi/themes"
ROFI_CONFIG="$HOME/.config/rofi/config.rasi"
ROFI_THEME_PICKER="$HOME/.config/rofi/config-rofi-theme.rasi"
NOTIFY_ICON="${HOME}/.config/hypr/scripts/lib/icons/rofi.png"

# --- Helper Functions ---

# Function to apply the selected rofi theme to the main config file
apply_rofi_theme_to_config() {
  local theme_path="$1"
  local theme_name="$2"

  # Convert to tilde path
  local tilde_path="~${theme_path#$HOME}"

  # Create a temporary file to safely edit the config
  local temp_rofi_config_file
  temp_rofi_config_file=$(mktemp)
  cp "$ROFI_CONFIG" "$temp_rofi_config_file"

  # Remove ALL old @theme lines and comments (both active and commented)
  # This prevents accumulation of duplicate theme entries
  sed -i -E '/^(\s*\/\*)?\s*Theme selected by rofi_theme_selector/d' "$temp_rofi_config_file"
  sed -i -E '/^(\s*)?@theme/d' "$temp_rofi_config_file"
  sed -i -E '/^(\s*)?\/\/@theme/d' "$temp_rofi_config_file"

  # Add the new @theme entry at the end of the file
  echo "" >> "$temp_rofi_config_file"
  echo "/* Theme selected by rofi_theme_selector: $theme_name */" >> "$temp_rofi_config_file"
  echo "@theme \"$tilde_path\"" >> "$temp_rofi_config_file"

  # Overwrite the original config file
  cp "$temp_rofi_config_file" "$ROFI_CONFIG"
  rm "$temp_rofi_config_file"

  return 0
}

# Send notification
notify_user() {
  if command -v notify-send &>/dev/null; then
    notify-send -u low -i "${NOTIFY_ICON:-dialog-information}" "$1" "$2"
  fi
}

# --- Main Script Execution ---

# Check for required directories and files
if [ ! -d "$ROFI_THEMES_DIR" ]; then
  notify_user "Error" "No Rofi themes directory found: $ROFI_THEMES_DIR"
  exit 1
fi

if [ ! -f "$ROFI_CONFIG" ]; then
  notify_user "Error" "Rofi config file not found: $ROFI_CONFIG"
  exit 1
fi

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

# Build available themes array
declare -a available_themes
declare -a available_theme_names

for entry in "${theme_files[@]}"; do
    IFS=':' read -r file name <<< "$entry"

    # Handle theme.rasi (in main rofi dir) vs custom*.rasi (in themes dir)
    full_path=""
    if [[ "$file" == "theme" ]]; then
        full_path="$HOME/.config/rofi/${file}.rasi"
    else
        full_path="$ROFI_THEMES_DIR/${file}.rasi"
    fi

    if [ -f "$full_path" ]; then
        available_themes+=("$full_path")
        available_theme_names+=("$name")
    fi
done

if [ ${#available_themes[@]} -eq 0 ]; then
  notify_user "Error" "No Rofi Themes found"
  exit 1
fi

# Backup the original config content
original_rofi_config_content_backup=$(cat "$ROFI_CONFIG")

# Find the currently active theme to set as the initial selection
current_selection_index=0
current_active_theme_path=$(grep -oP '^\s*@theme\s*"\K[^"]+' "$ROFI_CONFIG" | tail -n 1)

if [ -n "$current_active_theme_path" ]; then
  # Expand tilde to get actual path
  current_active_theme_path="${current_active_theme_path/#\~/$HOME}"

  for i in "${!available_themes[@]}"; do
    if [[ "${available_themes[$i]}" == "$current_active_theme_path" ]]; then
      current_selection_index=$i
      break
    fi
  done
fi

# Main preview loop
while true; do
  theme_to_preview_now="${available_theme_names[$current_selection_index]}"
  theme_path_to_preview="${available_themes[$current_selection_index]}"

  # Apply the theme for preview
  if ! apply_rofi_theme_to_config "$theme_path_to_preview" "$theme_to_preview_now"; then
    echo "$original_rofi_config_content_backup" >"$ROFI_CONFIG"
    notify_user "Preview Error" "Failed to apply $theme_to_preview_now. Reverted."
    exit 1
  fi

  # Prepare theme list for Rofi with current theme marked
  rofi_input_list=""
  for i in "${!available_theme_names[@]}"; do
    if [ "$i" -eq "$current_selection_index" ]; then
      rofi_input_list+="✓ ${available_theme_names[$i]}\n"
    else
      rofi_input_list+="  ${available_theme_names[$i]}\n"
    fi
  done
  rofi_input_list_trimmed="${rofi_input_list%\\n}"

  # Determine which config to use for the picker
  picker_config=""
  if [ -f "$ROFI_THEME_PICKER" ]; then
    picker_config="-config $ROFI_THEME_PICKER"
  fi

  # Launch Rofi and get user's choice (using picker config for consistent UI)
  chosen_index_from_rofi=$(echo -e "$rofi_input_list_trimmed" |
    rofi -dmenu -i \
      -format 'i' \
      -p "Theme" \
      -mesg "Navigate: <b>↑↓</b> | Preview: <b>Enter</b> | Accept: <b>Alt+a</b> | Cancel: <b>Esc</b>" \
      -selected-row "$current_selection_index" \
      -kb-custom-1 "Alt+a")

  rofi_exit_code=$?

  # Handle Rofi's exit code
  if [ $rofi_exit_code -eq 0 ]; then
    # Enter key - preview the selected theme
    if [[ "$chosen_index_from_rofi" =~ ^[0-9]+$ ]] && [ "$chosen_index_from_rofi" -lt "${#available_themes[@]}" ]; then
      current_selection_index="$chosen_index_from_rofi"
    fi
    # Loop continues with new selection
  elif [ $rofi_exit_code -eq 1 ]; then
    # Escape - cancel and revert to original theme
    notify_user "Rofi Theme" "Selection cancelled. Reverted to original theme."
    echo "$original_rofi_config_content_backup" >"$ROFI_CONFIG"
    exit 0
  elif [ $rofi_exit_code -eq 10 ]; then
    # Alt+a - accept and apply theme
    notify_user "Rofi Theme Applied" "$theme_to_preview_now"
    exit 0
  else
    # Error or unexpected exit code - revert to original
    notify_user "Rofi Error" "Unexpected exit (code: $rofi_exit_code). Reverted to original."
    echo "$original_rofi_config_content_backup" >"$ROFI_CONFIG"
    exit 1
  fi
done
