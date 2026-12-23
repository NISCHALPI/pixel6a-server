FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends python3 qrencode zbar-tools && rm -rf /var/lib/apt/lists/*
