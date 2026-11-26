function weather --description "Display weather forecast in terminal"
    set -l loc $argv[1]
    curl -fsSL "https://wttr.in/$loc"
end
