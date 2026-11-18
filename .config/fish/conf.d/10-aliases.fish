# -----------------------------------------------------
# ALIASES (Fish Shell)
# -----------------------------------------------------

# -----------------------------------------------------
# Safety Guards & Confirmations
# -----------------------------------------------------
alias rm='rm -I'                  # Prompts once if removing more than 3 files or recursive (-r)
alias cp='cp -i'                  # Prompts before overwriting existing destination files
alias mv='mv -i'                  # Prompts before overwriting existing destination files
alias ln='ln -i'                  # Prompts before overwriting existing link destinations

# -----------------------------------------------------
# General & Navigation
# -----------------------------------------------------
alias c='clear'
alias nf='fastfetch'
alias pf='fastfetch'
alias ff='fastfetch'
alias ls='eza -a --icons=always'
alias ll='eza -al --icons=always'
alias lt='eza -a --tree --level=1 --icons=always'
alias tree='eza --tree --icons=always'
alias cat='bat --paging=never --style=plain'
alias grep='rg'
alias find='fd'
alias v='$EDITOR'
alias vim='$EDITOR'
alias shutdown='systemctl poweroff'
alias reboot='systemctl reboot'
alias wifi='nmtui'
alias ports='sudo ss -tulpn'
alias myip='curl -s ifconfig.me; echo'
alias df='df -h'
alias du='ncdu'

# Quick parent directory jumps
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# -----------------------------------------------------
# Hyprland & Desktop Utilities
# -----------------------------------------------------
alias screenshot='~/.config/hypr/scripts/screenshot.sh'
alias filemanager='nautilus --new-window'
alias lock='hyprlock'
alias clock='tty-clock -c -C 6'
alias system='btop'
alias wallpaper='waypaper'
alias reload-hypr='hyprctl reload'

# -----------------------------------------------------
# Dotfiles Management
# -----------------------------------------------------
alias dotfiles='cd ~/dotfiles'
alias dotstatus='git -C ~/dotfiles status -s'
alias dotdiff='git -C ~/dotfiles diff'
alias dotpush='git -C ~/dotfiles add -A && git -C ~/dotfiles commit -m "Update dotfiles ($(date +%Y-%m-%d\ %H:%M))" && git -C ~/dotfiles push'
alias revert-gpu-opts='~/.config/hypr/scripts/revert-gpu-opts.sh'

# -----------------------------------------------------
# Git Shortcuts
# -----------------------------------------------------
alias gs='git status -sb'
alias ga='git add'
alias gaa='git add -A'
alias gc='git commit -m'
alias gp='git push'
alias gpl='git pull'
alias gst='git stash'
alias gsp='git stash; git pull'
alias gfo='git fetch origin'
alias gcheck='git checkout'
alias gcredential='git config credential.helper store'
alias gl='git log --oneline --graph --decorate -n 15'
alias gdiff='git diff'

# -----------------------------------------------------
# System Maintenance & Package Management
# -----------------------------------------------------
alias update-mirrors='sudo cachyos-rate-mirrors'
alias backup-now='~/.config/hypr/scripts/pc-backup.sh'
alias backup-status='systemctl --user status pc-backup.timer pc-backup.service'
