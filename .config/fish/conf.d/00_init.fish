# -----------------------------------------------------
# INIT
# -----------------------------------------------------

set -g fish_greeting ""

# -----------------------------------------------------
# Exports
# -----------------------------------------------------
set -gx EDITOR nvim

fish_add_path /usr/lib/ccache/bin
fish_add_path $HOME/.cargo/bin
fish_add_path $HOME/.local/bin
