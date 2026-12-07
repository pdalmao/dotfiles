function update --description "Synchronise and update all packages across Paru, CachyOS/Arch repos, and Flatpak"
    echo -s (set_color cyan -o) ":: " (set_color normal -o) "Updating system packages (Paru / Pacman / AUR)..." (set_color normal)
    paru -Syu --skipreview $argv; or return $status

    if command -q flatpak
        echo ""
        echo -s (set_color cyan -o) ":: " (set_color normal -o) "Updating Flatpak applications & runtimes..." (set_color normal)
        flatpak update -y; or return $status
    end

    echo ""
    echo -s (set_color green -o) "✔ " (set_color normal -o) "All packages and repositories are fully up to date." (set_color normal)
end
