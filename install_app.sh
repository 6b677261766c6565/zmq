#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEPLOY_DIR="${SCRIPT_DIR}/deploy"
TARGET_DIR="${HOME}/.config/containers/systemd"

SERVICES=("a.service" "b.service" "c.service" "d.service")

echo "==> Installing Podman Quadlet files into ${TARGET_DIR}..."
mkdir -p "${TARGET_DIR}"

if [ ! -d "${DEPLOY_DIR}" ]; then
    echo "ERROR: Deployment directory '${DEPLOY_DIR}' does not exist!" >&2
    exit 1
fi

# Ensure Podman auto-update knows localhost:5000 is an insecure HTTP registry
REGISTRIES_CONF="${HOME}/.config/containers/registries.conf"
if [ ! -f "${REGISTRIES_CONF}" ] || ! grep -q "localhost:5000" "${REGISTRIES_CONF}"; then
    mkdir -p "${HOME}/.config/containers"
    cat <<'EOF' >> "${REGISTRIES_CONF}"

[[registry]]
location = "localhost:5000"
insecure = true
EOF
    echo "--> Added localhost:5000 as insecure registry in ${REGISTRIES_CONF}"
fi

# Copy Quadlet network and container files
cp -f "${DEPLOY_DIR}"/*.network "${TARGET_DIR}/"
cp -f "${DEPLOY_DIR}"/*.container "${TARGET_DIR}/"

echo "==> Reloading systemd user daemon..."
if command -v systemctl >/dev/null 2>&1; then
    if systemctl --user daemon-reload 2>/dev/null; then
        echo "--> Systemd user daemon reloaded."
        
        echo "==> Starting application services..."
        systemctl --user start --no-block "${SERVICES[@]}" || true
        
        echo "==> Service Status:"
        systemctl --user status "${SERVICES[@]}" --no-pager || true
    else
        echo "NOTICE: Quadlet files copied to ${TARGET_DIR}."
        echo "To activate under systemd user session, run:"
        echo "  systemctl --user daemon-reload"
        echo "  systemctl --user start a.service b.service c.service d.service"
    fi
else
    echo "ERROR: systemctl is not installed on this system." >&2
    exit 1
fi

echo "==> Installation complete!"
