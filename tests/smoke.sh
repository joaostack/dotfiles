#!/usr/bin/env bash
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
original_home="$HOME"
omz="${ZSH:-$original_home/.oh-my-zsh}"
custom="${ZSH_CUSTOM:-$omz/custom}"
tmp="$(mktemp -d)"
cleanup() {
  tmux -S "$tmp/tmux.sock" kill-server >/dev/null 2>&1 || true
  rm -rf -- "$tmp"
}
trap cleanup EXIT
test_home="$tmp/home"
mkdir -p "$test_home/.config/fastfetch"
printf 'original zsh\n' > "$test_home/.zshrc"
printf 'original tmux\n' > "$test_home/.tmux.conf"
printf 'original fastfetch\n' > "$test_home/.config/fastfetch/config.jsonc"

bash -n "$root/install.sh"
zsh -n "$root/zsh/.zshrc"
python3 -c 'import sys,tomllib; d=tomllib.load(open(sys.argv[1],"rb")); assert d["palette"]=="neon_haze"; print("PASS TOML palette")' "$root/starship/starship.toml"

run_install() {
  env HOME="$test_home" XDG_CONFIG_HOME="$test_home/.config" XDG_STATE_HOME="$test_home/.local/state" ZSH="$omz" ZSH_CUSTOM="$custom" TERM=xterm-256color bash "$root/install.sh" "$@"
}
run_install --dry-run --config-only >/dev/null
grep -qx 'original zsh' "$test_home/.zshrc"
test ! -d "$test_home/.local/state"
echo 'PASS dry-run does not write'

run_install --config-only >/dev/null
cmp "$test_home/.zshrc" "$root/zsh/.zshrc"
cmp "$test_home/.config/starship.toml" "$root/starship/starship.toml"
cmp "$test_home/.tmux.conf" "$root/tmux/.tmux.conf"
cmp "$test_home/.config/fastfetch/config.jsonc" "$root/fastfetch/config.jsonc"
backup="$(find "$test_home/.local/state/neon-haze-dotfiles/backups" -mindepth 1 -maxdepth 1 -type d -print -quit)"
grep -qx 'original zsh' "$backup/zshrc"
grep -qx 'original tmux' "$backup/tmux.conf"
grep -qx 'original fastfetch' "$backup/fastfetch.jsonc"
run_install --config-only >/dev/null
test "$(find "$test_home/.local/state/neon-haze-dotfiles/backups" -mindepth 1 -maxdepth 1 -type d | wc -l)" -eq 1
echo 'PASS installer, original backups and idempotence'

# Load a real interactive Zsh using an isolated home and existing OMZ.
ZSH_TEST_COMMAND='
  [[ "$ZSH_THEME" == "" ]] || exit 1
  [[ "$STARSHIP_SHELL" == zsh ]] || exit 2
  [[ "$EDITOR" == nvim ]] || exit 3
  [[ "$STARSHIP_CONFIG" == "$XDG_CONFIG_HOME/starship.toml" ]] || exit 4
  if (( $+commands[eza] )); then alias ll >/dev/null || exit 5; fi
  if (( $+commands[fzf] )); then bindkey "^R" | grep -q fzf || exit 6; fi
  print "PASS interactive Zsh, Starship and fzf key bindings"
'
export ZSH_TEST_COMMAND
env -u ZDOTDIR -u STARSHIP_CONFIG -u NVM_DIR -u FZF_DEFAULT_OPTS HOME="$test_home" XDG_CONFIG_HOME="$test_home/.config" XDG_STATE_HOME="$test_home/.local/state" ZSH="$omz" ZSH_CUSTOM="$custom" TERM=xterm-256color python3 "$root/tests/pty_shell.py"

prompt="$(STARSHIP_CONFIG="$root/starship/starship.toml" TERM=xterm-256color starship prompt --path "$root" --terminal-width 100 --status 1 --cmd-duration 1700 2>"$tmp/starship.err")"
[[ "$prompt" == *'◈ NEON'* && "$prompt" == *'main'* && "$prompt" == *'❯'* ]]
test ! -s "$tmp/starship.err"
echo 'PASS actual Starship render in Git directory'

# Source and inspect a separate tmux server. The user's sessions are untouched.
tmux -S "$tmp/tmux.sock" -f /dev/null new-session -d -s neon-test 'sleep 60'
tmux -S "$tmp/tmux.sock" source-file "$root/tmux/.tmux.conf"
[[ "$(tmux -S "$tmp/tmux.sock" show-options -gv mouse)" == on ]]
[[ "$(tmux -S "$tmp/tmux.sock" show-options -gv status-position)" == bottom ]]
[[ "$(tmux -S "$tmp/tmux.sock" show-options -gv pane-active-border-style)" == 'fg=#ffb86c' ]]
[[ "$(tmux -S "$tmp/tmux.sock" show-options -gv status-left)" == *'◈ #S'* ]]
tmux -S "$tmp/tmux.sock" split-window -h -t neon-test 'sleep 60'
test "$(tmux -S "$tmp/tmux.sock" list-panes -t neon-test | wc -l)" -eq 2
echo 'PASS isolated tmux theme, statusbar and split'

# Render the HUD and verify its original logo, all sections, bars and privacy defaults.
TERM=xterm-256color fastfetch --config "$root/fastfetch/config.jsonc" --pipe false > "$tmp/fastfetch.out"
python3 - "$root/fastfetch/config.jsonc" "$tmp/fastfetch.out" <<'PYTEST'
import json, re, sys
from pathlib import Path
config = json.loads(Path(sys.argv[1]).read_text().split("\n", 1)[1])
out = Path(sys.argv[2]).read_text()
assert not any(
    (m if isinstance(m, str) else m["type"]).lower() in {"publicip", "localip", "title", "wifi", "host"}
    for m in config["modules"]
)
for item in ("N E O N", "01 / SYSTEM", "02 / SESSION", "03 / HARDWARE", "RAM", "Root disk", "■", "NEON HAZE / 2049"):
    assert item in out, f"Missing HUD element: {item}"
for rgb in ("38;2;255;184;108", "38;2;119;221;224"):
    assert rgb in out, f"Missing color: {rgb}"
assert "JsonConfig Error" not in out
print("PASS real Fastfetch HUD, color palette, usage bars and privacy defaults")
PYTEST
