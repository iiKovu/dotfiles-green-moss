function gitdotfiles --description 'Commit, pull, and push dotfile updates'
    set -l machine (path basename (readlink ~/.config/machine))
    if test -z "$machine"
        echo "Error: ~/.config/machine is missing"
        return 1
    end

    # Same-line conflicts: mine or theirs
    set -l strategy
    switch "$argv[1]"
        case mine
            set strategy -X ours
        case theirs
            set strategy -X theirs
    end

    echo (set_color --bold blue)'── Dotfiles ──'(set_color normal)
    dotfiles -C ~ add -u
    dotfiles status
    if not dotfiles diff --cached --quiet
        dotfiles commit -m "Updates from $machine"
        or begin
            echo "Error: Failed to commit changes"
            return 1
        end
    end

    dotfiles pull --no-rebase --no-edit $strategy
    or begin
        set -l conflicts (dotfiles -C ~ diff --name-only --diff-filter=U)
        if test -n "$conflicts"
            dotfiles merge --abort
            echo "Error: Both machines changed the same lines in:"
            printf '  %s\n' $conflicts
            echo "Run 'gitdotfiles mine' to keep this machine's lines, or 'gitdotfiles theirs' for the other's"
        else
            echo "Error: Failed to pull changes"
        end
        return 1
    end

    dotfiles push
    or begin
        echo "Error: Failed to push changes"
        return 1
    end

    if test "$machine" = pc
        echo (set_color --bold blue)'── Sync-repos ──'(set_color normal)
        ~/Documents/scripts/common/sync-repos.sh
        or begin
            echo "Error: Dotfiles pushed, but some repos failed to sync"
            return 1
        end
    end

    echo "Successfully synced dotfiles!"
end
