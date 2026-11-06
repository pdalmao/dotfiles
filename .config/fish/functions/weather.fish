function weather --description "Display weather forecast in terminal"
    set -l loc (test (count $argv) -gt 0; and echo $argv[1]; or echo "")
    curl -s "https://wttr.in/$loc"
end
