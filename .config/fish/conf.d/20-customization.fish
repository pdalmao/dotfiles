# -----------------------------------------------------
# CUSTOMISATION
# -----------------------------------------------------

if status is-interactive; and command -q oh-my-posh
    oh-my-posh init fish --config "$HOME/.config/ohmyposh/zen.toml" | source
end
