#!/bin/bash
# sudo bash ~/dotfiles/system/hdmi-full-range/install.sh        (install + enable)
# sudo bash ~/dotfiles/system/hdmi-full-range/install.sh remove (uninstall)
set -e
here="$(cd "$(dirname "$0")" && pwd)"
if [ "${1:-}" = "remove" ]; then
    systemctl disable hdmi-full-range.service 2>/dev/null || true
    rm -f /etc/systemd/system/hdmi-full-range.service /usr/local/bin/hdmi-full-range.sh
    systemctl daemon-reload
    echo "removed"; exit 0
fi
install -Dm755 "$here/hdmi-full-range.sh" /usr/local/bin/hdmi-full-range.sh
install -Dm644 "$here/hdmi-full-range.service" /etc/systemd/system/hdmi-full-range.service
systemctl daemon-reload
systemctl enable hdmi-full-range.service
echo "installed: reboot to apply"
