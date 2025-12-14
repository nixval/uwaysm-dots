#!/bin/bash

bar=" ▂▃▄▅▆▇█"
dict="s/;//g;"
bar_length=${#bar}

for ((i = 0; i < bar_length; i++)); do
    dict+="s/$i/${bar:$i:1}/g;"
done

config_file="/tmp/waybar_cava_config"
cat >"$config_file" <<EOF
[general]
framerate = 60
bars = 12
[input]
method = pipewire
source = auto
[output]
method = raw
raw_target = /dev/stdout
data_format = ascii
ascii_max_range = 7
EOF

cleanup() {
    pkill -f "cava -p $config_file"
    exit 0
}
trap cleanup SIGINT SIGTERM EXIT

# --- SERVICE LOOP 
while true; do
    
    if playerctl status --player=spotify,%any 2>/dev/null | grep -q "Playing"; then
        cooldown=0
        pkill -f "cava -p $config_file"
        cava -p "$config_file" | sed -u "$dict" | while IFS= read -r line; do
            echo "$line"
            ((tick++))
            if ((tick > 60)); then
                if ! playerctl status --player=spotify,%any 2>/dev/null | grep -q "Playing"; then
                    ((cooldown++))
                    if ((cooldown >= 5)); then
                        pkill -f "cava -p $config_file"
                        break
                    fi
                else
                    cooldown=0
                fi
                tick=0
            fi
        done
    
    else
        echo ""
        sleep 1
    fi
done
