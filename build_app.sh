#!/usr/bin/env bash
set -euo pipefail

REGISTRY_NAME="${REGISTRY_NAME:-registry}"
REGISTRY_PORT="${REGISTRY_PORT:-5000}"
IMAGE_NAME="localhost:${REGISTRY_PORT}/my-cpp-app:latest"
APP_VERSION="${1:-1.4.0}"

PODMAN="podman --cgroup-manager=cgroupfs"

is_port_in_use() {
    local port="$1"
    if command -v python3 >/dev/null 2>&1; then
        python3 -c "import socket, sys; sys.exit(0 if socket.socket().connect_ex(('127.0.0.1', ${port})) == 0 else 1)" 2>/dev/null
        return $?
    fi
    return 1
}

echo "==> Checking local registry status on port ${REGISTRY_PORT}..."
if $PODMAN ps --format "{{.Names}}" | grep -q "^${REGISTRY_NAME}$"; then
    echo "--> Registry container '${REGISTRY_NAME}' is active and running on port ${REGISTRY_PORT}."
elif $PODMAN container exists "${REGISTRY_NAME}"; then
    if is_port_in_use "${REGISTRY_PORT}"; then
        echo "ERROR: Port ${REGISTRY_PORT} is in use by another process!" >&2
        echo "Please free port ${REGISTRY_PORT} or set a custom port: REGISTRY_PORT=5001 ./build_app.sh" >&2
        exit 1
    fi
    echo "--> Starting existing registry container '${REGISTRY_NAME}'..."
    $PODMAN start "${REGISTRY_NAME}"
else
    if is_port_in_use "${REGISTRY_PORT}"; then
        echo "ERROR: Cannot start registry. Port ${REGISTRY_PORT} is already in use by another process!" >&2
        echo "Please free port ${REGISTRY_PORT} or set a custom port: REGISTRY_PORT=5001 ./build_app.sh" >&2
        exit 1
    fi
    echo "--> Launching local registry container '${REGISTRY_NAME}' on port ${REGISTRY_PORT}..."
    $PODMAN run -d \
        --name "${REGISTRY_NAME}" \
        --restart=always \
        -p "${REGISTRY_PORT}:5000" \
        docker.io/library/registry:2
fi

echo "==> Building application image '${IMAGE_NAME}' (Version: ${APP_VERSION})..."
$PODMAN build \
    --no-cache \
    --build-arg BUILD_VERSION="${APP_VERSION}" \
    -t "${IMAGE_NAME}" \
    .

echo "==> Pushing image to local registry..."
$PODMAN push --tls-verify=false "${IMAGE_NAME}"

echo "==> Done! Successfully built and pushed ${IMAGE_NAME}"
echo "==> Local registry '${REGISTRY_NAME}' remains up (running in detached mode at http://localhost:${REGISTRY_PORT})."
