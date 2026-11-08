function backup-status --description "Check automated daily backup timer and last run status"
    systemctl --user status pc-backup.timer pc-backup.service $argv
end
