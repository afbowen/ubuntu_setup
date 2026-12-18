#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$SCRIPT_DIR/dotfiles"

usage() {
    echo "Usage: bash quick.sh [--headless]"
    echo "Install portable Bash/Git defaults and, on a desktop, Kate defaults."
}

headless=false
case "${1:-}" in
    --help|-h) usage; exit 0 ;;
    --headless) headless=true ;;
    "") ;;
    *) usage >&2; exit 2 ;;
esac
if (( $# > 1 )); then
    usage >&2
    exit 2
fi
if (( EUID == 0 )); then
    echo "Run quick.sh as the intended desktop or SSH user." >&2
    exit 1
fi

kate_config="${XDG_CONFIG_HOME:-$HOME/.config}/katerc"
git_config="${GIT_CONFIG_GLOBAL:-$HOME/.gitconfig}"
sources=("$DOTFILES_DIR/bash/.bashrc" "$DOTFILES_DIR/bash/.bash_aliases" "$DOTFILES_DIR/git/.gitconfig")
targets=("$HOME/.bashrc" "$HOME/.bash_aliases" "$git_config")
if ! $headless; then
    sources+=("$DOTFILES_DIR/kate/.config/katerc")
    targets+=("$kate_config")
fi
for source in "${sources[@]}"; do
    if [[ ! -f "$source" ]]; then
        echo "Missing configuration template $source" >&2
        exit 1
    fi
done
for target in "${targets[@]}"; do
    if [[ -d "$target" ]]; then
        echo "Cannot replace directory $target with a dotfile." >&2
        exit 1
    fi
done

backup_dir=""
backup_file() {
    local target="$1" name="$2"
    if [[ -z "$backup_dir" ]]; then
        backup_dir="$(mktemp -d "$HOME/.ubuntu-setup-backup.XXXXXX")"
        echo "Saving previous dotfiles in $backup_dir"
    fi
    mv -- "$target" "$backup_dir/$name"
}

# Manage exact shell files, avoiding Stow's directory folding and .config moves.
for file in .bashrc .bash_aliases; do
    source="$DOTFILES_DIR/bash/$file"
    target="$HOME/$file"
    if [[ -L "$target" && "$target" -ef "$source" ]]; then
        continue
    fi
    if [[ -e "$target" || -L "$target" ]]; then
        backup_file "$target" "$file"
    fi
    if ! ln -s -- "$source" "$target"; then
        if [[ -n "$backup_dir" && ( -e "$backup_dir/$file" || -L "$backup_dir/$file" ) ]]; then
            mv -- "$backup_dir/$file" "$target"
        fi
        exit 1
    fi
    echo "Linked $target"
done

# Git and Kate write to their own configuration files. Keep those files local.
# Detach existing legacy symlinks by retaining their current contents.
detach_config() {
    local target="$1" default="$2" name="$3" temporary
    if [[ -L "$target" ]]; then
        temporary="$(mktemp "$(dirname "$target")/ubuntu-setup.XXXXXX")"
        if [[ -f "$target" ]]; then
            cp --dereference -- "$target" "$temporary"
        else
            cp -- "$default" "$temporary"
        fi
        backup_file "$target" "$name"
        mv -- "$temporary" "$target"
    fi
}

mkdir -p "$(dirname "$git_config")"
detach_config "$git_config" "$DOTFILES_DIR/git/.gitconfig" gitconfig
git config --global init.defaultBranch main

if ! $headless; then
    mkdir -p "$(dirname "$kate_config")"
    detach_config "$kate_config" "$DOTFILES_DIR/kate/.config/katerc" katerc
    if [[ ! -e "$kate_config" ]]; then
        cp -- "$DOTFILES_DIR/kate/.config/katerc" "$kate_config"
        echo "Installed Kate defaults"
    fi
fi
