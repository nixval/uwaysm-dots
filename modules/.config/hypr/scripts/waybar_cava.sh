#!/bin/bash

# Define the visual characters for the bars (levels 0 to 7)
# Ensure your font supports these Unicode block characters
bar=" ▂▃▄▅▆▇█"
dict="s/;//g;"

# Calculate the length of the bar string
bar_length=${#bar}

# Create a sed dictionary to replace numbers with visual bars
for ((i = 0; i < bar_length; i++)); do
    dict+="s/$i/${bar:$i:1}/g;"
done

# Create a temporary cava config specifically for Waybar
config_file="/tmp/waybar_cava_config"
cat >"$config_file" <<EOF
[general]
framerate = 60
bars = 12

[input]
# Using pipewire is recommended for Hyprland/Arch
method = pipewire
source = auto

[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 7
EOF

# Kill any existing cava instance using this specific config to prevent duplicates
pkill -f "cava -p $config_file"

# Run cava with the temp config and pipe output through sed to translate numbers to bars
# -u is crucial for unbuffered output (real-time updates)
cava -p "$config_file" | sed -u "$dict"
