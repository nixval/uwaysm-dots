#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# PERFORMANCE MONITOR FOR WAYBAR
# -----------------------------------------------------------------------------
# Shows CPU, RAM, and temperature in a compact format
# Usage: Add to waybar custom.jsonc as a module
# -----------------------------------------------------------------------------

# Configuration
UPDATE_INTERVAL=2
TEMP_UNIT="C"  # C for Celsius, F for Fahrenheit

# Get CPU usage
get_cpu_usage() {
    # Get CPU usage from top (non-interactive)
    local cpu_usage=$(top -bn1 | grep "Cpu(s)" | sed "s/.*, *\([0-9.]*\)%* id.*/\1/" | awk '{print 100 - $1}')
    printf "%.0f" "$cpu_usage"
}

# Get RAM usage
get_ram_usage() {
    local ram_info=$(free -h | grep Mem)
    local total=$(echo $ram_info | awk '{print $2}')
    local used=$(echo $ram_info | awk '{print $3}')
    local percent=$(free | grep Mem | awk '{printf("%.0f"), $3/$2 * 100.0}')
    echo "$used/$total ($percent%)"
}

# Get temperature
get_temperature() {
    # Try different temperature sensors
    if command -v sensors >/dev/null 2>&1; then
        # Use lm-sensors
        local temp=$(sensors -j 2>/dev/null | jq -r '[][0].["Core 0"].["temp2_input"]? // [[][0].["Package id 0"].["temp1_input"]? // 0] | floor')
        if [ "$temp" != "0" ] && [ "$temp" != "null" ]; then
            echo "${temp}°C"
            return
        fi
    fi

    # Fallback: try reading from thermal zone
    if [ -d /sys/class/thermal/thermal_zone0 ]; then
        local temp=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null)
        if [ -n "$temp" ]; then
            temp=$((temp / 1000))
            echo "${temp}°C"
            return
        fi
    fi

    echo "N/A"
}

# Get CPU load average
get_load_avg() {
    local load=$(uptime | awk -F'load average:' '{print $2}' | awk '{print $1}')
    echo "$load"
}

# Get disk usage (for root partition)
get_disk_usage() {
    local disk_info=$(df -h / | tail -1)
    local used=$(echo $disk_info | awk '{print $3}')
    local total=$(echo $disk_info | awk '{print $2}')
    local percent=$(echo $disk_info | awk '{print $5}')
    echo "$used/$total ($percent)"
}

# Format output based on argument
case "$1" in
    cpu)
        echo " $(get_cpu_usage)%"
        ;;
    ram)
        echo " $(get_ram_usage)"
        ;;
    temp)
        echo "🌡️ $(get_temperature)"
        ;;
    load)
        echo " $(get_load_avg)"
        ;;
    disk)
        echo "💾 $(get_disk_usage)"
        ;;
    all)
        # Combined output
        echo " $(get_cpu_usage)%   $(get_ram_usage)  🌡️ $(get_temperature)"
        ;;
    json)
        # JSON output for Waybar with tooltip
        local cpu=$(get_cpu_usage)
        local ram=$(get_ram_usage)
        local temp=$(get_temperature)
        local load=$(get_load_avg)
        local disk=$(get_disk_usage)

        # Determine color based on CPU usage
        local class="normal"
        if [ "$cpu" -ge 80 ]; then
            class="critical"
        elif [ "$cpu" -ge 60 ]; then
            class="warning"
        fi

        jq -n \
            --arg text " $cpu%" \
            --arg tooltip "CPU: $cpu%\nRAM: $ram\nTemp: $temp\nLoad: $load\nDisk: $disk" \
            --arg class "$class" \
            '{text: $text, tooltip: $tooltip, class: $class}'
        ;;
    *)
        # Default: simple CPU output
        echo " $(get_cpu_usage)%"
        ;;
esac
