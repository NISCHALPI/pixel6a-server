# The libraries a program needs to draw on the phone's graphics chip. The driver itself comes from /opt/mesa.
FROM debian:trixie-slim
RUN apt-get update && apt-get install -y --no-install-recommends libdrm2 libexpat1 libstdc++6 && rm -rf /var/lib/apt/lists/*
