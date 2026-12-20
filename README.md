# Ubuntu setup

Provision an installed Ubuntu 22.04 LTS machine for a development laptop or
a headless development session. The desktop profile configures GNOME, window
tiling and workspaces, laptop lid behavior, desktop applications and engineering
tools. Optional scripts cover project-specific toolchains and laptop preferences.

## Quickstart

Run these commands from your normal account on the intended machine. Clone the
repository to a stable path, because the Bash dotfiles link to this checkout.

```bash
sudo apt-get update
sudo apt-get install -y git
mkdir -p ~/git
git clone https://github.com/afbowen/ubuntu_setup.git ~/git/ubuntu_setup
cd ~/git/ubuntu_setup
bash provision_ubuntu.sh --help
bash provision_ubuntu.sh
```

Desktop setup requires an Ubuntu 22.04 GNOME session (Ubuntu Desktop, amd64 for
the two vendor applications). System package installation and the lid policy use
sudo. Close Kate before applying the desktop dotfiles. The script exits on an
installation error. Correct the error and rerun the same command.

**Log out and back in after setup to activate the GNOME extensions and settings.**
Reboot when convenient to apply the system lid settings.

| Command | Purpose |
| --- | --- |
| `bash provision_ubuntu.sh` | Desktop packages, Chrome and Slack, dotfiles, GNOME settings, lid policy, PuTTY sessions and shared directory. |
| `bash provision_ubuntu.sh --headless` | CLI packages, shell and Git defaults, and shared directory. Suitable over SSH. |
| `bash provision_ubuntu.sh --headless --skip-dotfiles` | CLI packages and directories with the user's existing configuration. |
| `bash provision_ubuntu.sh --skip-vendor-apps` | Desktop setup without the Chrome/Slack downloads. |
| `bash provision_ubuntu.sh --upgrade` | Also upgrade currently installed APT packages. |
| `bash provision_ubuntu.sh --ssh-key` | Also create a missing Ed25519 user key, prompting for a passphrase, and print the public key for manual registration. |
| `bash install_dotfiles.sh` | Install only the portable dotfiles (no sudo; requires Git and, for Kate, `libkf5config-bin`). Use `--headless` for shell and Git defaults only. |

Options can be combined. `--skip-dotfiles` works with either profile. Success
returns 0, invalid options return 2, and setup failures return a nonzero status.

The default APT sources provide the Ubuntu packages. Chrome's existing stable
download URL is rolling, Slack is pinned to the branch's original 4.41.96
release, and the GNOME extension manager is pinned to 0.10.5. Vendor downloads
require network access and are subject to upstream availability. Use
`--skip-vendor-apps` when managing those applications separately. The GNOME
extensions are selected by the manager for the installed GNOME Shell version.
The checked-in schema customizations came from the Ubuntu 22.04 GNOME 42 setup.
After a major GNOME or extension upgrade, review the schema changes before
running the desktop profile again.

## Repository layout

```text
provision_ubuntu.sh   Machine provisioning
install_dotfiles.sh   Per-user Bash, Git and Kate preferences
config/
    gnome/            Extension schemas and dconf keyboard shortcuts
    putty/            Sample serial sessions
    systemd/          System lid policy and user login unit
dotfiles/             Bash links and Git/Kate configuration templates
scripts/              Optional installers and provisioning helpers
tests/                Offline checks and acceptance status
docs/                 Private configuration example and provisioning notes
```

## Dotfiles and private configuration

- `dotfiles/bash` contains the Bash startup and generic shell, Git, ESP and CAN
  helpers. `install_dotfiles.sh` links the two exact files and backs up conflicts under
  `~/.ubuntu-setup-backup.*`.
- Git defaults to `main` for new repositories. The installer sets that preference
  in the user's Git configuration, leaving other existing settings in place.
  Configure your own `user.name` and `user.email` with Git.
- Kate applies the preference template on every desktop setup. The installer
  uses KDE's configuration tools to update the managed keys while retaining
  local search history, runtime window geometry and other unmanaged settings.
  It backs up previous values when preferences change, including configurations
  reached through a legacy symlink. Close Kate before running
  `bash install_dotfiles.sh`, then open it to apply the theme, line numbers, indentation,
  word wrap and printing preferences.
- Put private shell values, host/device aliases, and overrides in
  `~/.config/ubuntu-setup/bash-local` (or under `$XDG_CONFIG_HOME`).
  See [the example](docs/bash-local.example). The shared Bash startup sources it
  on interactive login. Restrict its permissions with `chmod 600`.
- Existing deployments that linked `~/.gitconfig` and
  `~/.config/katerc` into the old checkout should save copies of their
  current configuration before switching revisions. `install_dotfiles.sh` detaches
  surviving legacy symlinks into regular local files.

Browser, SSH, device and project actions in the shell helpers run only when
you invoke the corresponding commands. For project-specific dependencies
(e.g. Docker, AWS CLI, cantools, Draw.io, vendor programmer tools), use the
relevant project's setup instructions. Python projects should use isolated
environments.

## GNOME desktop

The desktop profile installs the two extensions below and compiles the
repository's customized schemas. It also sets the dark theme, window buttons,
dock favorites and Num Lock preference. On Wayland it enables a user unit for
Num Lock at graphical login. On X11 it uses `numlockx`.

| Extension | Purpose |
| --- | --- |
| Put Windows (`putWindow@clemens.lab21.org`) | Keyboard-based tiling, including Super+W/A/S/D. |
| Workspace Matrix (`wsmatrix@martin.zurowietz.de`) | Two-dimensional workspaces. |

The files in `config/gnome/keybindings/` modify the stock shortcuts to avoid conflicts
with Put Windows. Super+A and Super+S are freed from the application view and
overview, Super+D is freed from Show Desktop (Ctrl+Super+D remains), and the
dock shortcut is reassigned to Super+backtick. The desktop profile applies
these preferences on each run and saves the preceding GNOME settings and
extension schemas under `~/.ubuntu-setup-gnome.*`.

## Optional tools

Run each script individually from your normal user account unless indicated.
Each tool installs or configures its own prerequisites; the main setup does
not flash devices, change CAN state or configure a project-specific SDK.

| Command | Effect |
| --- | --- |
| `bash scripts/install_python_venv_3_10.sh` | Install Ubuntu's Python 3.10, headers and venv support. |
| `bash scripts/create_gui_venv.sh` | Create/update `~/venv/gui_venv` with Python 3.10 and the [pinned GUI requirements](scripts/gui_requirements.txt). Activate with `gvenv` or source the venv. Move an old Python 3.7 venv aside before migrating. |
| `bash scripts/install_python_venv_3_7.sh` | Legacy Python 3.7 projects only, using the deadsnakes PPA. Python 3.7 is end-of-life and availability depends on the PPA. |
| `bash scripts/install_esp_arduino.sh` | Install Arduino CLI 1.2.2 with its release checksum if absent, ESP32 core 2.0.6, and serial support. It retains an existing CLI and adds the user to `dialout`. Log out and back in. |
| `bash scripts/install_esp_idf.sh [tag-or-branch]` | Install ESP-IDF at `~/esp/esp-idf` (default v6.0 on a new checkout) and its host/toolchain dependencies. Existing installations keep their checkout. Activate via `get_idf` or source `~/esp/esp-idf/export.sh`. |
| `bash scripts/setup_legacy_screenshot.sh` | Install the classic screenshot tool and add its launcher to GNOME favorites. |
| `bash scripts/force_numlock.sh` | Set the GNOME Num Lock preference. |
| `bash scripts/wayland_numlock.sh` | Install and enable the graphical-session Num Lock user unit. |
| `sudo bash scripts/set_deep_suspend.sh` | Configure GRUB to use deep suspend after checking hardware support. Reboot separately and verify with `cat /sys/power/mem_sleep`. |

Arduino shell commands `cpl`, `upl` and `xc` default to an ESP32-C3 with
USB CDC enabled and `/dev/ttyACM0`. Set `port` in local shell configuration
for a different serial port. Pass an optional board FQBN as the second
argument. The other numbered commands use `port1` and `port2`. A successful
upload launches a serial monitor. PuTTY's sample sessions are copied only if
missing. To migrate an older setup that created world-writable USB rules,
inspect `/etc/udev/rules.d/50-myusb.rules` and remove the legacy rules if they are
owned by this old installer and no longer needed.

## Verification and recovery

Run the offline verification from a clean Ubuntu 22.04 checkout as a regular
user. The checks use the KDE configuration tools (`libkf5config-bin`) and
`glib-compile-schemas` (`libglib2.0-bin`), installed by the desktop profile.

```bash
bash tests/smoke.sh
```

It exercises command parsing, dotfile installation and reruns in temporary
homes, the headless and GNOME provisioning paths using fake privileged and
desktop commands, Bash syntax, schema compilation and the user unit.
Real package downloads, GNOME session behavior, toolchain installations,
reboot, suspend, and physical hardware require an authorized target and
separate verification. The [test status](tests/README.md) records the
scope of the available checks.

To reverse changes on a provisioned machine:

- Restore the previous Bash or Kate files from the printed backup directory.
  Remove only the Bash symlinks created by this repository before restoring
  those shell files. Close Kate before restoring its backed-up `katerc`.
  Git and Kate maintain regular local configuration files.
- Inspect the GNOME snapshot in the printed GNOME backup directory. Use
  `dconf load /org/gnome/ < path/to/gnome.conf` to restore previous recorded
  values and the schema backups to restore the matching extension files,
  followed by `glib-compile-schemas` in the extension schema directory.
- Disable the Num Lock unit with `systemctl --user disable set-numlock.service`,
  remove its file under `~/.config/systemd/user/` and reload the user manager.
- Remove the installer-owned `/etc/systemd/logind.conf.d/90-ubuntu-setup.conf`
  and reboot to restore the previous lid behavior.
- Remove the installer-owned
  `/etc/default/grub.d/99-ubuntu-setup-deep-suspend.cfg`, run
  `sudo update-grub`, and reboot to undo the deep suspend setting.
- Use the relevant package manager to remove software you installed solely
  for this profile. Existing packages, user SSH keys, and toolchain caches may
  also be used by other projects and need an individual removal decision.

## Provisioning approach

This repository uses Bash and the existing Ubuntu package manager for the
small personal post-install workflow. The default desktop profile needs an
active GNOME session. The independent headless profile supports SSH. The
engineering standards recommend Ansible for repeatable host provisioning when
it fits the environment. Retaining the existing script interfaces for this
reconciliation avoids a simultaneous migration of all the optional tools.

See [provisioning standards findings](docs/provisioning-standards.md) for
candidate common conventions across laptops, servers and engineering hosts.
The [quick reference](docs/git-quick-reference.md) follows the shared Git workflow.
