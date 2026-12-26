# ~/.config/zsh/.zshenv

# ---------- XDG base directories ----------
# Centralizes config/cache/data locations
export XDG_CONFIG_HOME="$HOME/.config"
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_DATA_HOME="$HOME/.local/share"
export XDG_STATE_HOME="$HOME/.local/state"

# zsh writes history to $XDG_STATE_HOME/zsh and its completion cache to $XDG_CACHE_HOME/zsh
[[ -d "$XDG_STATE_HOME/zsh" && -d "$XDG_CACHE_HOME/zsh" ]] || mkdir -p "$XDG_STATE_HOME/zsh" "$XDG_CACHE_HOME/zsh"

# ---------- Editor ----------
# Default editor used by git, crontab, etc.
export EDITOR="nvim"
export VISUAL="nvim"

# ---------- Pager ----------
if command -v bat >/dev/null 2>&1; then
  export MANPAGER="bat -l man -p"
fi

# ---------- Starship ----------
# Keep starship's config in its own XDG folder (with its reference themes) instead of ~/.config/starship.toml
[[ -r "$XDG_CONFIG_HOME/starship/starship.toml" ]] && export STARSHIP_CONFIG="$XDG_CONFIG_HOME/starship/starship.toml"

# ---------- lazygit theme ----------
# Layer Monokai Charcoal Ember over lazygit's own config.yml (needs config/lazygit and config/themes linked)
_lg_theme="$XDG_CONFIG_HOME/themes/monokai-charcoal-ember/lazygit/monokai_charcoal_ember.yml"
if [[ -r "$XDG_CONFIG_HOME/lazygit/config.yml" && -r "$_lg_theme" ]]; then
  export LG_CONFIG_FILE="$XDG_CONFIG_HOME/lazygit/config.yml,$_lg_theme"
fi
unset _lg_theme

# ---------- SSH ----------
# Bitwarden desktop's SSH agent. Also reaches GUI apps: SDDM starts the session
# through a zsh login shell, so Sway and the systemd user manager inherit it.
# The Flathub build (installed system-wide by install.sh) keeps its socket inside
# its sandbox folder. Until Bitwarden is installed, SSH_AUTH_SOCK is left as the
# session set it.
if [[ -d /var/lib/flatpak/app/com.bitwarden.desktop || -d "$HOME/.local/share/flatpak/app/com.bitwarden.desktop" ]]; then
  export SSH_AUTH_SOCK="$HOME/.var/app/com.bitwarden.desktop/data/.bitwarden-ssh-agent.sock"
elif command -v bitwarden >/dev/null 2>&1; then
  export SSH_AUTH_SOCK="$HOME/.bitwarden-ssh-agent.sock"
fi

# ---------- GPG ----------
#export GPG_TTY=$(tty)

# ---------- PATH ----------
# Volta (Node.js toolchain manager, installed with Homebrew)
export VOLTA_HOME="$HOME/.volta"

# Personal binaries/scripts, then Volta's shims
export PATH="$HOME/.local/bin:$PATH"
export PATH="$VOLTA_HOME/bin:$PATH"
