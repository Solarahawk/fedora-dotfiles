# fedora-sway-dotfiles

Dotfiles for Fedora 45 Sway Spin on an Acer Swift Edge 16 (SFA16-41), managed with [GNU Stow](https://www.gnu.org/software/stow/).

- **Now:** the zsh shell and its tools, prompt and themes, carried over from [cachyos-dotfiles](https://github.com/Solarahawk/cachyos-dotfiles) with the same layout.
- **Sway:** Fedora's `/etc/sway/config` stays the base, so Spin updates still reach it. Its last line includes `~/.config/sway/config.d/*.conf` after the system drop-ins (a file with the same name as a system one replaces it), so changes go in drop-ins under `config/sway/config.d/`. Check with `sway --validate`, apply with `swaymsg reload`.

## Layout

Two folders are linked with stow. Each one mirrors the folder it's linked into:

- **`config/` → `~/.config`**: each folder inside is that app's `~/.config/<app>` folder, linked as a whole. Apps that keep a single file directly in `~/.config` get that file linked instead.
- **`home/` → `~`**: the few files that live outside `~/.config`.

Other folders in `~/.config` are left alone; only what's in the repo is linked. To track another app, move its folder into `config/` and run `./install.sh --link-only`.

| Path in repo | Linked as | What it is |
|---|---|---|
| `config/zsh/` | `~/.config/zsh/` | zsh config, kept under XDG via `ZDOTDIR` |
| `home/.zshenv` | `~/.zshenv` | Points zsh at `~/.config/zsh` (the only zsh file in `~`) |
| `config/themes/` | `~/.config/themes/` | Custom themes for many apps, starting with Monokai Charcoal Ember; other configs link or point into it |
| `config/atuin/` | `~/.config/atuin/` | Shell history: fuzzy search, Enter runs the selected command |
| `config/git/` | `~/.config/git/` | Git identity, `init.defaultBranch`, and commit signing with the GitHub SSH key from Bitwarden's agent (`allowed_signers` lets `git log --show-signature` check them). A `~/.gitconfig` would override it, so `install.sh` backs it up |
| `config/lazygit/` | `~/.config/lazygit/` | Git TUI; theme layered on via `LG_CONFIG_FILE` in `config/zsh/.zshenv` |
| `config/starship/` | `~/.config/starship/` | Prompt, bracketed module style; found via `STARSHIP_CONFIG` in `config/zsh/.zshenv` |
| `config/sway/` | `~/.config/sway/` | Sway drop-ins read by Fedora's `/etc/sway/config`: `config.d/20-appearance.conf` sets dark mode for apps (GNOME's `color-scheme` and `gtk-theme`, which live in dconf and so are set at each login); `config.d/40-input.conf` turns on natural scrolling for touchpads and mice, turns off acceleration for mice (touchpads keep it), and Mac-style touchpad clicks (tap to click; one finger left-clicks and two right-click anywhere on the pad), and Caps Lock as Ctrl; `50-terminal.conf` opens kitty on Mod+` (instead of foot on Mod+Return) without a title bar or border; `50-mac-shortcuts.conf` puts macOS Cmd shortcuts on Alt (see below); `50-workspaces.conf` adds letter workspaces and opens Claude on Q and Firefox and Brave on B; `config.d/95-autostart.conf` starts Bitwarden (once waybar's tray is ready) and the Herdr desktop app at login |
| `config/waybar/` | `~/.config/waybar/` | Bar: includes Fedora's `/etc/xdg/waybar/config.jsonc` and overrides only what differs; workspace buttons sorted alphabetically. Fedora's `style.css` still applies |
| `config/kitty/` | `~/.config/kitty/` | Terminal: JetBrains Mono Nerd Font (the Mono variant, so icons are one cell wide), size 11, Monokai Charcoal Ember colors included from `config/themes/`, no window decorations |
| `config/herdr/` | `~/.config/herdr/` | Agent multiplexer: Monokai Charcoal Ember colors, copied from `config/themes/` (herdr can't include files). herdr also keeps its sockets, logs and `session.json` here; they're git-ignored |
| `home/.local/bin/mac-shortcut` | `~/.local/bin/mac-shortcut` | Sends Ctrl+key to the focused app, or Ctrl+Shift+key to a terminal, through `wtype`; Sway runs it for the Alt shortcuts |
| `home/.ssh/` | `~/.ssh/config`, `~/.ssh/*.pub` | SSH host config and public keys; private keys stay in Bitwarden's SSH agent |

Also:

- `packages.txt`: dnf packages to install
- `flatpaks.txt`: Flathub apps to install
- `Brewfile`: Homebrew packages to install (see Package sources)
- `install.sh`: adds vendor RPM repos, installs packages, adds Flathub, sets Brave as the default browser, sets zsh as login shell, links `config/` and `home/`, runs `brew bundle`, installs the Herdr desktop app

## Package sources

This is a fresh start: the CachyOS package list (Plasma, gaming, desktop apps) isn't carried over. Add packages here as they're chosen for this machine. Don't list what the Sway Spin already ships.

Install from the first source that has the package:

1. **dnf** → `packages.txt`: Fedora's repos first. For an app Fedora doesn't package, its vendor's own signed RPM repo is also acceptable: one the vendor publishes, with `gpgcheck=1`, so dnf checks and updates the package with the rest of the system. `install.sh` adds these repos (`vendor_repos`) before installing. So far: **Brave** (`brave-browser`), whose site recommends its RPM over its Flatpak. No COPR repos and no other third-party repos.
2. **Flathub**, verified apps only, for desktop (GUI) apps → `flatpaks.txt`. `install.sh` adds Flathub with `--subset=verified`, so unverified apps aren't offered.
3. **Homebrew**, `homebrew-core` only, for CLI tools Fedora lacks → `Brewfile`.
   - No third-party taps.
   - One exception to homebrew-core: Nerd Fonts come as casks from `homebrew/cask` (Homebrew's own tap), because Fedora doesn't package them. Casks install fonts to `~/.local/share/fonts`. Only font casks, nothing else from `homebrew/cask`.
   - Never install anything dnf already provides (especially `python`, `pkg-config`, `openssl`, compilers).
   - Homebrew's dirs go at the **end** of `PATH` (see the Homebrew section of `config/zsh/.zshrc`), so dnf's tools always win over Homebrew's copies.
4. **Vendor installers**, only for apps that none of the above has and whose developer ships an official installer. Each one is a recorded exception, run by its own step in `install.sh`:
   - **Herdr desktop app** (herdr.dev): `curl -fsSL https://releases.herdr.dev/app/install.sh | sh`. Homebrew's `herdr-app` cask is macOS-only. It installs the app into `~/.local/share/herdr-app`, `herdr-app` and `herdr-core` (`hc`) into `~/.local/bin`, and a launcher entry; it checks each download's checksum. The app updates itself and herdr-core, so no package manager tracks them, and `install.sh` skips the step once the app is installed. It's a separate program from the herdr TUI (`brew "herdr"`): its settings are in `~/.config/herdr-app` (not tracked yet), so `config/herdr/config.toml` doesn't theme it, and agents in one don't show up in the other.

Shell plugins are cloned from their upstream repos by `config/zsh/plugins.zsh`, not packaged.

`install.sh` installs Homebrew itself with its official script into the default prefix, `/home/linuxbrew/.linuxbrew`. Its prerequisites (`@development-tools procps-ng curl file`) are in `packages.txt`.

Version notes:

- **atuin** comes from Fedora (18.12), which predates the `daemon-fuzzy` search mode and daemon autostart that the CachyOS config used, so `config/atuin/config.toml` sticks to settings 18.12 understands.
- **starship, yazi, lf, worktrunk, herdr** aren't in Fedora's repos, so they come from Homebrew.
- **Nerd Fonts:** JetBrains Mono and Fira Code, from Homebrew casks (see above). Point a terminal at `JetBrainsMono Nerd Font` or `FiraCode Nerd Font` for the icons `eza --icons` and starship use.

## First-time setup

On a fresh Fedora Sway Spin install:

1. **Clone over HTTPS.** The SSH key lives in Bitwarden, which isn't set up yet.
   ```bash
   git clone https://github.com/Solarahawk/fedora-dotfiles.git ~/dotfiles
   ```
2. **Run the installer.** It asks for your password for dnf, Flathub, `chsh` and the Homebrew installer.
   ```bash
   cd ~/dotfiles && ./install.sh --dry-run && ./install.sh
   ```
   This adds the vendor RPM repos (dnf asks you to confirm each repo's signing key), installs the dnf packages, adds Flathub and its apps, sets Brave as the default browser, sets zsh as login shell, backs up conflicting files (including `~/.gitconfig`) and links `config/` and `home/`, adds GitHub's SSH host key (after checking its fingerprint), installs Homebrew and the `Brewfile`, and installs the Herdr desktop app with its own installer.
3. **Log out and back in**, so zsh is the login shell. SDDM starts the session through it, so `SSH_AUTH_SOCK` (Bitwarden's agent, set in `config/zsh/.zshenv`) reaches GUI apps as well as terminals. The first zsh start clones the plugins.
4. **Bitwarden desktop** (installed from Flathub by step 2): open it, log in, and in Settings turn on **Enable SSH agent** and approval prompts for key use. Until then commits fail: `config/git/config` signs every commit with the key in Bitwarden's agent, and the agent only answers while the app is running. Sway starts it at login (`config/sway/config.d/95-autostart.conf`); turn on **Start to tray** in its settings so it starts without a window. Check the GitHub key is offered:
   ```bash
   ssh-add -l                # should list "GitHub (Solarahawk)"
   ssh -T git@github.com     # should say "Hi Solarahawk!"
   ```
   `config/zsh/.zshenv` points `SSH_AUTH_SOCK` at the Flathub app's socket, `~/.var/app/com.bitwarden.desktop/data/.bitwarden-ssh-agent.sock`, as soon as the app is installed. New terminals pick it up at once; Sway and apps started from it need a fresh login.
5. **Switch the repo to SSH:**
   ```bash
   git -C ~/dotfiles remote set-url origin git@github.com:Solarahawk/fedora-dotfiles.git
   ```
6. **GitHub CLI:** `gh auth login`. Choose SSH, and don't generate a new key (the key is in Bitwarden and already on GitHub, including as a signing key).
7. **Bitwarden CLI:** `bw login` (once; `bw` comes from the `Brewfile`). Then `load-tokens` in any shell that needs API tokens.
8. **Optional:** `volta install node` if you need Node.js.

## Usage

```bash
./install.sh --dry-run     # preview backups and links, change nothing
./install.sh               # everything in First-time setup step 2
./install.sh --link-only   # only backups and links (e.g. after adding an app folder)
```

Files that would block a link (such as defaults the installer or an app created) are moved to `~/.dotfiles-backup/<timestamp>/`, keeping their paths, before stowing. Empty folders left behind are removed so stow links whole app folders. `~/.ssh`, `~/.local/bin` and `~/.local/share/applications` always stay real folders. Because git doesn't keep file modes, each run also resets the repo's `home/.ssh` to ssh's usual modes: the folder 700, `config` 600, public keys 644.

To bring an existing app config into the repo instead of replacing it, move its folder into `config/` (it then replaces the live folder on the next `--link-only`).

## Sway shortcuts

Fedora's defaults (`/etc/sway/config`) apply, with Mod = Super, except for these changes in `config/sway/config.d/`:

| Keys | Action |
|---|---|
| Mod+` | Terminal (kitty). Mod+Return no longer opens one |
| Mod+Q / W / X / C / B / O / M / N | Letter workspaces: agent apps (Q, W), terminal (X), code editor (C), browser (B), Obsidian (O), mail and messages (M), entertainment (N). Mod+Shift+letter moves the window there. New Claude windows open on Q, new Firefox and Brave windows on B |
| Mod+Tab | Back to the previous workspace (again to return) |
| Mod+Ctrl+W / B / Q / C | Tabbed layout / split sideways / close window / reload Sway: Fedora's Mod+W, Mod+B, Mod+Shift+Q and Mod+Shift+C, moved to make room for the letter workspaces |
| Alt+Space | App launcher, rofi (Cmd+Space). Mod+D no longer opens it |
| Alt+Q | Close the window (Cmd+Q) |
| Alt+C / X / V | Copy / cut / paste |
| Alt+W / T / N | Close tab / new tab / new window |
| Alt+A / Z | Select all / undo |

The Alt shortcuts send Ctrl+key to the focused app, or Ctrl+Shift+key to a terminal (kitty, foot, Ghostty), where Ctrl+C has to stay cancel. Either Alt key works, and apps no longer receive these Alt keys themselves (zsh's fzf Alt+C, for one).

## Secrets

Never commit tokens. `access-tokens.zsh` and `*.local.zsh` are git-ignored; keep them only on the machine.
