#!/usr/bin/env bash
# =============================================================================
# Smart App Launcher with Categories
# =============================================================================

# Define categories
declare -A categories
categories[terminal]="kitty alacritty wezterm"
categories[internet]="firefox chrome brave discord telegram"
categories[files]="thunar nautilus dolphin pcmanfm"
categories[media]="spotify vlc mpv obs"
categories[office]="libreoffice evince onlyoffice"
categories[dev]="code vim nvim emacs"
categories[graphics]="gimp inkscape blender krita"
categories[system]="btop htop neofetch"
categories[other]="rofi wlogout"

# Show category selector
show_categories() {
    echo "terminal
internet
files
media
office
dev
graphics
system
other"
}

show_apps() {
    local cat=$1
    for app in ${categories[$cat]}; do
        if command -v "$app" >/dev/null 2>&1 || which "$app" >/dev/null 2>&1; then
            echo "$app"
        fi
    done
}

# Main launcher
CATEGORY=$(show_categories | rofi -dmenu -p "Category")

if [ -n "$CATEGORY" ]; then
    APP=$(show_apps "$CATEGORY" | rofi -dmenu -p "App")
    if [ -n "$APP" ]; then
        uwsm app -- "$APP" &
    fi
fi
