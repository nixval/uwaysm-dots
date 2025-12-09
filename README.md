# uwaysm-dots 🍙

My personal, opinionated Hyprland configuration managed using **UWSM** (Universal Wayland Session Manager).

It moves away from the traditional "wrapper script" chaos and embraces **Systemd** for managing desktop services (Waybar, SwayNC, Hypridle), keeping the compositor clean and the session robust.

> **Note:** This setup is optimized for **Arch Linux** using `declarch` for package management.

-----

## ⚠️ The "Must Reads" (Before You Paste Commands)

1.  **UWSM is King:** This config relies heavily on `uwsm`. Without it, Hyprland won't start correctly, and environment variables won't be set.
2.  **Systemd Architecture:** We don't use `exec-once = waybar`. We use `exec-once = systemctl --user start waybar.service`.
3.  **CLI Tools:** This repo focuses purely on the **Desktop Environment**. For my Neovim, Tmux, and Shell (Fish/Zsh) configurations, check out **[Valnix](https://github.com/nixval/valnix.git)** (currently Nix-based to minimize dependency hell).
-----

## 💾 Installation Guide

### 1\. Backup Your Stuff

Don't be a hero. Backup your existing configs first.

```bash
mkdir -p ~/dotfiles_backup
mv ~/.config/hypr ~/dotfiles_backup/
mv ~/.config/waybar ~/dotfiles_backup/
mv ~/.config/swaync ~/dotfiles_backup/
mv ~/.config/uwsm ~/dotfiles_backup/
```

### 2\. Clone & Stow

Clone the repo first and link the files via `ln -sf` or (`stow`) **before** installing packages. This ensures that when you install tools, the configs are already in place.

```bash
# Clone the repo
git clone https://github.com/nixval/uwaysm-dots.git
cd uwaysm-dots

# Link configs to your $HOME
# (Make sure you have GNU Stow installed: sudo pacman -S stow)
stow --target=$HOME modules
```
### 3\. Install Core Dependencies (Arch/Declarch)

I use `declarch` to manage packages declaratively.

```bash
# 1. Install AUR helper (if you haven't) & declarch wrapper
paru -S declarch uwsm

# 2. Sync packages (This reads ~/.config/declarch/ and installs everything)
declarch sync
```

> **Not on Arch?**
> You can check the list of packages you need here:
>
> ```bash
> cat ~/.config/declarch/modules/hyprland.kdl
> ```
>
> Install the equivalents for your distro manually.

then activate some scripts in that dotfiles 

```bash
chmod +x ~/.config/hypr/scripts/*.sh
```
Add your groups of wallpapers to this folder
~/Pictures/wallpapers/
```bash
cp -r your/bunch/of/wallpaper/folder ~/Pictures/wallpapers

# try press SUPER + W, if it there, it's done
```
-----

## Installer
I didnt maintain this regularly, so manual way is safe for you. But you can try this with the risk

```bash
# Clone the repo
git clone https://github.com/nixval/uwaysm-dots.git
cd uwaysm-dots

# Link configs to your $HOME
# (Make sure you have GNU Stow installed: sudo pacman -S stow)
chmod +x ./install.sh 
./install.sh
```

-----

## 🧩 Plugins Setup (Hyprpm)

We use `hyprpm` to manage plugins. This config comes pre-configured for **Hyprexpo** (Overview), **Hyprscrolling** (Niri-style), and **Hy3** (i3-style).

Run these commands one by one to set them up:

```bash
# 1. Update headers
hyprpm update

# 2. Install Official Plugins (Expo & Scrolling)
hyprpm add https://github.com/hyprwm/hyprland-plugins
hyprpm enable hyprexpo
hyprpm enable hyprscrolling

# 3. Install Hy3 (Optional, if you want i3 layout)
hyprpm add https://github.com/outfoxxed/hy3
hyprpm enable hy3

# 4. Load them up!
hyprpm reload

# 5. Test it out
# SUPER + SHIFT + CTRL + N for dwindle and scrolling toggle
# SUPER + SHIFT + CTRL + N for dwindle and hy3 toggle
```

> **Note:** The config in `execs.conf` tries to run `hyprpm reload -n` on startup. If you haven't installed plugins yet, it might show an error notification, but Hyprland will still run fine.

-----

## ⚙️ Important Configuration Tweaks

Since we use **UWSM**, we need to tell Systemd how to handle `waybar` correctly (specifically for reloading without killing the process).

**Run this command:**

```bash
systemctl --user edit waybar.service
```

**Paste this content:**

```ini
[Service]
# Clear old exec command
ExecStart=
# Use UWSM wrapper to inherit environment
ExecStart=/usr/bin/uwsm app -- /usr/bin/waybar
# Allow hot-reload via signal (Reduces blinking)
ExecReload=/usr/bin/pkill -SIGUSR2 -x waybar
# Auto-restart if it crashes
Restart=on-failure
RestartSec=1
```

-----

## 🚀 Launching Hyprland

### Option A: Display Manager (Recommended)

If you use **Ly**, **SDDM**, or **GDM**:
Select the session named **`Hyprland (uwsm-managed)`**.
*Do NOT select just "Hyprland".*

### Option B: Manual (TTY)

Add this to your shell profile (`.bash_profile` or `.config/fish/config.fish`) to auto-start UWSM on login:

```bash
if uwsm check may-start && uwsm select; then
    exec uwsm start default
fi
```

-----

## ⌨️ Quick Usage

  * **Keybinds Hint:** `SUPER + SHIFT + /` (Searchable list of all binds via Rofi).
  * **Theme/Wallpaper:** `SUPER + W` (Select wallpaper, generate colors, reload system).
  * **Visual Toggles:**
      * `SUPER + ALT + A` : Toggle Animations.
      * `SUPER + ALT + B` : Toggle Blur.
      * `SUPER + ALT + D` : Toggle Layout (Dwindle ↔ Scrolling / Hy3).
  * **System Reload:** `SUPER + ALT + R` (Reloads Waybar, SwayNC, and Hyprland config).

## SPECIAL THANKS
[Vladimir-csp](https://github.com/Vladimir-csp/uwsm) for the session manager you build (UWSM)
[JaKooLit](https://github.com/JaKooLit) for my inspiration making some scripts, pictures and waybar style
And ofc to Hyprland, matugen, kitty, rofi, waybar devs I can't mention one by one
Also special thanks to me to make this beautiful tools [declarch](https://github.com/nixval/declarch.git) to manage arch packages, hehe

Feel Free to modified

MIT Licence
