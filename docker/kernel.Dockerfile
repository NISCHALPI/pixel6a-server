FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends clang lld llvm make flex bison bc libssl-dev libelf-dev device-tree-compiler python3 perl kmod cpio rsync xz-utils zstd lz4 git ca-certificates openssl pahole gcc libc6-dev && rm -rf /var/lib/apt/lists/*
