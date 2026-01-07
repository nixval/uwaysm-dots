#!/usr/bin/env bash

# 1. Check for running instances
if pgrep -x "rofi" > /dev/null; then
    pkill rofi
    exit 0
fi

CONFIG_DIR="$HOME/.config/hypr/"

SEARCH_FILES=(
    # Feel free to rid off something you didn't use
    "$CONFIG_DIR/configs/keybinds.conf"
    "$CONFIG_DIR/extra/plugins.conf"
    "$CONFIG_DIR/extra/keybinds.conf"
    "$CONFIG_DIR/extra/dms.conf"
    "$CONFIG_DIR/extra/noctalia.conf" 
    # "$CONFIG_DIR/quickshell.conf" 
)

# ==============================================================================
# FILE VALIDATION
# ==============================================================================
VALID_FILES=()
for file in "${SEARCH_FILES[@]}"; do
    if [ -f "$file" ]; then
        VALID_FILES+=("$file")
    fi
done

if [ ${#VALID_FILES[@]} -eq 0 ]; then
    notify-send -u critical "Keybinds Error" "No config files found!"
    exit 1
fi

# ==============================================================================
# PARSE LOGIC (AWK)
# ==============================================================================
# We pass "${VALID_FILES[@]}" to awk, which natively handles multiple files sequentially.

awk '
    BEGIN {
        FS = ","
    }

    # Regex: Matches start of line, optional space, "bind" OR "bindd", then optional space, then "="
    /^[[:space:]]*bindd?[[:space:]]*=/ {
        
        # 1. Clean up and setup variables
        line = $0
        desc = ""
        is_bindd = 0

        # Check if it is "bindd"
        if (line ~ /^[[:space:]]*bindd/) {
            is_bindd = 1
        }

        # 2. Extract Description from Comment (#)
        if (match(line, /#/)) {
            comment_desc = substr(line, RSTART+1)
            gsub(/^[ \t]+|[ \t]+$/, "", comment_desc)
            line = substr(line, 1, RSTART-1) 
        }

        # 3. Clean and Split fields
        gsub(/^[ \t]+|[ \t]+$/, "", line)
        n = split(line, fields, ",")

        # Field 1 cleanup
        gsub(/^bindd?[[:space:]]*=[[:space:]]*/, "", fields[1])
        
        mods = fields[1]
        key = fields[2]
        
        # 4. Handle "bind" vs "bindd" structure
        if (is_bindd == 1) {
            raw_desc = fields[3]
            dispatcher = fields[4]
            arg = ""
            for (i = 5; i <= n; i++) arg = (arg ? arg "," : "") fields[i]
            desc = raw_desc
        } else {
            dispatcher = fields[3]
            arg = ""
            for (i = 4; i <= n; i++) arg = (arg ? arg "," : "") fields[i]
            
            if (comment_desc != "") {
                desc = comment_desc
            }
        }

        # 5. Clean whitespaces
        gsub(/^[ \t]+|[ \t]+$/, "", mods)
        gsub(/^[ \t]+|[ \t]+$/, "", key)
        gsub(/^[ \t]+|[ \t]+$/, "", desc)
        gsub(/^[ \t]+|[ \t]+$/, "", dispatcher)
        gsub(/^[ \t]+|[ \t]+$/, "", arg)

        # 6. Fallback Description
        if (desc == "") {
            if (arg != "") desc = arg
            else desc = dispatcher
            
            gsub(/exec/, "", desc)
            gsub(/^\$scripts\//, "", desc)
            gsub(/uwsm app -- /, "", desc) 
        }

        # 7. Format Modifiers
        gsub(/\$mainMod/, "SUPER", mods)
        gsub(/SUPER/, "SUPER +", mods)
        gsub(/SHIFT/, "SHIFT +", mods)
        gsub(/CTRL/, "CTRL +", mods)
        gsub(/ALT/, "ALT +", mods)

        # 8. Print Formatted String
        if (mods != "" && key != "") {
            printf "<b>%-15s %-10s</b> %s\n", mods, key, desc
        }
    }
' "${VALID_FILES[@]}" | \
rofi -dmenu \
    -p "Keybinds" \
    -markup-rows \
    -theme-str '
        window { 
            width: 1300px; 
        } 
        listview { 
            columns: 2; 
            spacing: 20px; 
            lines: 15;
        } 
        element { 
            orientation: horizontal; 
            children: [ element-text ]; 
        } 
        element-text { 
            vertical-align: 0.5; 
        }
    ' \
    -i


# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
