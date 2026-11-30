if status is-interactive
    # Lazy-load TheFuck on first use (saves ~87ms on every terminal startup)
    if command -q thefuck
        function fuck --description "Correct previous console command"
            thefuck --alias | source
            fuck $argv
        end
    end

    # Zoxide smarter directory jumper
    if command -q zoxide
        zoxide init fish | source
    end

    # Atuin fuzzy cross-session shell history (Ctrl+R; preserves normal Up arrow)
    if command -q atuin
        atuin init fish --disable-up-arrow | source
    end
end
