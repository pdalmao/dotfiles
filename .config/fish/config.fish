
# TheFuck interactive command correction
if command -v thefuck >/dev/null 2>&1
    thefuck --alias | source
end

# Zoxide smarter directory jumper
if command -v zoxide >/dev/null 2>&1
    zoxide init fish | source
end
