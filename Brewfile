# Homebrew packages, installed by install.sh with `brew bundle`.
# Only for CLI tools that Fedora's repos don't have.
# homebrew-core formulae only: no `tap` lines, and nothing dnf provides.
# The one exception: Nerd Font casks from homebrew/cask (Homebrew's own tap),
# since Fedora doesn't package Nerd Fonts. They install to ~/.local/share/fonts.
# Check first: dnf repoquery --available <name>

# Used by the zsh config (config/zsh)
brew "starship"   # prompt (config/starship)
brew "yazi"       # file manager (`yy`)
brew "lf"         # file manager (`lf` function follows its last directory)
brew "worktrunk"  # git worktree helper (`wt`)

# Terminal
brew "herdr"      # agent multiplexer (theme in config/themes/monokai-charcoal-ember/herdr)

# Nerd Fonts: icons for eza --icons, starship and yazi
cask "font-jetbrains-mono-nerd-font"
cask "font-fira-code-nerd-font"

# Bitwarden's official CLI (bw), for load-tokens in config/zsh/bitwarden.zsh
brew "bitwarden-cli"

# Node.js toolchain manager (config/zsh/.zshenv adds ~/.volta/bin to PATH)
brew "volta"
