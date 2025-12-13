#!/usr/bin/env bash

# ==============================================================================
# WLOGOUT LAUNCHER
# ==============================================================================

# Check if running
if pgrep -x "wlogout" > /dev/null; then
    pkill wlogout
    exit 0
fi

# Launch with UWSM to ensure env vars
uwsm app -- wlogout --protocol layer-shell -b 5 -T 300 -B 300


# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
