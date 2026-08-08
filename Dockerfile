# syntax=docker/dockerfile:1
FROM debian:bookworm-slim AS builder
RUN apt-get update && apt-get install -y build-essential cmake libzmq3-dev
WORKDIR /src
COPY . .
RUN mkdir build && cd build && cmake .. && make

FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y libzmq5 && rm -rf /var/lib/apt/lists/*

# 1. Accept the version during the build process
ARG BUILD_VERSION="0.0.0"
# 2. Bake it into the image as an environment variable
ENV APP_VERSION=${BUILD_VERSION}

COPY --from=builder /src/build/app /usr/local/bin/app
CMD ["/usr/local/bin/app"]