# =============================================================================
# Bash Main Loader (~/.bashrc)
# Loads modular files from ~/.config/bashrc/ in numerical order:
#   00-init          -> Environment variables & PATH
#   10-aliases       -> Shell aliases
#   20-customization -> Oh-My-Posh prompt
#   30-autostart     -> Interactive terminal startup (fastfetch)
# =============================================================================

for f in ~/.config/bashrc/*; do
    if [ ! -d "$f" ]; then
        source "$f"
    fi
done

if [ -f ~/.bashrc_custom ]; then
    source ~/.bashrc_custom
fi


# Added by Antigravity CLI installer
export PATH="/home/pda/.local/bin:$PATH"
