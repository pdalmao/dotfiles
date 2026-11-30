# -----------------------------------------------------
# AUTOSTART
# -----------------------------------------------------

# Skip fastfetch in the drop-down quick terminal or nested subshells for instant spawns
if status is-interactive
    and command -q fastfetch
    and not set -q KITTY_DROPTERM
    and test "$SHLVL" -le 1
    fastfetch -l none
end
