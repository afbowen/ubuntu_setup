#!/bin/bash
set -euo pipefail

if (( EUID != 0 )); then
    echo "Run with sudo to configure GRUB." >&2
    exit 1
fi
if [[ ! -r /sys/power/mem_sleep ]] || ! grep -qw deep /sys/power/mem_sleep; then
    echo "This machine does not report support for deep sleep." >&2
    exit 1
fi
if [[ ! -f /etc/default/grub ]] || ! command -v update-grub >/dev/null; then
    echo "GRUB is not installed or configured on this host." >&2
    exit 1
fi
install -d -m 0755 /etc/default/grub.d
cat > /etc/default/grub.d/99-ubuntu-setup-deep-suspend.cfg <<'GRUB'
# Ubuntu setup laptop deep-sleep preference.
case " $GRUB_CMDLINE_LINUX_DEFAULT " in
    *" mem_sleep_default=deep "*) ;;
    *) GRUB_CMDLINE_LINUX_DEFAULT="$GRUB_CMDLINE_LINUX_DEFAULT mem_sleep_default=deep" ;;
esac
GRUB
update-grub
echo "Deep sleep configured. Reboot at your convenience, then check /sys/power/mem_sleep."
