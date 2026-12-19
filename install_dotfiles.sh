#!/bin/bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="$SCRIPT_DIR/dotfiles"

usage() {
    echo "Usage: bash install_dotfiles.sh [--headless]"
    echo "Install portable Bash/Git defaults and, on a desktop, Kate preferences."
    echo "Close Kate before running desktop setup. Git and KDE configuration tools are required."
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
    echo "Run install_dotfiles.sh as the intended desktop or SSH user." >&2
    exit 1
fi

kate_config="${XDG_CONFIG_HOME:-$HOME/.config}/katerc"
git_config="${GIT_CONFIG_GLOBAL:-$HOME/.gitconfig}"
sources=("$DOTFILES_DIR/bash/.bashrc" "$DOTFILES_DIR/bash/.bash_aliases" "$DOTFILES_DIR/git/.gitconfig")
targets=("$HOME/.bashrc" "$HOME/.bash_aliases" "$git_config")
if ! $headless; then
    if ! command -v kreadconfig5 >/dev/null || ! command -v kwriteconfig5 >/dev/null; then
        echo "Kate preferences require libkf5config-bin. Install it or run provision_ubuntu.sh first." >&2
        exit 1
    fi
    if pgrep -u "$EUID" -x kate >/dev/null; then
        echo "Close Kate before applying its preferences, then rerun install_dotfiles.sh." >&2
        exit 1
    fi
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
ensure_backup_dir() {
    if [[ -z "$backup_dir" ]]; then
        backup_dir="$(mktemp -d "$HOME/.ubuntu-setup-backup.XXXXXX")"
        echo "Saving previous dotfiles in $backup_dir"
    fi
}
backup_file() {
    local target="$1" name="$2"
    ensure_backup_dir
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

# Git writes to its own configuration file. Detach a legacy symlink by
# retaining its current contents.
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
    kate_template="$DOTFILES_DIR/kate/.config/katerc"
    mkdir -p "$(dirname "$kate_config")"
    kate_staged="$(mktemp "$(dirname "$kate_config")/ubuntu-setup-kate.XXXXXX")"
    trap 'rm -f -- "$kate_staged"' EXIT

    if [[ -f "$kate_config" ]]; then
        # Apply only keys from the template using KDE's native configuration
        # tools. This preserves local history and any unmanaged preferences.
        cp --dereference -- "$kate_config" "$kate_staged"
        groups=()
        while IFS= read -r line || [[ -n "$line" ]]; do
            case "$line" in
                \[*\])
                    groups=()
                    group="${line#\[}"
                    while [[ "$group" == *']'* ]]; do
                        groups+=(--group "${group%%]*}")
                        group="${group#*]}"
                        group="${group#\[}"
                    done
                    ;;
                *=*)
                    key="${line%%=*}"
                    value="$(kreadconfig5 --file "$kate_template" "${groups[@]}" --key "$key")"
                    kwriteconfig5 --file "$kate_staged" "${groups[@]}" --key "$key" -- "$value"
                    ;;
            esac
        done < "$kate_template"

        if [[ ! -L "$kate_config" ]] && cmp -s "$kate_staged" "$kate_config"; then
            echo "Kate preferences already applied"
            exit 0
        fi
        ensure_backup_dir
        cp --dereference -- "$kate_config" "$backup_dir/katerc"
    else
        if [[ -L "$kate_config" ]]; then
            backup_file "$kate_config" katerc
        fi
        cp -- "$kate_template" "$kate_staged"
    fi

    # Rename the staged file over the target (including old symlinks). Kate
    # writes to this private file after setup instead of the repository.
    mv -T -- "$kate_staged" "$kate_config"
    echo "Applied Kate preferences. Open Kate to use them."
fi
