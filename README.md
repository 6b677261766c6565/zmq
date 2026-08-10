# Podman Quadlet ZeroMQ Microservice Demo

A demonstration of using **Podman Quadlets** (`.container` and `.network` files) to manage a multi-container C++ microservice pipeline using **ZeroMQ** for inter-service messaging under `systemd`.

---

## 📌 Purpose

This repository demonstrates how to build, deploy, and manage containerized C++ microservices using **Podman Quadlet** files as native `systemd` user services. 

### Architecture

```
[ Service A ]  (Data Generator / ZMQ Publisher - Port 5555)
      │
      ▼ (ZMQ Sub / Pub - Port 5556)
[ Service B ]  (Data Processor)
      │
      ├──────────────────────┐
      ▼                      ▼
[ Service C ]          [ Service D ]  (Data Consumers)
```

The application consists of four services running inside a dedicated Podman network (`app.network`):

- **Service A (`a.service`)**: Generates sample data messages every 2 seconds and publishes them over ZeroMQ on port `5555`.
- **Service B (`b.service`)**: Subscribes to Service A, processes incoming messages, and re-publishes them on ZeroMQ port `5556`.
- **Services C & D (`c.service`, `d.service`)**: Subscribe to Service B to consume and log processed data messages.

All services are built from a single C++ source ([src/main.cpp](src/main.cpp)) and parameterized via environment variables set in Quadlet container unit definitions ([deploy/](deploy/)).

---

## 📋 Prerequisites

Before using this repository, ensure your system meets the following requirements:

1. **Podman** (v4.4+ with Quadlet support enabled)
   - Quadlet is integrated into Podman and automatically processes files located in `~/.config/containers/systemd/`.
2. **systemd** with user session support (`systemctl --user`).
3. **Bash** & **Python 3** (used by helper scripts for registry port availability checks).

> ⚠️ **Requirement:** **Podman** is strictly required to run this repository. Docker is not used for container management in this workflow.

---

## 🚀 Getting Started

Follow these instructions after cloning the repository.

### 1. Clone the Repository

```bash
git clone <repository-url>
cd zmq
```

### 2. Build the Container Image & Start Local Registry

Run the build script to spin up a local container registry on `localhost:5000`, compile the C++ binary using a multi-stage `Dockerfile`, and push the image to the local registry:

```bash
./build_app.sh
```

- Optionally specify a custom version string as an argument:
  ```bash
  ./build_app.sh 2.0.0
  ```

### 3. Install & Start Quadlet Services

Install the Quadlet unit files (`*.container`, `*.network`) into `~/.config/containers/systemd/`, register `localhost:5000` as an insecure registry, reload the systemd daemon, and start the services:

```bash
./install_app.sh
```

### 4. Check Application Health

Verify that the local registry and all systemd services (`a.service`, `b.service`, `c.service`, `d.service`) are active and running cleanly:

```bash
./check_app.sh
```

### 5. View Service Logs

Since Quadlet containers run as native systemd services, you can stream container logs directly via `journalctl`:

```bash
# View logs for Service A
journalctl --user -f -u a.service

# View logs for Service B
journalctl --user -f -u b.service

# View logs for Service C or D
journalctl --user -f -u c.service
```

Alternatively, standard Podman commands can be used:

```bash
podman ps
podman logs -f a
```

---

## 🧹 Stopping & Uninstalling

To stop all running services and remove Quadlet definitions from your user systemd directory:

```bash
./uninstall_app.sh
```

---

## 📁 Repository Structure

- [`src/main.cpp`](src/main.cpp) - ZeroMQ microservice logic written in C++.
- [`CMakeLists.txt`](CMakeLists.txt) - CMake configuration file.
- [`Dockerfile`](Dockerfile) - Multi-stage build definition using `gcc` and `debian:trixie-slim`.
- [`deploy/`](deploy/) - Quadlet deployment configurations:
  - `app.network` - Podman Quadlet network definition.
  - `a.container`, `b.container`, `c.container`, `d.container` - Quadlet container unit files.
- [`build_app.sh`](build_app.sh) - Script to set up local registry, build image, and push to registry.
- [`install_app.sh`](install_app.sh) - Script to deploy Quadlet files and enable systemd user services.
- [`check_app.sh`](check_app.sh) - Health check script to verify registry and Quadlet service statuses.
- [`uninstall_app.sh`](uninstall_app.sh) - Script to tear down Quadlet services and clean up configuration.

---

## 📄 License

This project is licensed under the **MIT License**. See the [LICENSE](LICENSE) file for details.
