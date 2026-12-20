# Verification status

Run `bash tests/smoke.sh` from a regular-user Ubuntu 22.04 checkout.

## Offline coverage

- provision_ubuntu.sh option parsing and headless/desktop command plans with fakes
- install_dotfiles.sh isolated home, personal config preservation, Kate preference
  updates against existing and fresh configurations, repeat execution
- Bash syntax, checked-in GNOME schemas, Num Lock systemd user unit

## Requires a separate authorized target

- APT and external vendor/PyPI package installation
- GNOME extensions, dock, login Num Lock and classic screenshot behavior
- ESP-IDF, Arduino and Python dependency installations
- Suspend and reboot behavior, serial, CAN, webcam or other physical I/O

## Reported desktop acceptance

Ubuntu 22.04 · 2026-12-18 · revision `7c71900` (privacy-sanitized equivalent of the tested revision)

- Pass: window controls, dock, Put Windows and Workspace Matrix after relogin.
- Pass: dark mode in applications; GNOME Settings refreshed its appearance
  when opening the Appearance tab.
- Needs retest: Kate preferences in an existing config. The follow-up now
  applies the template's managed keys with native KDE configuration tools.
