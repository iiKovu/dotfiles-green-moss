function gitdotfiles --description 'Pull, commit, and push dotfile updates'
    echo (set_color --bold blue)'── Dotfiles ──'(set_color normal)
    dotfiles pull
    or begin
        echo "Error: Failed to pull changes"
        return 1
    end

    dotfiles status
    dotfiles add -u
    dotfiles commit -m "Updates from PC"
    or begin
        echo "Error: Failed to commit changes"
        return 1
    end

    dotfiles push
    or begin
        echo "Error: Failed to push changes"
        return 1
    end

    echo (set_color --bold blue)'── Sync-repos ──'(set_color normal)
    ~/Documents/scripts/common/sync-repos.sh
    or begin
        echo "Error: Dotfiles pushed, but some repos failed to sync"
        return 1
    end

    echo "Successfully synced dotfiles!"
end
