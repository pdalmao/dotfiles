function autoremove --description "Check and remove orphan packages across official repos and AUR"
    echo -s (set_color cyan -o) ":: " (set_color normal -o) "Checking for orphan packages (Official & AUR via Paru)..." (set_color normal)
    set -l orphans (paru -Qtdq)
    if test -n "$orphans"
        echo -s (set_color yellow) "Found " (count $orphans) " orphan package(s):" (set_color normal)
        for pkg in $orphans
            echo "  - $pkg"
        end
        echo ""
        paru -Rns $orphans
    else
        echo -s (set_color green) "✔ No orphan packages found." (set_color normal)
    end
end
