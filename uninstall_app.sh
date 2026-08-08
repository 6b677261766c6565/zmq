#!/usr/bin/env bash
set -euo pipefail

TARGET_DIR="${HOME}/.config/containers/systemd"
SERVICES=("a.service" "b.service" "c.service" "d.service")
FILES=("a.container" "b.container" "c.container" "d.container" "app.network")

echo "==> Stopping systemd services..."
if command -v systemctl >/dev/null 2>&1; then
    systemctl --user stop "${SERVICES[@]}" 2>/dev/null || true
fi

echo "==> Removing Quadlet files from ${TARGET_DIR}..."
for file in "${FILES[@]}"; do
    if [ -f "${TARGET_DIR}/${file}" ]; then
        rm -fv "${TARGET_DIR}/${file}"
    fi
done

echo "==> Reloading systemd user daemon..."
if command -v systemctl >/dev/null 2>&1; then
    systemctl --user daemon-reload 2>/dev/null || true
    systemctl --user reset-failed 2>/dev/null || true
fi

echo "==> Uninstallation complete! All services stopped and unregistered."
