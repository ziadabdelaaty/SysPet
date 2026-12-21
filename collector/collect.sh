#!/usr/bin/env bash

# SysPet - Senses Collector

LOG_FILE="${LOG_FILE:-collector/metrics.csv}"   # run.sh and Docker choose another place

# Create log folder if it does not exist
mkdir -p "$(dirname "$LOG_FILE")"

# Create CSV header if file is new
if [ ! -f "$LOG_FILE" ]; then
    echo "timestamp,cpu_percent,mem_used_percent,disk_used_percent,network_rx_bytes,network_tx_bytes,temperature_c,load_1m" > "$LOG_FILE"
fi

# Read CPU information
read_cpu() {
    awk '/^cpu / {
        total = 0
        for (i = 2; i <= 8; i++) total += $i
        idle = $5
        print total, idle
    }' /proc/stat
}

# Read Network information
read_network() {
    awk -F'[: ]+' '
    NR > 2 && $2 != "lo" {
        rx += $3
        tx += $11
    }
    END { print rx+0, tx+0 }
    ' /proc/net/dev
}

# Read Temperature
read_temperature() {
    temp=""

    for file in /sys/class/thermal/thermal_zone*/temp; do
        if [ -r "$file" ]; then
            value=$(cat "$file")
            if [[ "$value" =~ ^[0-9]+$ ]] && [ "$value" -gt 0 ]; then
                temp=$(awk -v t="$value" 'BEGIN {printf "%.1f", t/1000}')
                break
            fi
        fi
    done

    if [ -z "$temp" ]; then
        temp="NA"
    fi

    echo "$temp"
}

echo "SysPet Collector Started!"
echo "Logging data into $LOG_FILE"
echo "Press CTRL+C to stop."

# Get initial CPU readings
read -r previous_total previous_idle <<< "$(read_cpu)"

while true; do

    # Wait 1 second for CPU calculation
    sleep 1

    # Timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    # CPU usage
    read -r current_total current_idle <<< "$(read_cpu)"

    total_diff=$((current_total - previous_total))
    idle_diff=$((current_idle - previous_idle))

    if [ "$total_diff" -gt 0 ]; then
        cpu_usage=$(awk -v t="$total_diff" -v i="$idle_diff" \
            'BEGIN {printf "%.2f", (t-i)*100/t}')
    else
        cpu_usage="0.00"
    fi

    previous_total=$current_total
    previous_idle=$current_idle

    # Memory usage
    read -r mem_total mem_available <<< "$(awk '
        /^MemTotal:/ {total=$2}
        /^MemAvailable:/ {available=$2}
        END {print total, available}
    ' /proc/meminfo)"

    mem_usage=$(awk -v t="$mem_total" -v a="$mem_available" \
        'BEGIN {if(t>0) printf "%.2f", (t-a)*100/t; else print "0.00"}')

    # Disk usage
    disk_usage=$(df -P / | awk 'NR==2 {gsub("%","",$5); print $5}')

    # Network
    read -r rx_bytes tx_bytes <<< "$(read_network)"

    # Temperature
    temperature=$(read_temperature)

    # System Load
    load_average=$(awk '{print $1}' /proc/loadavg)

    # Save everything into CSV
    echo "$timestamp,$cpu_usage,$mem_usage,$disk_usage,$rx_bytes,$tx_bytes,$temperature,$load_average" >> "$LOG_FILE"

    # Display current readings
    echo "[$timestamp] CPU: $cpu_usage% | RAM: $mem_usage% | Disk: $disk_usage% | Load: $load_average"

done