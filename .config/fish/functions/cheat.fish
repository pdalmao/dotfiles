function cheat --description "Fetch quick interactive cheat sheets for commands"
    if test (count $argv) -eq 0
        echo "Usage: cheat <command_name>"
        return 1
    end
    curl -s "https://cheat.sh/$argv[1]" | bat --paging=auto --style=plain
end
