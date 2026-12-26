# fedora-sway-dotfiles

Personal dotfiles for one laptop (Acer Swift Edge 16, SFA16-41): Fedora 45 Sway Spin, zsh. Linked with GNU Stow, in the same layout as the earlier `cachyos-dotfiles` repo. The goal is that a fresh install can be reproduced from this repo.

[README.md](README.md) has the full layout table, first-time setup and package policy. Read it before touching `install.sh`, packages or the layout, and update it when a change makes it wrong.

## This repo is live

`config/<app>` is linked to `~/.config/<app>` and `home/` to `~`. So:

- Editing a file here changes the running system immediately. So does switching branches, merging or pulling.
- Edit the file in the repo, never replace the link in `~/.config` with a real file.
- A branch with a different folder layout breaks the links while it's checked out.

## Commands

```bash
./install.sh --dry-run      # preview backups and links; changes nothing
./install.sh --link-only    # link a newly added app folder

zsh -n config/zsh/.zshrc config/zsh/*.zsh
bash -n install.sh
```

There is no test suite or CI. Run the checks that match the files you changed. Don't run plain `./install.sh`: it installs packages with sudo and changes the login shell.

## Where things go

- **New app config:** move its folder to `config/<app>/`, run `./install.sh --link-only`, add a row to the README table. Only files that can't live in `~/.config` go in `home/`.
- **Sway:** Fedora's `/etc/sway/config` is the base and isn't copied. Changes go in drop-ins, `config/sway/config.d/NN-topic.conf`, which it includes last (a drop-in named like a system one in `/usr/share/sway/config.d` replaces it). Run `sway --validate` before `swaymsg reload`; a reload applies to the running session. The old Hyprland keybind scheme (Super+letter workspaces, H/J/K/L focus, Left Alt as macOS Cmd) in `cachyos-dotfiles/dormant/hypr/config/binds.lua` is a reference.
- **zsh:** environment and PATH in `.zshenv`, everything else in the topic files `.zshrc` sources. Load order matters: zsh-vi-mode resets key bindings, so fzf, atuin and `bindings.zsh` must come after `plugins.zsh`.
- **Themes:** shared ones live in `config/themes/<theme>/<app>/`; app configs link or point there instead of keeping copies.
- **git:** `config/git/config` is the global config, so `git config --global` edits a tracked, public file: never add credentials or credential helpers. Commits are SSH-signed through Bitwarden's agent, which asks the user to approve each signature; a commit waits until they do.

## Packages

dnf, then Flathub (verified GUI apps), then Homebrew core (CLI tools Fedora lacks). The one exception to Homebrew core: Nerd Font casks from `homebrew/cask`, because Fedora doesn't package them. The one vendor installer allowed is Herdr's desktop app (herdr.dev), which has no other Linux package: README, Package sources, says how it's installed. Don't add another vendor installer without asking. dnf may also use a vendor's own signed RPM repo (`gpgcheck=1`, so dnf checks and updates it) for an app Fedora doesn't package, such as Brave's; `install.sh` adds them in `vendor_repos`. Never COPR repos, other third-party RPM repos or third-party taps, and don't suggest them.

This install starts fresh: don't carry packages over from `cachyos-dotfiles` unless asked. When a package is installed, add it to the matching section of `packages.txt`, `flatpaks.txt` or `Brewfile` without being asked. List only what was chosen, not its dependencies or what the Sway Spin already ships.

Fedora's version of a tool can lag behind the CachyOS one (atuin is 18.12 here). Check that a config carried over from `cachyos-dotfiles` works with the Fedora version before linking it.

## Boundaries

- "How do I…" questions get an answer with the file and snippet, not an edit. Change config or system settings only when asked to.
- This repo is public. Never commit tokens, private keys or machine-local files. Tokens come from Bitwarden through `load-tokens` in `config/zsh/bitwarden.zsh`; private SSH keys stay in Bitwarden's agent.
- Personal machine only: no work accounts, hosts, tokens or tooling.

## Git

- Branch from an up-to-date `main` and merge through a PR; don't commit to `main`.
- Name the branch for the whole area (`feat/sway-keybinds`), not the first tweak. Never rename a branch with an open PR: GitHub closes the PR.
- Commit subjects are Conventional Commits, scoped by app: `feat(sway): letter workspaces…`, `fix(install): …`, `docs: …`.
