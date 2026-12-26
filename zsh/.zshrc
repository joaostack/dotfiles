# Neon Haze 2049 | Zsh + Oh My Zsh + Starship
# Personal additions belong in ~/.config/neon-haze/zsh.local.zsh (not tracked).

export ZSH="${ZSH:-$HOME/.oh-my-zsh}"
export ZSH_CUSTOM="${ZSH_CUSTOM:-$ZSH/custom}"
export STARSHIP_CONFIG="${STARSHIP_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/starship.toml}"

# Starship owns the prompt. Keep a readable fallback without Starship.
ZSH_THEME="robbyrussell"
if (( $+commands[starship] )) && [[ $TERM != dumb ]]; then
  ZSH_THEME=""
fi
zstyle ':omz:update' mode reminder
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'

# Keep the original plugin set; syntax highlighting stays last.
plugins=(git sudo zsh-interactive-cd zsh-navigation-tools)
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  if [[ -r "$ZSH_CUSTOM/plugins/$plugin/$plugin.plugin.zsh" || -r "$ZSH/plugins/$plugin/$plugin.plugin.zsh" ]]; then
    plugins+=("$plugin")
  fi
done
unset plugin

if [[ -r "$ZSH/oh-my-zsh.sh" ]]; then
  source "$ZSH/oh-my-zsh.sh"
else
  autoload -Uz compinit
  compinit
fi

# History, navigation and editor.
HISTSIZE=100000
SAVEHIST=30000
HISTFILE="${HISTFILE:-$HOME/.zsh_history}"
setopt HIST_IGNORE_DUPS HIST_IGNORE_SPACE SHARE_HISTORY
typeset -U path PATH
[[ -d "$HOME/.local/bin" ]] && path=("$HOME/.local/bin" $path)
[[ -d "$HOME/bin" ]] && path=("$HOME/bin" $path)
if (( $+commands[nvim] )); then
  export EDITOR=nvim VISUAL=nvim
fi

# Preserve existing NVM support without forcing a Node installation.
if [[ -z "${NVM_DIR:-}" ]]; then
  if [[ -n "${XDG_CONFIG_HOME:-}" ]]; then
    export NVM_DIR="$XDG_CONFIG_HOME/nvm"
  else
    export NVM_DIR="$HOME/.nvm"
  fi
fi
[[ -s "$NVM_DIR/nvm.sh" ]] && source "$NVM_DIR/nvm.sh"

# Useful aliases with fallbacks; do not replace cat or other scripting commands.
if (( $+commands[eza] )); then
  alias ls='eza --icons=auto'
  alias ll='eza -lh --icons=auto --git --group-directories-first'
  alias la='eza -lah --icons=auto --git --group-directories-first'
  alias lt='eza --tree --level=2 --icons=auto'
else
  alias ll='ls -lh'
  alias la='ls -lah'
fi
(( $+commands[bat] )) && alias view='bat'
(( $+commands[nvim] )) && alias v='nvim'
alias c='clear'

# Fuzzy search: Ctrl-R history, Ctrl-T files, Alt-C directories.
if (( $+commands[fzf] )); then
  export FZF_DEFAULT_OPTS="${FZF_DEFAULT_OPTS:-"--layout=reverse --height=45% --border=rounded --color=fg:#e6ebf0,bg:#10151d,hl:#77dde0,fg+:#e6ebf0,bg+:#202936,hl+:#ffb86c,info:#a4b0bf,prompt:#ffb86c,pointer:#ffb86c,marker:#77dde0,spinner:#db96cc,header:#647186,border:#344050"}"
  if [[ -o zle ]] && fzf_shell="$(fzf --zsh 2>/dev/null)"; then
    eval "$fzf_shell"
  fi
  unset fzf_shell
fi

# Complement the terminal palette without changing syntax rules.
if (( ${+ZSH_HIGHLIGHT_STYLES} )); then
  ZSH_HIGHLIGHT_STYLES[command]='fg=#77dde0'
  ZSH_HIGHLIGHT_STYLES[builtin]='fg=#ffb86c'
  ZSH_HIGHLIGHT_STYLES[alias]='fg=#77dde0'
  ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=#ef6b81'
  ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=#a8d7a2'
  ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=#a8d7a2'
fi

# Private local overrides (aliases, environment variables, machine-specific paths).
local_config="${XDG_CONFIG_HOME:-$HOME/.config}/neon-haze/zsh.local.zsh"
[[ -r "$local_config" ]] && source "$local_config"
unset local_config

# Initialize once, after all shell helpers. No escape sequences for dumb terminals.
if (( $+commands[starship] )) && [[ $TERM != dumb ]]; then
  eval "$(starship init zsh)"
fi
