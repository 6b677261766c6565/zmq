#!/usr/bin/env bash
set -euo pipefail

REGISTRY_NAME="${REGISTRY_NAME:-registry}"
REGISTRY_PORT="${REGISTRY_PORT:-5000}"
SERVICES=("a.service" "b.service" "c.service" "d.service")
PODMAN="podman --cgroup-manager=cgroupfs"

echo "=========================================="
echo "         Application Health Check         "
echo "=========================================="

ALL_HEALTHY=true

# 1. Local Registry Check
echo ""
echo "[1/3] Checking Local Registry Status..."
if $PODMAN ps --format "{{.Names}}" | grep -q "^${REGISTRY_NAME}$"; then
    echo "  [OK] Registry container '${REGISTRY_NAME}' is RUNNING on port ${REGISTRY_PORT}."
else
    echo "  [FAIL] Registry container '${REGISTRY_NAME}' is NOT running!"
    ALL_HEALTHY=false
fi

# 2. Systemd Quadlet Services Check
echo ""
echo "[2/3] Checking Systemd Quadlet Services..."
if command -v systemctl >/dev/null 2>&1; then
    for service in "${SERVICES[@]}"; do
        if systemctl --user is-active --quiet "${service}" 2>/dev/null; then
            echo "  [OK] Service '${service}' is ACTIVE (running)."
        else
            echo "  [FAIL] Service '${service}' is NOT active!"
            ALL_HEALTHY=false
        fi
    done
else
    echo "  [WARN] systemctl command not available."
fi

# 3. Podman Containers Summary
echo ""
echo "[3/3] Running Podman Containers:"
$PODMAN ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"

# Final Summary
echo ""
echo "=========================================="
if [ "${ALL_HEALTHY}" = true ]; then
    echo "  Status: ALL SERVICES HEALTHY & RUNNING"
    echo "=========================================="
    exit 0
else
    echo "  Status: SOME SERVICES UNHEALTHY / DOWN"
    echo "=========================================="
    exit 1
fi
