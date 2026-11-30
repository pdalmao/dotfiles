# -----------------------------------------------------
# INIT
# -----------------------------------------------------

set -g fish_greeting ""

# -----------------------------------------------------
# Exports
# -----------------------------------------------------
set -gx EDITOR nvim

fish_add_path -g /usr/lib/ccache/bin
fish_add_path -g $HOME/.cargo/bin
fish_add_path -g $HOME/.local/bin
