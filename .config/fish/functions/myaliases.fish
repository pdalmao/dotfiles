function myaliases --description "Display a formatted list of all available aliases and functions"
    echo -s (set_color cyan -o) "═══════════════════════════════════════════════════════════════" (set_color normal)
    echo -s (set_color cyan -o) "                    ACTIVE SHELL ALIASES                      " (set_color normal)
    echo -s (set_color cyan -o) "═══════════════════════════════════════════════════════════════" (set_color normal)
    
    echo ""
    echo -s (set_color yellow -o) "[Safety & File Protection]" (set_color normal)
    echo "  rm                 - Prompt before recursive or >3 files deletion (rm -I)"
    echo "  cp / mv / ln       - Interactive prompt before overwriting (-i)"
    
    echo ""
    echo -s (set_color yellow -o) "[Package Management & System Maintenance]" (set_color normal)
    echo "  update             - Multi-repo update (Paru + Arch + AUR + Flatpak)"
    echo "  autoremove         - Search & purge orphan packages from repos & AUR"
    echo "  update-mirrors     - Rate and optimise download mirrors (cachyos-rate-mirrors)"
    echo "  update-grub        - Regenerate GRUB bootloader configuration"
    echo "  please             - Re-run previous command with sudo privileges"
    echo "  backup-now         - Run PC backup to /run/media/pda/HDD/pda-desktop"
    echo "  backup-status      - Check automated daily backup timer & last run status"
    
    echo ""
    echo -s (set_color yellow -o) "[Modern CLI Replacements]" (set_color normal)
    echo "  ls / ll / lt       - eza with icons (list, detail, tree)"
    echo "  tree               - Full directory tree with icons"
    echo "  cat                - bat syntax highlighting without paging"
    echo "  grep               - ripgrep (rg)"
    echo "  find               - fd fast file searching"
    echo "  du                 - ncdu interactive storage explorer"
    echo "  df                 - df -h human-readable filesystem usage"
    echo "  system             - btop interactive system monitor"
    
    echo ""
    echo -s (set_color yellow -o) "[Productivity Utilities & Functions]" (set_color normal)
    echo "  z <dir>            - Smart jump to frequent directory (zoxide)"
    echo "  zi                 - Interactive directory jump with fzf (zoxide)"
    echo "  mkcd <dir>         - Create directory path and cd into it immediately"
    echo "  extract <archive>  - Universal archive unpacker (tar, zip, 7z, zst, rar...)"
    echo "  cheat <cmd>        - Interactive cheat sheet for any command (cheat.sh)"
    echo "  weather [city]     - Terminal ASCII 3-day weather forecast"
    echo "  ports              - Active network ports & listening services (ss -tulpn)"
    echo "  myip               - External / public WAN IP address lookup"
    echo "  wifi               - nmtui network manager"
    
    echo ""
    echo -s (set_color yellow -o) "[Desktop, Hyprland & Dotfiles]" (set_color normal)
    echo "  reload-hypr        - Reload Hyprland configuration"
    echo "  dotfiles           - cd ~/dotfiles"
    echo "  dotstatus          - Git status of dotfiles"
    echo "  dotdiff            - Git diff of dotfiles"
    echo "  dotpush            - Timestamped auto-commit and git push of dotfiles"
    echo "  screenshot         - Hyprland screenshot utility"
    echo "  lock               - Trigger hyprlock screen locker"
    echo "  wallpaper          - Waypaper wallpaper switcher"
    echo "  clock              - Digital terminal clock"
    
    echo ""
    echo -s (set_color yellow -o) "[Git Shortcuts]" (set_color normal)
    echo "  gs                 - git status -sb (compact)"
    echo "  ga / gaa           - git add / git add -A"
    echo "  gc <msg>           - git commit -m"
    echo "  gp / gpl           - git push / git pull"
    echo "  gl                 - git log graphical tree"
    echo "  gdiff              - git diff"
    echo ""
    echo -s (set_color cyan -o) "═══════════════════════════════════════════════════════════════" (set_color normal)
end
