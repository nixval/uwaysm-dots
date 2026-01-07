#!/usr/bin/env bash

# ==============================================================================
# SYSTEM MONITOR LAUNCHER
# ==============================================================================
# Context: Launches CLI tools inside Kitty with specific titles for WindowRules.

TERMINAL="kitty"
ARG="$1"

case "$ARG" in
    --btop)
        # Class/Title is important for Hyprland Window Rules (float/center)
        uwsm app -- $TERMINAL --class "btop" --title "btop" -e btop
        ;;
    --nvtop)
        uwsm app -- $TERMINAL --class "nvtop" --title "nvtop" -e nvtop
        ;;
    --files)
        # Opens file manager (Thunar/Yazi/etc)
        uwsm app -- thunar
        ;;
    --term)
        uwsm app -- $TERMINAL
        ;;
    *)
        echo "Usage: $0 {--btop|--nvtop|--files|--term}"
        exit 1
        ;;
esac


# =========================================
# -----------------UWAYSM------------------
# by @nixval-------------------------------
# https://github.com/nixval/uwaysm-dots.git
# =========================================
