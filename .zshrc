# ~/.zshrc (link para ~/dotfiles/.zshrc)
# Segredos e coisas só desta máquina ficam em ~/.zshrc.local, que não vai para o git.

# ── Plugins (zinit) ──────────────────────────────────────────────────────────

ZINIT_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"
if [ ! -d "$ZINIT_HOME" ]; then
  mkdir -p "$(dirname "$ZINIT_HOME")"
  git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi
source "$ZINIT_HOME/zinit.zsh"

# completions antes do compinit; fzf-tab logo depois dele; syntax-highlighting por último
zinit light zsh-users/zsh-completions
autoload -Uz compinit && compinit
zinit light Aloxaf/fzf-tab
zinit light zsh-users/zsh-autosuggestions
zinit light zsh-users/zsh-syntax-highlighting

# ── Teclas ───────────────────────────────────────────────────────────────────

bindkey -e                                  # estilo emacs, mesmo com EDITOR=vi
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward

# ── Histórico ────────────────────────────────────────────────────────────────

HISTFILE=~/.zsh_history
HISTSIZE=1000
SAVEHIST=1000
HISTDUP=erase
setopt appendhistory sharehistory
setopt hist_ignore_space hist_ignore_all_dups hist_ignore_dups hist_save_no_dups hist_find_no_dups

# ── Completion ───────────────────────────────────────────────────────────────

eval "$(dircolors -b)"
zstyle ':completion:*' auto-description 'specify: %d'
zstyle ':completion:*' completer _expand _complete _correct _approximate
zstyle ':completion:*' format 'Completing %d'
zstyle ':completion:*' group-name ''
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' list-prompt %SAt %p: Hit TAB for more, or the character to insert%s
zstyle ':completion:*' matcher-list '' 'm:{a-z}={A-Z}' 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=* l:|=*'
zstyle ':completion:*' menu no
zstyle ':completion:*' select-prompt %SScrolling active: current selection at %p%s
zstyle ':completion:*' use-compctl false
zstyle ':completion:*' verbose true
zstyle ':completion:*:*:kill:*:processes' list-colors '=(#b) #([0-9]#)*=0=01;31'
zstyle ':completion:*:kill:*' command 'ps -u $USER -o pid,%cpu,tty,cputime,cmd'
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'ls --color $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'ls --color $realpath'

# ── Ambiente ─────────────────────────────────────────────────────────────────

export EDITOR="$HOME/.local/bin/lvim"
export BROWSER=app.zen_browser.zen
export GOPATH="$HOME/go"
export ANDROID_HOME="$HOME/Android/Sdk"
export NVM_DIR="$HOME/.nvm"
export PKG_CONFIG_PATH="/usr/lib64/pkgconfig:$PKG_CONFIG_PATH"
# export GTK_THEME=Adwaita:dark  # desligado: passava por cima das cores do tema (gtk-4.0/gtk.css)

eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"

# PATH: sem repetições (-U), na ordem de prioridade; pastas que não existem são descartadas
typeset -U path
path=(
  "$HOME/.local/bin"
  "$HOME/.opencode/bin"
  "$HOME/.local/share/bob/nvim-bin"
  "$HOME/.bun/bin"
  "$HOME/.asdf/shims"
  /home/linuxbrew/.linuxbrew/bin
  /home/linuxbrew/.linuxbrew/sbin
  "$HOME/.cargo/bin"
  $path
  "$HOME/.spicetify"
  /usr/local/go/bin
  "$GOPATH/bin"
  "$ANDROID_HOME/emulator"
  "$ANDROID_HOME/platform-tools"
  "$ANDROID_HOME/tools"
  "$ANDROID_HOME/tools/bin"
)
path=($^path(N-/))

# ferramentas que se colocam no PATH sozinhas (node do nvm, deno)
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && . "$NVM_DIR/bash_completion"
[ -s "$HOME/.deno/env" ] && . "$HOME/.deno/env"
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"
path=("$HOME/.local/bin" "$HOME/.deno/bin" $NVM_BIN $path)   # na frente: ~/.local/bin, deno e o node do nvm

# ── Prompt e navegação ───────────────────────────────────────────────────────

eval "$(starship init zsh)"
eval "$(/home/linuxbrew/.linuxbrew/bin/zoxide init --cmd cd zsh)"

# linha em branco depois da saída de cada comando (menos depois de limpar a tela)
autoload -Uz add-zsh-hook
_capturar_ultimo_comando() { ULTIMO_CMD="$1" }
_newline_apos_comando() {
  if [[ -n "$STARSHIP_DURATION" ]]; then
    case "$ULTIMO_CMD" in
      clear|cls|c|/usr/bin/clear) ;;
      *) print ;;
    esac
  fi
}
add-zsh-hook preexec _capturar_ultimo_comando
add-zsh-hook precmd _newline_apos_comando

# ── Funções ──────────────────────────────────────────────────────────────────

# git add + commit + push na main: gacp "mensagem"
gacp() {
  git add -A && git commit -m "$1" && git push -u origin main
}

# cria a pasta (com as intermediárias) e entra nela: mdcd projetos/novo
mdcd() {
  if [ $# -ne 1 ]; then
    echo "uso: mdcd <pasta>" >&2
    return 1
  fi
  mkdir -p -- "$1" && cd -- "$1"
}

# ── Aliases ──────────────────────────────────────────────────────────────────

# shell e terminal
alias zsh='zsh -l'
alias c='/usr/bin/clear'
alias cls='/usr/bin/clear'
alias ls='eza --icons --color always'
alias ll='eza --icons --color always -l'
alias lla='eza --icons --color always -la'
alias lsa='eza --icons --color always -a'
alias bat='bat --paging=always --color=always'
alias fzf='fzf --preview="bat --color=always {}"'
alias gdu='sudo gdu -c -H=false'

# tmux
alias t='tmux'
alias tn='tmux new -s'
alias ta='tmux attach'                      # -t nome
alias tls='tmux ls'
alias tsn='tmux kill-session -t'
alias tsr='tmux kill-server'
alias z='zellij options --theme catppuccin-mocha --pane-frames false'

# git
alias g='git'
alias gs='git status -s'
alias ga='git add'
alias gaa='git add -A'
alias gc='git commit -m'
alias gp='git push'

# editores
alias l='~/.local/bin/lvim'
alias lvim='~/.local/bin/lvim'
alias codi='codium'
alias helix='flatpak run com.helix_editor.Helix'
alias toolbox='jetbrains-toolbox'

# pacotes
alias update='~/.scripts/linux/sysupdate.sh'
alias up='~/.scripts/linux/sysupdate.sh -y'
alias sdnf='sudo dnf'
alias dnfs='sudo dnf search'
alias dnfi='sudo dnf install'
alias dnfr='sudo dnf remove'
alias dnfu='sudo dnf upgrade && flatpak update && brew upgrade'
alias b='brew'
alias bi='brew install'
alias bu='brew update && brew upgrade'
alias sapt='sudo apt'
alias apti='sudo apt install'
alias aptu='sudo apt update && sudo apt upgrade'
alias apts='sudo apt search'
alias yay='yay --color always'
alias uvpip='uv pip install --system --break-system-packages'
alias e='asdf exec'

# containers
alias p='podman'
alias pc='podman-compose'
alias arch='distrobox-enter -n arch --no-workdir -- /usr/bin/zsh'

# ai-memory
alias ai='ai-memory'
alias air='ai-memory run'
alias aic='ai-memory run claude'
alias aioc='ai-memory run opencode'

# outros apps
alias walker='walker --gapplication-service'
alias conky='conky -c ~/.config/conky/mocha.conf'
alias scrots='scrot -s | xsel -i -b'

# ── Ao abrir o terminal ──────────────────────────────────────────────────────

nvibrant -v 600 >> ~/nohup.out

# ── Só desta máquina (segredos, chaves de API) ───────────────────────────────

[ -f ~/.zshrc.local ] && source ~/.zshrc.local
