# ~/.zshrc — clean Zsh configuration
[[ -o interactive ]] || return

# Environment
typeset -U path PATH
path=("$HOME/.local/bin" $path)
export EDITOR=nvim
export VISUAL=nvim
export PAGER='less -FRX'

# History
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000
SAVEHIST=50000
setopt SHARE_HISTORY HIST_IGNORE_ALL_DUPS HIST_IGNORE_SPACE HIST_REDUCE_BLANKS
setopt HIST_VERIFY AUTO_CD AUTO_PUSHD PUSHD_IGNORE_DUPS INTERACTIVE_COMMENTS NO_BEEP

# Completion
autoload -Uz compinit
mkdir -p "$HOME/.cache/zsh"
compinit -d "$HOME/.cache/zsh/zcompdump"
zmodload zsh/complist
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}' 'r:|[._-]=* r:|=*'
zstyle ':completion:*' group-name ''
zstyle ':completion:*:descriptions' format '%F{#6c7086}-- %d --%f'
zstyle ':completion:*:warnings' format '%F{#f38ba8}no matches%f'

# Keyboard navigation
bindkey -e
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word
bindkey '^[[H' beginning-of-line
bindkey '^[[F' end-of-line
bindkey '^[[3~' delete-char

# Git prompt information
autoload -Uz vcs_info
autoload -Uz add-zsh-hook
zstyle ':vcs_info:*' enable git
zstyle ':vcs_info:*' check-for-changes true
zstyle ':vcs_info:git:*' formats ' %F{#cba6f7}git:%b%f%F{#f9e2af}%u%c%f'
zstyle ':vcs_info:git:*' actionformats ' %F{#cba6f7}git:%b%f %F{#f38ba8}(%a)%f'
setopt PROMPT_SUBST

# Aligns the timestamp flush-right on line 1 across pane widths and resizes.
_prompt_align() {
  setopt local_options extended_glob
  local dir_text="${(%):-%~}"
  local time_fmt='%D{%H:%M:%S}'
  local time_text="${(%)time_fmt}"
  local git_plain=""
  if [[ -n "$vcs_info_msg_0_" ]]; then
    git_plain="${vcs_info_msg_0_//(\%[FfKk]\{[^\}]#\}|\%[FfKkBbUu])}"
  fi
  local pad=$(( COLUMNS - ${#dir_text} - ${#git_plain} - ${#time_text} ))
  (( pad < 1 )) && pad=1
  _prompt_pad="${(l:${pad}:: :)}"
  _prompt_time="$time_text"
}

_prompt_precmd() {
  vcs_info
  _prompt_align
}

add-zsh-hook precmd _prompt_precmd
TRAPWINCH() {
  _prompt_align
  zle && zle reset-prompt
}

# Two-line prompt matching screenshot: sky dir + right-aligned clock, pink chevron.
PROMPT='%F{#7dc9e8}%~%f${vcs_info_msg_0_}${_prompt_pad}%F{#6c7086}${_prompt_time}%f
%(?.%F{#f265ad}.%F{#f38ba8})❯%f '
RPROMPT='%(?..%F{#f38ba8}exit %?%f)'

# Useful aliases — use eza only when installed.
if (( $+commands[eza] )); then
  alias ls='eza --icons=auto --group-directories-first'
  alias ll='eza -lah --icons=auto --git --group-directories-first'
else
  alias ls='ls --color=auto'
  alias ll='ls -lah'
fi
(( $+commands[batcat] )) && alias bat='batcat'
(( $+commands[bat] )) && alias cat='bat --paging=never'
alias grep='grep --color=auto'
alias v='nvim'
alias ..='cd ..'
alias gs='git status -sb'
alias gl='git log --oneline --graph --decorate -20'
alias t='tmux new-session -A -s main'
mkcd() { [[ -n "$1" ]] && mkdir -p -- "$1" && cd -- "$1"; }

# fzf
if (( $+commands[fzf] )); then
  export FZF_DEFAULT_OPTS='--height=40% --layout=reverse --border=rounded'
  source <(fzf --zsh)
fi

# zoxide
(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"

# Autosuggestions (optional package)
if [[ -r /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
  source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
  ZSH_AUTOSUGGEST_STRATEGY=(history completion)
  ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#6c7086'
fi

# Syntax highlighting — load last (optional package)
if [[ -r /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
  ZSH_HIGHLIGHT_HIGHLIGHTERS=(main brackets)
  typeset -A ZSH_HIGHLIGHT_STYLES
  ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=#f38ba8,bold'
  ZSH_HIGHLIGHT_STYLES[command]='fg=#a6e3a1'
  ZSH_HIGHLIGHT_STYLES[builtin]='fg=#a6e3a1'
  ZSH_HIGHLIGHT_STYLES[alias]='fg=#a6e3a1'
  ZSH_HIGHLIGHT_STYLES[function]='fg=#a6e3a1'
  ZSH_HIGHLIGHT_STYLES[path]='fg=#7dc9e8,underline'
  source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
fi

# Start/reuse tmux automatically in local interactive terminals.
# Use `tmux detach` to leave the session running.
if (( $+commands[tmux] )) && [[ -z "$TMUX" && -z "$SSH_CONNECTION" && "$TERM_PROGRAM" != "vscode" ]]; then
  exec tmux new-session -A -s main
fi
