#!/bin/bash
# Exercise the normal entry points without modifying the test user's home or host.
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR"

for file in setup.sh quick.sh scripts/*.sh tests/*.sh dotfiles/bash/.bash*; do
    bash -n "$file"
done
glib-compile-schemas --strict --dry-run gnome_extensions
systemd-analyze --user verify systemd/user/set-numlock.service

temp_dir="$(mktemp -d)"
trap 'rm -rf -- "$temp_dir"' EXIT
export HOME="$temp_dir/home"
export XDG_CONFIG_HOME="$HOME/.config"
export GIT_CONFIG_GLOBAL="$HOME/.gitconfig"
export GIT_CONFIG_NOSYSTEM=1
export REPO_DIR
export COMMAND_LOG="$temp_dir/commands.log"

mkdir -p "$HOME/.config" "$temp_dir/bin"
touch "$COMMAND_LOG"

# A pre-existing symlink to Git or Kate settings must become private local data.
printf 'previous rc\n' > "$HOME/.bashrc"
printf '[user]\n\tname = Fixture User\n' > "$temp_dir/gitconfig"
printf '[General]\nexisting setting=true\n' > "$temp_dir/katerc"
ln -s "$temp_dir/gitconfig" "$HOME/.gitconfig"
ln -s "$temp_dir/katerc" "$HOME/.config/katerc"
printf 'unrelated\n' > "$HOME/.config/unrelated"
bash quick.sh
[[ "$HOME/.bashrc" -ef "$REPO_DIR/dotfiles/bash/.bashrc" ]]
[[ "$HOME/.bash_aliases" -ef "$REPO_DIR/dotfiles/bash/.bash_aliases" ]]
[[ ! -L "$HOME/.gitconfig" && ! -L "$HOME/.config/katerc" ]]
[[ "$(git config --global user.name)" == "Fixture User" ]]
[[ "$(git config --global init.defaultBranch)" == main ]]
cmp "$HOME/.config/katerc" "$temp_dir/katerc"
[[ "$(cat "$HOME/.config/unrelated")" == unrelated ]]
backup_dirs=("$HOME"/.ubuntu-setup-backup.*)
[[ "${#backup_dirs[@]}" == 1 ]]
[[ "$(cat "${backup_dirs[0]}/.bashrc")" == "previous rc" ]]
bash quick.sh
backup_dirs=("$HOME"/.ubuntu-setup-backup.*)
[[ "${#backup_dirs[@]}" == 1 ]]

# Fake all privileged and desktop interactions. Unexpected sudo commands fail.
cat > "$temp_dir/bin/sudo" <<'FAKE'
#!/bin/bash
set -eu
printf 'sudo %s\n' "$*" >> "$COMMAND_LOG"
case "$1" in
    apt-get|install) exit 0 ;;
    *) exit 1 ;;
esac
FAKE
cat > "$temp_dir/bin/dconf" <<'FAKE'
#!/bin/bash
printf 'dconf %s\n' "$*" >> "$COMMAND_LOG"
case "$1" in
    dump) echo '[/]' ;;
    load) cat >/dev/null ;;
    *) exit 1 ;;
esac
FAKE
cat > "$temp_dir/bin/gsettings" <<'FAKE'
#!/bin/bash
printf 'gsettings %s\n' "$*" >> "$COMMAND_LOG"
FAKE
cat > "$temp_dir/bin/systemctl" <<'FAKE'
#!/bin/bash
printf 'systemctl %s\n' "$*" >> "$COMMAND_LOG"
FAKE
cat > "$temp_dir/bin/python3" <<'FAKE'
#!/bin/bash
set -eu
[[ "$1" == -m && "$2" == venv ]]
printf 'python3 %s\n' "$*" >> "$COMMAND_LOG"
mkdir -p "$3/bin"
cat > "$3/bin/python" <<'PYTHON'
#!/bin/bash
printf 'venv python %s\n' "$*" >> "$COMMAND_LOG"
PYTHON
cat > "$3/bin/gnome-extensions-cli" <<'GEXT'
#!/bin/bash
set -eu
printf 'gext %s\n' "$*" >> "$COMMAND_LOG"
if [[ "$2" == install ]]; then
    case "$3" in
        putWindow@*) schema=org.gnome.shell.extensions.org-lab21-putwindow.gschema.xml ;;
        wsmatrix@*) schema=org.gnome.shell.extensions.wsmatrix.gschema.xml ;;
        *) exit 1 ;;
    esac
    dir="$HOME/.local/share/gnome-shell/extensions/$3/schemas"
    mkdir -p "$dir"
    cp "$REPO_DIR/gnome_extensions/$schema" "$dir/$schema"
fi
GEXT
chmod +x "$3/bin/python" "$3/bin/gnome-extensions-cli"
FAKE
chmod +x "$temp_dir/bin/"*
export PATH="$temp_dir/bin:$PATH"

# Headless setup should skip all graphical and vendor installation commands.
export HOME="$temp_dir/headless"
export XDG_CONFIG_HOME="$HOME/.config"
export GIT_CONFIG_GLOBAL="$HOME/.gitconfig"
mkdir -p "$HOME"
bash setup.sh --headless --upgrade
[[ -d "$HOME/shared" && -L "$HOME/.bashrc" ]]
[[ ! -e "$HOME/.config/katerc" ]]
grep -q '^sudo apt-get upgrade -y$' "$COMMAND_LOG"
if grep -Eq 'gsettings|dconf|gnome|systemctl|chrome|slack|logind' "$COMMAND_LOG"; then
    echo "Headless setup invoked a desktop operation" >&2
    exit 1
fi
bash setup.sh --headless
printf 'preserve\n' > "$temp_dir/standalone"
export HOME="$temp_dir/skip"
export XDG_CONFIG_HOME="$HOME/.config"
export GIT_CONFIG_GLOBAL="$HOME/.gitconfig"
mkdir -p "$HOME"
cp "$temp_dir/standalone" "$HOME/.bashrc"
bash setup.sh --headless --skip-dotfiles
[[ "$(cat "$HOME/.bashrc")" == preserve && ! -e "$HOME/.gitconfig" ]]

# A desktop install over a simulated graphical session. No vendor downloads.
export HOME="$temp_dir/desktop"
export XDG_CONFIG_HOME="$HOME/.config"
export GIT_CONFIG_GLOBAL="$HOME/.gitconfig"
export DBUS_SESSION_BUS_ADDRESS="unix:path=$temp_dir/fake-bus"
export WAYLAND_DISPLAY=wayland-fake
export XDG_SESSION_TYPE=wayland
mkdir -p "$HOME"
bash setup.sh --skip-vendor-apps
[[ -f "$HOME/.config/katerc" && ! -L "$HOME/.config/katerc" ]]
[[ -f "$HOME/.config/systemd/user/set-numlock.service" ]]
[[ -f "$HOME/.putty/sessions/esp" ]]
grep -q 'systemctl --user enable set-numlock.service' "$COMMAND_LOG"
grep -q 'logind.conf.d/90-ubuntu-setup.conf' "$COMMAND_LOG"
grep -q 'gext --filesystem install putWindow@' "$COMMAND_LOG"
printf 'user PuTTY config\n' > "$HOME/.putty/sessions/esp"
bash setup.sh --skip-vendor-apps
[[ "$(cat "$HOME/.putty/sessions/esp")" == "user PuTTY config" ]]
[[ "$(grep -c 'gext --filesystem install putWindow@' "$COMMAND_LOG")" == 1 ]]

# Verify explicit usage errors.
bash setup.sh --help >/dev/null
bash quick.sh --help >/dev/null
if bash setup.sh --bad-argument >/dev/null 2>&1; then
    echo "Unknown setup argument accepted" >&2
    exit 1
else
    [[ "$?" == 2 ]]
fi
echo "All offline setup checks passed."
