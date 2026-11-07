# =============================================================================
# Zsh Main Loader (~/.zshrc)
# Loads modular files from ~/.config/zshrc/ in numerical order:
#   00-init          -> Environment variables & PATH
#   10-aliases       -> Shell aliases
#   20-customization -> Oh-My-Zsh plugins, history, FZF & Oh-My-Posh prompt
#   30-autostart     -> Interactive terminal startup (fastfetch)
# =============================================================================

for f in ~/.config/zshrc/*; do
    if [ ! -d "$f" ]; then
        source "$f"
    fi
done

if [ -f ~/.zshrc_custom ]; then
    source ~/.zshrc_custom
fi


# Added by Antigravity CLI installer
export PATH="/home/pda/.local/bin:$PATH"
