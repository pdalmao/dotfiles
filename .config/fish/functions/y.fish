# Yazi terminal file manager wrapper that changes the shell cwd on exit
function y --description "Open Yazi file manager and cd into selected directory on exit"
    if not command -q yazi
        echo "yazi is not installed (sudo pacman -S yazi)" >&2
        return 1
    end
    set -l tmp (mktemp -t "yazi-cwd.XXXXXX")
    command yazi $argv --cwd-file="$tmp"
    if set -l cwd (command cat -- "$tmp"); and [ -n "$cwd" ]; and [ "$cwd" != "$PWD" ]
        builtin cd -- "$cwd"
    end
    rm -f -- "$tmp"
end
