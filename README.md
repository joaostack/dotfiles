<div align="center">

# NEON HAZE · DOTFILES

**Original terminal HUD for Zsh + Oh My Zsh + Starship + tmux + Fastfetch.**

Amber / cyan / midnight noir · Designed for JetBrainsMono Nerd Font

By @joaostack and Jarvis (OpenAI).

</div>

## What's included

| Component | Configuration |
|---|---|
| Zsh | Existing Oh My Zsh plugins, NVM integration, shared persistent history, eza aliases, fuzzy file/history search, colored command highlighting |
| Starship | Original two-line NEON prompt, cyan directory, amber Git branch and clock, project-aware Python/Node/Go/Rust/.NET/Docker modules, failed-command indicator |
| tmux | Noir status bar, amber active pane, cyan pane command, native Ctrl+B prefix, vi copy mode, Wayland clipboard integration when available |
| Fastfetch | Original cyberpunk skyline logo, compact system/session/hardware HUD, colored RAM and root disk bars; no IP addresses or host identifiers by default |
| Installer | Fedora package bootstrap, pinned Oh My Zsh installation if missing, safe backups, idempotent file installation |

No themes overwrite each other: Starship is the main prompt, and the Oh My Zsh
theme is disabled when Starship is available.

## Installation

Fedora (tested configuration: Zsh 5.9.2, Starship 1.24.2, tmux 3.8, Fastfetch 2.68.1).
The installer only installs missing packages. On other distributions,
install the corresponding packages first and use the same script.

```bash
git clone https://github.com/joaostack/dotfiles.git
cd dotfiles
bash install.sh --dry-run
bash install.sh
```

Already have Zsh, Starship, tmux, Fastfetch and Oh My Zsh?

```bash
bash install.sh --config-only
```

Open a new terminal to activate the prompt. If you already have a tmux server,
press Ctrl+B then r to reload the configuration. The installer does not restart
your current shell, change your login shell, or kill tmux sessions.

Your existing configs are backed up under
`~/.local/state/neon-haze-dotfiles/backups/` (or `$XDG_STATE_HOME`).
The backup manifest records which files existed. Re-running identical settings
does not create another backup. To undo a change, copy the corresponding saved
file back to its original location. If a file did not previously exist, the
manifest marks it as absent. Do not upload your backups or histories.

## Shortcuts

### Zsh

| Shortcut | Action |
|---|---|
| Ctrl+R | Fuzzy command history |
| Ctrl+T | Fuzzy file picker |
| Alt+C | Fuzzy directory navigation |
| ll / la | Detailed directory listings |
| lt | Tree view (eza) |
| view | Read files with bat |
| v | Open Neovim |

NVM support is preserved; NVM itself is not reinstalled. Starship displays
language versions only in matching projects.

### tmux

Prefix: Ctrl+B (unchanged).

| Prefix + key | Action |
|---|---|
| Pipe | Split left/right, same working directory |
| Minus | Split top/bottom, same working directory |
| c | New window in current directory |
| h / j / k / l | Navigate panes |
| r | Reload configuration |
| [ | Enter vi copy mode |
| v / y (copy mode) | Select / copy text; uses wl-copy on Wayland when installed |

Existing Neovim Ctrl+H/J/K/L bindings remain available because tmux pane
navigation always requires the prefix.

### Fastfetch

Run `fastfetch` to display the original Neon Haze skyline and a live local
system HUD. No remote lookups are performed; IP addresses, Wi-Fi names,
usernames, hostnames and external drive paths are not included by default.
All hardware details are detected at runtime, not baked into the public repo.

## Layout

```text
zsh/.zshrc             Shell configuration
starship/starship.toml  Complete Neon Haze prompt and palette
tmux/.tmux.conf        Multiplexer configuration
fastfetch/config.jsonc Original system HUD and inline logo
install.sh             Automatic install and timestamped backups
tests/smoke.sh         Headless + pseudo-terminal integration tests
```

Personal machine-specific aliases and environment variables can go in
`~/.config/neon-haze/zsh.local.zsh` (or your XDG configuration directory).
Never commit credentials, shell history or local overrides.

## Tests

With the dependencies and Oh My Zsh already installed:

```bash
bash tests/smoke.sh
```

The suite checks TOML parsing, dry-run isolation, backup integrity,
idempotence, an interactive Zsh in a pseudo-terminal with Starship and
fzf, actual Starship prompt output, and an isolated tmux server with
statusbar and pane splits, plus actual Fastfetch HUD rendering and privacy defaults. It requires Python 3.11+ (standard-library POSIX pseudo-terminal support).
No real sessions or original user configuration files are changed by tests.

## References

- [Starship configuration](https://starship.rs/config/)
- [Oh My Zsh](https://github.com/ohmyzsh/ohmyzsh)
- [fzf](https://github.com/junegunn/fzf)
- [tmux](https://github.com/tmux/tmux/wiki)
- [Fastfetch](https://github.com/fastfetch-cli/fastfetch/wiki/Configuration)
