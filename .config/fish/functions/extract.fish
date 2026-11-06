function extract --description "Extract any archive automatically based on file extension"
    if test (count $argv) -eq 0
        echo "Usage: extract <archive_file>"
        return 1
    end

    for file in $argv
        if test -f "$file"
            switch $file
                case '*.tar.bz2' '*.tbz2'
                    tar xjf "$file"
                case '*.tar.gz' '*.tgz'
                    tar xzf "$file"
                case '*.tar.xz' '*.txz'
                    tar xJf "$file"
                case '*.tar.zst'
                    tar --zstd -xf "$file"
                case '*.bz2'
                    bunzip2 "$file"
                case '*.rar'
                    unrar x "$file"
                case '*.gz'
                    gunzip "$file"
                case '*.tar'
                    tar xf "$file"
                case '*.zip'
                    unzip "$file"
                case '*.Z'
                    uncompress "$file"
                case '*.7z'
                    7z x "$file"
                case '*'
                    echo -s (set_color red) "Error: " (set_color normal) "Cannot extract '$file' (unsupported archive format)"
            end
        else
            echo -s (set_color red) "Error: " (set_color normal) "'$file' is not a valid file"
        end
    end
end
