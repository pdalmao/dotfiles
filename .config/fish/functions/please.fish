function please --description "Reruns the previous command with sudo privileges"
    set -l last_cmd $history[1]
    if test -n "$last_cmd"
        echo -s (set_color cyan) "➜ sudo " (set_color normal) "$last_cmd"
        eval sudo $last_cmd
    else
        echo "No previous command found in history."
    end
end
