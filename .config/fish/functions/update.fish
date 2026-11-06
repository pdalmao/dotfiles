function update --description "Synchronise and update all packages across Paru, CachyOS/Arch repos, and Flatpak"
    echo -s (set_color cyan -o) ":: " (set_color normal -o) "Updating system packages (Paru / Pacman / AUR)..." (set_color normal)
    paru -Syu
    
    if command -v flatpak >/dev/null 2>&1
        echo -s (set_color cyan -o) "\n:: " (set_color normal -o) "Updating Flatpak applications & runtimes..." (set_color normal)
        flatpak update -y
    end

    echo -s (set_color green -o) "\n✔ " (set_color normal -o) "All packages and repositories are fully up to date." (set_color normal)
end
