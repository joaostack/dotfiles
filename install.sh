#!/usr/bin/env bash
# Install Neon Haze dotfiles as your normal user, with timestamped backups.
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
config_home="${XDG_CONFIG_HOME:-$HOME/.config}"
state_home="${XDG_STATE_HOME:-$HOME/.local/state}"
omz="${ZSH:-$HOME/.oh-my-zsh}"
custom="${ZSH_CUSTOM:-$omz/custom}"
dry_run=false
config_only=false

usage() {
  printf '%s\n' 'Usage: bash install.sh [--dry-run] [--config-only]'
  printf '%s\n' '  --dry-run       Show dependencies and planned file changes; write nothing.'
  printf '%s\n' '  --config-only   Skip OS packages and plugin downloads.'
}
for arg in "$@"; do
  case "$arg" in
    --dry-run) dry_run=true ;;
    --config-only) config_only=true ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Unknown option: %s\n' "$arg" >&2; usage; exit 2 ;;
  esac
done
if (( EUID == 0 )); then
  printf '%s\n' 'Run as your normal user, not root.' >&2
  exit 1
fi

packages=()
for pair in zsh:zsh starship:starship tmux:tmux git:git fzf:fzf eza:eza bat:bat rg:ripgrep infocmp:ncurses fastfetch:fastfetch; do
  binary="${pair%%:*}"
  package="${pair#*:}"
  command -v "$binary" >/dev/null 2>&1 || packages+=("$package")
done

if "$dry_run"; then
  printf 'Missing packages: %s\n' "${packages[*]:-none}"
  printf 'Oh My Zsh: %s\n' "$omz"
  printf 'Would install:\n  %s\n  %s\n  %s\n  %s\n' "$HOME/.zshrc" "$config_home/starship.toml" "$HOME/.tmux.conf" "$config_home/fastfetch/config.jsonc"
  printf 'Existing configurations would be backed up under %s/neon-haze-dotfiles/backups/\n' "$state_home"
  exit 0
fi

if ! "$config_only"; then
  if (( ${#packages[@]} )); then
    if command -v dnf >/dev/null 2>&1; then
      sudo dnf install -y "${packages[@]}"
    else
      printf 'Install these dependencies using your package manager: %s\n' "${packages[*]}" >&2
      exit 1
    fi
  fi
  if [[ ! -r "$omz/oh-my-zsh.sh" ]]; then
    if [[ -e "$omz" || -L "$omz" ]]; then
      printf 'Existing incomplete Oh My Zsh directory: %s; not overwriting.\n' "$omz" >&2
      exit 1
    fi
    mkdir -p "$(dirname "$omz")"
    git clone --filter=blob:none https://github.com/ohmyzsh/ohmyzsh.git "$omz"
    git -C "$omz" checkout --detach 85eb471f60886ff4344dc7ede65b247640ccb287
  fi
  install_plugin() {
    local name="$1" repo="$2" tag="$3" dest="$custom/plugins/$1"
    if [[ -r "$dest/$name.plugin.zsh" || -r "$omz/plugins/$name/$name.plugin.zsh" ]]; then return; fi
    if [[ -e "$dest" || -L "$dest" ]]; then
      printf 'Incomplete plugin: %s; not overwriting.\n' "$dest" >&2
      exit 1
    fi
    mkdir -p "$custom/plugins"
    git clone --depth 1 --branch "$tag" "$repo" "$dest"
  }
  install_plugin zsh-autosuggestions https://github.com/zsh-users/zsh-autosuggestions.git v0.7.1
  install_plugin zsh-syntax-highlighting https://github.com/zsh-users/zsh-syntax-highlighting.git 0.8.0
fi

for tool in zsh starship tmux fastfetch; do
  command -v "$tool" >/dev/null 2>&1 || { printf 'Missing required tool: %s\n' "$tool" >&2; exit 1; }
done
zsh -n "$root/zsh/.zshrc"
STARSHIP_CONFIG="$root/starship/starship.toml" TERM=xterm-256color starship prompt --terminal-width 100 >/dev/null
fastfetch --config "$root/fastfetch/config.jsonc" --pipe true >/dev/null

# Use a private, unique backup directory; never copy its contents into Git.
backup_parent="$state_home/neon-haze-dotfiles/backups"
backup=""
ensure_backup() {
  if [[ -z "$backup" ]]; then
    mkdir -p "$backup_parent"
    backup="$(mktemp -d "$backup_parent/$(date +%Y%m%d-%H%M%S)-XXXXXX")"
    chmod 700 "$backup"
  fi
}
install_file() {
  local source="$1" target="$2" name="$3" temporary
  if [[ -f "$target" ]] && cmp -s "$source" "$target"; then
    printf 'Unchanged: %s\n' "$target"
    return
  fi
  ensure_backup
  if [[ -e "$target" || -L "$target" ]]; then
    cp -a -- "$target" "$backup/$name"
    printf '%s\t%s\t%s\n' "$name" "existing" "$target" >> "$backup/manifest.tsv"
  else
    printf '%s\t%s\t%s\n' "$name" "absent" "$target" >> "$backup/manifest.tsv"
  fi
  mkdir -p "$(dirname "$target")"
  temporary="$(mktemp "$(dirname "$target")/.neon-haze.XXXXXX")"
  install -m 0644 -- "$source" "$temporary"
  mv -T -- "$temporary" "$target"
  printf 'Installed: %s\n' "$target"
}

install_file "$root/zsh/.zshrc" "$HOME/.zshrc" zshrc
install_file "$root/starship/starship.toml" "$config_home/starship.toml" starship.toml
install_file "$root/tmux/.tmux.conf" "$HOME/.tmux.conf" tmux.conf
install_file "$root/fastfetch/config.jsonc" "$config_home/fastfetch/config.jsonc" fastfetch.jsonc
if [[ -n "$backup" ]]; then printf '\nBackup: %s\n' "$backup"; else printf '\nNo changes needed; no backup created.\n'; fi
printf '%s\n' 'Open a new Zsh session. For a running tmux server, use Ctrl+B then r.'
