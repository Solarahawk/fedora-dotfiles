#!/usr/bin/env bash
# Reapply these dotfiles on a Fedora Sway Spin install.
#   ./install.sh              install packages (dnf, Flathub, Homebrew), set zsh as login shell, back up conflicting files, link everything
#   ./install.sh --link-only  only back up conflicting files and link (no packages or chsh)
#   ./install.sh --dry-run    show what would be backed up and linked, change nothing
# DOTFILES_TARGET overrides the home directory to link into (default: $HOME), e.g. for testing.
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET="${DOTFILES_TARGET:-$HOME}"
MODE="${1:-full}"

# Two stow roots, as "folder-in-repo:target-under-home":
#   config/  each app folder is that app's ~/.config/<app> folder
#   home/    the few files that live outside ~/.config, laid out like ~
ROOTS=("config:.config" "home:")

# Folders (relative to home) that must stay real directories, never links into the repo:
#   .config                    holds many other apps' folders
#   .ssh                       private (700) and holds known_hosts
#   .local/share/applications  apps write their own launchers here
#   .local/bin                 other tools (pipx, uv, etc.) install their commands here
KEEP_REAL=(.config .ssh .local .local/bin .local/share .local/share/applications)

# Files outside the stow roots that would override a linked config, so they're
# backed up too:
#   .gitconfig  git reads it after ~/.config/git/config and `git config --global` writes to it
STRAY=(.gitconfig)

# Path under home for a path inside a root ("" means home itself)
target_rel() { local sub="$1" rel="$2"; echo "${sub:+$sub/}$rel"; }

# Lines of a package list, without comments and blank lines
read_list() { sed -e 's/#.*//' -e 's/[[:space:]]*$//' -e '/^[[:space:]]*$/d' "$1"; }

# Move files that would block stow (real files where the repo wants a link) into
# a timestamped backup folder, keeping their paths. Then remove directories left
# empty, so stow can link whole folders (apps that rewrite their config by
# replacing the file, then still write into the repo).
backup_conflicts() {
  local dry="${1:-}" backup root pkg sub rel trel src tgt moved=0
  backup="$TARGET/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

  # Back up one file or link at ~/$1
  _backup_one() {
    local trel="$1"
    if [[ -n "$dry" ]]; then
      echo "    would back up: ~/${trel}"
    else
      mkdir -p "$backup/$(dirname "$trel")"
      mv "$TARGET/$trel" "$backup/$trel"
      echo "    backed up: ~/${trel}"
    fi
    moved=1
  }

  for root in "${ROOTS[@]}"; do
    pkg="${root%%:*}" sub="${root#*:}"
    while IFS= read -r -d '' rel; do
      rel="${rel#./}"
      trel="$(target_rel "$sub" "$rel")"
      src="$DOTFILES/$pkg/$rel"
      tgt="$TARGET/$trel"
      [[ -e "$tgt" || -L "$tgt" ]] || continue
      # Already linked into this repo (directly or through a linked parent folder)
      [[ "$(readlink -f "$tgt")" == "$(readlink -f "$src")" ]] && continue
      _backup_one "$trel"
    done < <(cd "$DOTFILES/$pkg" && find . \( -type f -o -type l \) -print0)

    # Remove folders the backup left empty, deepest first. Only folders that also
    # exist in the repo are touched, and never the ones in KEEP_REAL.
    [[ -z "$dry" ]] || continue
    while IFS= read -r rel; do
      trel="$(target_rel "$sub" "${rel#./}")"
      [[ " ${KEEP_REAL[*]} " == *" $trel "* ]] && continue
      [[ -d "$TARGET/$trel" && ! -L "$TARGET/$trel" ]] || continue
      rmdir "$TARGET/$trel" 2>/dev/null || true
    done < <(cd "$DOTFILES/$pkg" && find . -mindepth 1 -type d | awk '{ print gsub("/", "/"), $0 }' | sort -rn | cut -d' ' -f2-)
  done

  for rel in "${STRAY[@]}"; do
    [[ -e "$TARGET/$rel" || -L "$TARGET/$rel" ]] && _backup_one "$rel"
  done

  if (( moved )) && [[ -z "$dry" ]]; then
    echo "    originals saved in $backup"
  fi
  return 0
}

# Add GitHub's ed25519 host key to known_hosts, but only if its fingerprint matches
# the one GitHub publishes (docs.github.com: "GitHub's SSH key fingerprints").
GITHUB_ED25519_FP="SHA256:+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU"
add_github_host_key() {
  local kh="$TARGET/.ssh/known_hosts" key fp
  if [[ -f "$kh" ]] && ssh-keygen -F github.com -f "$kh" >/dev/null 2>&1; then
    echo "    already in known_hosts"
    return 0
  fi
  key="$(ssh-keyscan -t ed25519 github.com 2>/dev/null)"
  fp="$(ssh-keygen -lf - <<<"$key" 2>/dev/null | awk '{print $2}')"
  if [[ -n "$key" && "$fp" == "$GITHUB_ED25519_FP" ]]; then
    echo "$key" >>"$kh" && chmod 600 "$kh"
    echo "    added (fingerprint $fp verified)"
  else
    echo "    WARNING: GitHub's host key fingerprint didn't match (got: ${fp:-none}); not added" >&2
  fi
}

# Run stow for every root; extra arguments (e.g. --no) are passed through
stow_roots() {
  local root
  for root in "${ROOTS[@]}"; do
    stow --dir "$DOTFILES" --target "$TARGET/${root#*:}" --verbose=1 "$@" "${root%%:*}"
  done
}

link_dotfiles() {
  echo "==> Backing up files that would block stow"
  backup_conflicts
  # Create the KEEP_REAL folders so stow links the entries inside them, not the folders
  local dir
  for dir in "${KEEP_REAL[@]}"; do mkdir -p "$TARGET/$dir"; done
  chmod 700 "$TARGET/.ssh"
  # ~/.ssh links into the repo, so the repo copies need ssh's modes. git only
  # stores the executable bit, so a clone leaves them at 644: the folder and
  # config become private to you, public keys stay 644 (as ssh-keygen writes them).
  chmod 700 "$DOTFILES/home/.ssh"
  find "$DOTFILES/home/.ssh" -type f ! -name '*.pub' -exec chmod 600 {} +
  find "$DOTFILES/home/.ssh" -type f -name '*.pub' -exec chmod 644 {} +
  echo "==> Linking dotfiles"
  stow_roots
}

case "$MODE" in
  --dry-run)
    echo "==> Files that would be backed up"
    backup_conflicts dry
    echo "==> Links stow would create now (files listed above are linked after their backup)"
    if ! command -v stow >/dev/null; then
      echo "    (stow isn't installed yet, so links can't be previewed; a full ./install.sh installs it)"
      exit 0
    fi
    { stow_roots --no 2>&1 || true; } \
      | grep -E '^(LINK|UNLINK|MKDIR)' | sed 's/^/    /' || echo "    (nothing new to link)"
    exit 0
    ;;
  --link-only)
    command -v stow >/dev/null || { echo "stow isn't installed: sudo dnf install stow" >&2; exit 1; }
    link_dotfiles
    exit 0
    ;;
  full) ;;
  *)
    echo "usage: $0 [--dry-run|--link-only]" >&2
    exit 2
    ;;
esac

echo "==> Adding vendor RPM repos"
# A vendor's own signed repo (gpgcheck=1) for an app Fedora doesn't package;
# dnf keeps it updated with the rest of the system. dnf asks to import each
# repo's signing key the first time it installs from it.
vendor_repos=(
  https://brave-browser-rpm-release.s3.brave.com/brave-browser.repo # Brave
)
for url in "${vendor_repos[@]}"; do
  if [[ ! -e "/etc/yum.repos.d/$(basename "$url")" ]]; then
    sudo dnf config-manager addrepo --from-repofile="$url"
  fi
done

echo "==> Installing dnf packages"
mapfile -t pkgs < <(read_list "$DOTFILES/packages.txt")
sudo dnf install "${pkgs[@]}"

echo "==> Adding Flathub (verified apps only)"
# The Sway Spin only has Fedora's own Flatpak remote. --subset=verified hides
# Flathub apps that aren't published by their developers.
sudo flatpak remote-add --if-not-exists --subset=verified flathub https://dl.flathub.org/repo/flathub.flatpakrepo
mapfile -t apps < <(read_list "$DOTFILES/flatpaks.txt")
if (( ${#apps[@]} )); then
  sudo flatpak install --system -y flathub "${apps[@]}"
else
  echo "    no apps listed in flatpaks.txt"
fi

echo "==> Setting Brave as the default browser"
# Writes ~/.config/mimeapps.list, which apps rewrite and so isn't tracked here.
if rpm -q brave-browser >/dev/null 2>&1; then
  xdg-settings set default-web-browser brave-browser.desktop
fi

echo "==> Setting zsh as login shell"
if [[ "$(getent passwd "$USER" | cut -d: -f7)" != */zsh ]]; then
  chsh -s /usr/bin/zsh "$USER"
fi

echo "==> Creating XDG state/cache dirs used by zsh"
mkdir -p "${XDG_STATE_HOME:-$HOME/.local/state}/zsh" "${XDG_CACHE_HOME:-$HOME/.cache}/zsh"

link_dotfiles

echo "==> Trusting GitHub's SSH host key"
add_github_host_key

echo "==> Installing Homebrew"
BREW=/home/linuxbrew/.linuxbrew/bin/brew
if [[ -x "$BREW" ]]; then
  echo "    already installed"
else
  # Official installer into the default prefix (Homebrew Tier 1 requirement).
  # NONINTERACTIVE skips its "press Enter" prompt; it still asks for sudo to create /home/linuxbrew.
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  # Its "Next steps" PATH advice is not needed: config/zsh/.zshrc loads Homebrew, last in PATH.
fi

echo "==> Installing Homebrew packages"
"$BREW" bundle --file "$DOTFILES/Brewfile"
# Let fontconfig find the Nerd Fonts the casks put in ~/.local/share/fonts
fc-cache -f "$HOME/.local/share/fonts" >/dev/null

echo "==> Installing the Herdr desktop app"
# An exception to the package sources (README, Package sources): Herdr ships its
# Linux app only through its own installer. It installs the app into
# ~/.local/share/herdr-app, herdr-app and herdr-core (hc) into ~/.local/bin, and
# a launcher entry, checking each download's checksum. The app updates itself
# and herdr-core after that, so the installer only runs when the app is missing.
if [[ -x "${XDG_DATA_HOME:-$HOME/.local/share}/herdr-app/herdr-app" ]]; then
  echo "    already installed (it updates itself)"
else
  curl -fsSL https://releases.herdr.dev/app/install.sh | sh
fi

echo "==> Done. Log out and back in, then finish the manual steps in the README (First-time setup)."
