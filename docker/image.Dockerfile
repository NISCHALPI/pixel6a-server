FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends debootstrap e2fsprogs qemu-system-arm ipxe-qemu python3 openssl cpio lz4 zstd xz-utils device-tree-compiler ca-certificates curl gnupg openssh-client kmod android-sdk-libsparse-utils debian-archive-keyring fdisk && rm -rf /var/lib/apt/lists/*
