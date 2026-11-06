
# TheFuck interactive command correction
if command -v thefuck >/dev/null 2>&1
    thefuck --alias | source
end

# Linuxbrew environment
if test -x /home/linuxbrew/.linuxbrew/bin/brew
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
end
