#!/usr/bin/env bash

# 1. Check for running instances
# Stops the script if it's already running to prevent overlap
if pgrep -x "rofi" > /dev/null; then
    pkill rofi
    exit 0
fi

# 2. Configuration Variables
KEYBINDS_FILE="$HOME/.config/hypr/configs/keybinds.conf"

# 3. Parse Logic
# We filter strictly for 'bind =' and 'bindd =' to ignore 'bindel', 'bindl', etc.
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

        # Check if it is "bindd" (which has description inside the config syntax)
        if (line ~ /^[[:space:]]*bindd/) {
            is_bindd = 1
        }

        # 2. Extract Description from Comment (#) if present (Priority for normal bind)
        if (match(line, /#/)) {
            comment_desc = substr(line, RSTART+1)
            gsub(/^[ \t]+|[ \t]+$/, "", comment_desc)
            line = substr(line, 1, RSTART-1) # Remove comment from parsing line
        }

        # 3. Clean and Split fields
        gsub(/^[ \t]+|[ \t]+$/, "", line)
        n = split(line, fields, ",")

        # Field 1 cleanup: "bind = SUPER" -> "SUPER"
        gsub(/^bindd?[[:space:]]*=[[:space:]]*/, "", fields[1])
        
        mods = fields[1]
        key = fields[2]
        
        # 4. Handle "bind" vs "bindd" structure
        if (is_bindd == 1) {
            # bindd = MOD, KEY, DESC, DISPATCHER, ARG
            raw_desc = fields[3]
            dispatcher = fields[4]
            # Reconstruct ARG (fields 5 onwards)
            arg = ""
            for (i = 5; i <= n; i++) arg = (arg ? arg "," : "") fields[i]
            
            # Use the internal description
            desc = raw_desc
        } else {
            # bind = MOD, KEY, DISPATCHER, ARG
            dispatcher = fields[3]
            # Reconstruct ARG (fields 4 onwards)
            arg = ""
            for (i = 4; i <= n; i++) arg = (arg ? arg "," : "") fields[i]
            
            # Use comment description if available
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

        # 6. Fallback Description (if empty)
        if (desc == "") {
            if (arg != "") desc = arg
            else desc = dispatcher
            
            # Aesthetic cleanups for fallback text
            gsub(/exec/, "", desc)
            gsub(/^\$scripts\//, "", desc)
            gsub(/uwsm app -- /, "", desc) 
        }

        # 7. Format Modifiers (Beautify)
        gsub(/\$mainMod/, "SUPER", mods)
        gsub(/SUPER/, "SUPER +", mods)
        gsub(/SHIFT/, "SHIFT +", mods)
        gsub(/CTRL/, "CTRL +", mods)
        gsub(/ALT/, "ALT +", mods)

        # 8. Print Formatted String
        # Using HTML tags for Rofi markup
        # Format: Bold Keybinds | Grey Description
        if (mods != "" && key != "") {
            printf "<b>%-15s %-10s</b> %s\n", mods, key, desc
        }
    }
' "$KEYBINDS_FILE" | \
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
