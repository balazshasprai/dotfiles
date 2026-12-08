# If you come from bash you might have to change your $PATH.
# export PATH=$HOME/bin:$HOME/.local/bin:/usr/local/bin:$PATH

# ── PATH setup, early ─────────────────────────────────────────────────────
# Must happen before the tool-guarded evals/completions below, so brew- and
# locally-installed tools are found by their `(( $+commands[x] ))` checks.
export PATH="$HOME/.opencode/bin:$HOME/go/bin:$HOME/.cargo/bin:${KREW_ROOT:-$HOME/.krew}/bin:$PATH"
[[ -d "/home/linuxbrew/.linuxbrew/bin" ]] && export PATH="/home/linuxbrew/.linuxbrew/bin:$PATH"

# Path to your Oh My Zsh installation.
export ZSH="$HOME/.oh-my-zsh"

# Set name of the theme to load --- if set to "random", it will
# load a random theme each time Oh My Zsh is loaded, in which case,
# to know which specific one was loaded, run: echo $RANDOM_THEME
# See https://github.com/ohmyzsh/ohmyzsh/wiki/Themes
# ZSH_THEME="robbyrussell"
ZSH_THEME="dracula"

# Set list of themes to pick from when loading at random
# Setting this variable when ZSH_THEME=random will cause zsh to load
# a theme from this variable instead of looking in $ZSH/themes/
# If set to an empty array, this variable will have no effect.
# ZSH_THEME_RANDOM_CANDIDATES=( "robbyrussell" "agnoster" )

# Uncomment the following line to use case-sensitive completion.
# CASE_SENSITIVE="true"

# Uncomment the following line to use hyphen-insensitive completion.
# Case-sensitive completion must be off. _ and - will be interchangeable.
# HYPHEN_INSENSITIVE="true"

# Uncomment one of the following lines to change the auto-update behavior
# zstyle ':omz:update' mode disabled  # disable automatic updates
# zstyle ':omz:update' mode auto      # update automatically without asking
# zstyle ':omz:update' mode reminder  # just remind me to update when it's time

# Uncomment the following line to change how often to auto-update (in days).
# zstyle ':omz:update' frequency 13

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

# Uncomment the following line to disable colors in ls.
# DISABLE_LS_COLORS="true"

# Uncomment the following line to disable auto-setting terminal title.
# DISABLE_AUTO_TITLE="true"

# Uncomment the following line to enable command auto-correction.
# ENABLE_CORRECTION="true"

# Uncomment the following line to display red dots whilst waiting for completion.
# You can also set it to another string to have that shown instead of the default red dots.
# e.g. COMPLETION_WAITING_DOTS="%F{yellow}waiting...%f"
# Caution: this setting can cause issues with multiline prompts in zsh < 5.7.1 (see #5765)
# COMPLETION_WAITING_DOTS="true"

# Uncomment the following line if you want to disable marking untracked files
# under VCS as dirty. This makes repository status check for large repositories
# much, much faster.
# DISABLE_UNTRACKED_FILES_DIRTY="true"

# Uncomment the following line if you want to change the command execution time
# stamp shown in the history command output.
# You can set one of the optional three formats:
# "mm/dd/yyyy"|"dd.mm.yyyy"|"yyyy-mm-dd"
# or set a custom format using the strftime function format specifications,
# see 'man strftime' for details.
# HIST_STAMPS="mm/dd/yyyy"

# Would you like to use another custom folder than $ZSH/custom?
# ZSH_CUSTOM=/path/to/new-custom-folder

# Which plugins would you like to load?
# Standard plugins can be found in $ZSH/plugins/
# Custom plugins may be added to $ZSH_CUSTOM/plugins/
# Example format: plugins=(rails git textmate ruby lighthouse)
# Add wisely, as too many plugins slow down shell startup.
plugins=(
  git
  fzf
  fzf-tab
  vscode
  helm
  kubectl
  kubectx
  zsh-autosuggestions
  zsh-completions
  kube-ps1
  tmux
)

# fpath must be set before oh-my-zsh runs its (single) compinit — do NOT
# call compinit here as well: omz handles it, and double-scanning costs ~170ms.
fpath+=${ZSH_CUSTOM:-${ZSH:-~/.oh-my-zsh}/custom}/plugins/zsh-completions/src

# Completion cache: pre-baked by the bootstrap as fpath-style `_tool` files,
# so compinit picks them up natively — no binary spawns at shell startup.
# Regenerate with: ./bootstrap.sh -e refresh_completions=true
[[ -d "$HOME/.cache/zsh-completions" ]] && fpath=("$HOME/.cache/zsh-completions" $fpath)

source $ZSH/oh-my-zsh.sh

# User configuration

# Load completions only if the command exists
(( $+commands[kubecolor] )) && compdef kubecolor=kubectl
(( $+commands[kubectx] )) && alias kctx="kubectx"
(( $+commands[kubens] )) && alias kns="kubens"
(( $+commands[uv])) && eval "$(uv generate-shell-completion zsh)"
(( $+commands[uvx])) && eval "$(uvx --generate-shell-completion zsh)"
(( $+commands[just])) && eval "$(just --completions zsh)"

# zoxide and starship initialization if available
if (( $+commands[zoxide] )); then
  eval "$(zoxide init zsh)"
  alias cd="z"
fi
(( $+commands[starship] )) && eval "$(starship init zsh)"
(( $+commands[atuin] )) && eval "$(atuin init zsh)"
(( $+commands[lazygit] )) && alias lg="lazygit"
(( $+commands[openbao] )) && alias bao="openbao"

if (( $+commands[eza] )); then
  alias v="nvim"
  alias vv="nvim ."
fi

if (( $+commands[eza] )); then
  alias l="eza -l"
  alias ls="eza"
  alias ll="eza -l"
fi

# nvm is lazy-loaded on first use of nvm/node/npm/npx (saves ~120ms per shell;
# the real functions replace these stubs when the loader runs)
if [ -s "$HOME/.nvm" ]; then
  export NVM_DIR="$HOME/.nvm"
  _nvm_lazy_load() {
    unset -f nvm node npm npx _nvm_lazy_load 2>/dev/null
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
    [ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
  }
  nvm() { _nvm_lazy_load; nvm "$@"; }
  node() { _nvm_lazy_load; command node "$@"; }
  npm()  { _nvm_lazy_load; command npm "$@"; }
  npx()  { _nvm_lazy_load; command npx "$@"; }
fi

# Set SSH_AUTH_SOCK only if not already set
[[ -z "$SSH_AUTH_SOCK" ]] && export SSH_AUTH_SOCK="$XDG_RUNTIME_DIR/keyring/ssh"

# Load everything in ~/.zshrc.d
if [[ -d "$HOME/.zshrc.d" ]]; then
  for f in "$HOME/.zshrc.d"/*.zsh; do
    [[ -r "$f" ]] && source "$f"
  done
fi

autoload -U +X bashcompinit && bashcompinit
(( $+commands[influx] )) && complete -o nospace -C /usr/bin/tofu tofu
