FROM debian:trixie-slim
RUN dpkg --add-architecture arm64 && apt-get update && apt-get install -y --no-install-recommends ca-certificates curl xz-utils patch meson ninja-build pkgconf bison flex python3-mako python3-yaml python3-packaging python3-ply \
  gcc g++ gcc-aarch64-linux-gnu g++-aarch64-linux-gnu llvm-19-dev clang-19 libclang-19-dev libclang-cpp19-dev libclc-19 libclc-19-dev libllvmspirvlib-19-dev spirv-tools glslang-tools \
  libdrm-dev libexpat1-dev zlib1g-dev libzstd-dev libudev-dev libelf-dev \
  libdrm-dev:arm64 libexpat1-dev:arm64 zlib1g-dev:arm64 libzstd-dev:arm64 libglvnd-dev:arm64 libglvnd-core-dev:arm64 libudev-dev:arm64 && rm -rf /var/lib/apt/lists/*
