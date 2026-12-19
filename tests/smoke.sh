#!/bin/bash
# Exercise the normal entry points without modifying the test user's home or host.
set -euo pipefail
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_DIR"

for file in provision_ubuntu.sh install_dotfiles.sh setup.sh quick.sh scripts/*.sh tests/*.sh dotfiles/bash/.bash*; do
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

# The fixture home is isolated from Kate running in the operator's session.
cat > "$temp_dir/bin/pgrep" <<'FAKE'
#!/bin/bash
[[ "${KATE_RUNNING_FOR_TEST:-false}" == true ]]
FAKE
chmod +x "$temp_dir/bin/pgrep"
export PATH="$temp_dir/bin:$PATH"

# A pre-existing symlink to Git or Kate settings must become private local data.
printf 'previous rc\n' > "$HOME/.bashrc"
printf '[user]\n\tname = Fixture User\n' > "$temp_dir/gitconfig"
cat > "$temp_dir/katerc" <<'KATE'
[General]
existing setting=true

[KTextEditor View]
Line Numbers=false
Dynamic Word Wrap=true

[KTextEditor Renderer]
Color Theme=Breeze Light

[KTextEditor::Search]
Search History=local-fixture-history

[Printing][HeaderFooter]
FooterEnabled=false
KATE
ln -s "$temp_dir/gitconfig" "$HOME/.gitconfig"
ln -s "$temp_dir/katerc" "$HOME/.config/katerc"
printf 'unrelated\n' > "$HOME/.config/unrelated"
bash install_dotfiles.sh
[[ "$HOME/.bashrc" -ef "$REPO_DIR/dotfiles/bash/.bashrc" ]]
[[ "$HOME/.bash_aliases" -ef "$REPO_DIR/dotfiles/bash/.bash_aliases" ]]
[[ ! -L "$HOME/.gitconfig" && ! -L "$HOME/.config/katerc" ]]
[[ "$(git config --global user.name)" == "Fixture User" ]]
[[ "$(git config --global init.defaultBranch)" == main ]]
# The managed settings should be applied even to an existing Kate config.
[[ "$(kreadconfig5 --file "$HOME/.config/katerc" --group General --key 'existing setting')" == true ]]
[[ "$(kreadconfig5 --file "$HOME/.config/katerc" --group 'KTextEditor View' --key 'Line Numbers')" == true ]]
[[ "$(kreadconfig5 --file "$HOME/.config/katerc" --group 'KTextEditor View' --key 'Dynamic Word Wrap')" == false ]]
[[ "$(kreadconfig5 --file "$HOME/.config/katerc" --group 'KTextEditor Renderer' --key 'Color Theme')" == 'Breeze Dark' ]]
[[ "$(kreadconfig5 --file "$HOME/.config/katerc" --group 'KTextEditor Document' --key 'Indentation Width')" == 4 ]]
[[ "$(kreadconfig5 --file "$HOME/.config/katerc" --group 'KTextEditor::Search' --key 'Search History')" == local-fixture-history ]]
[[ "$(kreadconfig5 --file "$HOME/.config/katerc" --group Printing --group HeaderFooter --key FooterEnabled)" == true ]]
[[ "$(cat "$HOME/.config/unrelated")" == unrelated ]]
backup_dirs=("$HOME"/.ubuntu-setup-backup.*)
[[ "${#backup_dirs[@]}" == 1 ]]
[[ "$(cat "${backup_dirs[0]}/.bashrc")" == "previous rc" ]]
cmp "${backup_dirs[0]}/katerc" "$temp_dir/katerc"
bash quick.sh
backup_dirs=("$HOME"/.ubuntu-setup-backup.*)
[[ "${#backup_dirs[@]}" == 1 ]]

# Apply the template again after a regular local config is customized.
kwriteconfig5 --file "$HOME/.config/katerc" --group 'KTextEditor View' --key 'Line Numbers' false
kwriteconfig5 --file "$HOME/.config/katerc" --group 'KTextEditor::Search' --key 'Search History' 'new-local-history'
bash install_dotfiles.sh
[[ "$(kreadconfig5 --file "$HOME/.config/katerc" --group 'KTextEditor View' --key 'Line Numbers')" == true ]]
[[ "$(kreadconfig5 --file "$HOME/.config/katerc" --group 'KTextEditor::Search' --key 'Search History')" == new-local-history ]]
backup_dirs=("$HOME"/.ubuntu-setup-backup.*)
[[ "${#backup_dirs[@]}" == 2 ]]

# Running Kate can overwrite its configuration when it exits.
if KATE_RUNNING_FOR_TEST=true bash install_dotfiles.sh >/dev/null 2>&1; then
    echo "Setup accepted a running Kate instance" >&2
    exit 1
fi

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

# Headless setup should skip all graphical and vendor installation commands.
export HOME="$temp_dir/headless"
export XDG_CONFIG_HOME="$HOME/.config"
export GIT_CONFIG_GLOBAL="$HOME/.gitconfig"
mkdir -p "$HOME"
bash provision_ubuntu.sh --headless --upgrade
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
bash provision_ubuntu.sh --headless --skip-dotfiles
[[ "$(cat "$HOME/.bashrc")" == preserve && ! -e "$HOME/.gitconfig" ]]

# A desktop install over a simulated graphical session. No vendor downloads.
export HOME="$temp_dir/desktop"
export XDG_CONFIG_HOME="$HOME/.config"
export GIT_CONFIG_GLOBAL="$HOME/.gitconfig"
export DBUS_SESSION_BUS_ADDRESS="unix:path=$temp_dir/fake-bus"
export WAYLAND_DISPLAY=wayland-fake
export XDG_SESSION_TYPE=wayland
mkdir -p "$HOME"
desktop_output="$(bash provision_ubuntu.sh --skip-vendor-apps)"
printf '%s\n' "$desktop_output"
grep -Fxq "Log out and back in to activate the GNOME extensions and settings." <<< "$desktop_output"
[[ -f "$HOME/.config/katerc" && ! -L "$HOME/.config/katerc" ]]
[[ -f "$HOME/.config/systemd/user/set-numlock.service" ]]
[[ -f "$HOME/.putty/sessions/esp" ]]
grep -q 'systemctl --user enable set-numlock.service' "$COMMAND_LOG"
grep -q 'logind.conf.d/90-ubuntu-setup.conf' "$COMMAND_LOG"
grep -q 'gext --filesystem install putWindow@' "$COMMAND_LOG"
printf 'user PuTTY config\n' > "$HOME/.putty/sessions/esp"
bash provision_ubuntu.sh --skip-vendor-apps
[[ "$(cat "$HOME/.putty/sessions/esp")" == "user PuTTY config" ]]
[[ "$(grep -c 'gext --filesystem install putWindow@' "$COMMAND_LOG")" == 1 ]]

# Verify explicit usage errors.
[[ "$(bash setup.sh --help)" == "$(bash provision_ubuntu.sh --help)" ]]
[[ "$(bash quick.sh --help)" == "$(bash install_dotfiles.sh --help)" ]]
if bash provision_ubuntu.sh --bad-argument >/dev/null 2>&1; then
    echo "Unknown setup argument accepted" >&2
    exit 1
else
    [[ "$?" == 2 ]]
fi
echo "All offline setup checks passed."
