# ==============================================================================
#  Interactive Session Initialization
#  (Code here runs only when you open a terminal, not when scripts run)
# ==============================================================================
if status is-interactive

    # --- General Settings ---
    # Disable the default Fish greeting message
    set -g fish_greeting

    starship init fish | source
    # Add Bun to PATH
    # fish_add_path automatically handles duplicates
    # fish_add_path --path "$HOME/.cache/.bun/bin"
    fish_add_path --move ~/.local/bin

    # --- Tool Integrations ---
    
    # Mise (Version Manager)
    # Checks if mise is installed to prevent errors
    if type -q mise
        mise activate fish | source
    end

    # Zoxide (Smarter cd)
    # Replaces the standard 'cd' command with zoxide
    if type -q zoxide
        zoxide init fish --cmd cd | source
    end

    # FZF (Fuzzy Finder)
    # Sets up keybindings (Ctrl+T, Ctrl+R, etc.)
    if type -q fzf
        fzf --fish | source
    end

    # --- Aliases ---

    # Modern CLI replacements (requires eza, bat, ripgrep, fd)
    alias ls="eza --icons"
    alias ll="eza -l --icons --git -a"
    alias cat="bat"
    alias grep="rg"
    alias find="fd"

    # Nix/Home-Manager maintenance shortcuts
    # (Kept from your original config in case you still use Nix on this machine)
    alias hmswitch="nix run home-manager/master -- switch --flake ~/github/repo/nixval/valnix#nixval"
    alias nixnh="nh home switch ~/github/repo/nixval/valnix"
    # Reflector profiles
alias mindo="sudo reflector @/etc/xdg/reflector/reflector-indo-stable.conf"
alias masia="sudo reflector @/etc/xdg/reflector/reflector-asia-balance.conf"
alias mfast="sudo reflector @/etc/xdg/reflector/reflector-global-fast.conf"

# Debug helpers
alias mirror-top="sed -n '1,15p' /etc/pacman.d/mirrorlist"
alias mirror-info="reflector --list-countries | grep -i asia"


end

# ==============================================================================
#  Custom Functions
#  (These define commands available in both interactive and script mode)
# ==============================================================================

# Development wrapper: runs cargo with specific XDG paths
function ddev --description 'Run cargo with custom XDG config/state paths'
    env XDG_CONFIG_HOME="$PWD/.dev/config" \
        XDG_STATE_HOME="$PWD/.dev/state" \
        cargo run -- $argv
end

