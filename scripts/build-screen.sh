#!/usr/bin/env bash
# The screen program for the phone (static, no libraries needed) and a copy for this computer's tests.
source "$(dirname "$0")/lib.sh"
docker image inspect pixel6a-screen >/dev/null 2>&1 || image screen
mkdir -p "$WORK/screen"
docker run --rm --network none -u "$(id -u):$(id -g)" -v "$ROOT:/repo:ro" -v "$WORK/screen:/o" -w /repo/screen pixel6a-screen sh -ec '
F="-static -s -O3 -ffast-math -fno-finite-math-only -Wall -Wextra -Wno-unused-function -I/usr/include/stb -Wa,-I/repo/screen/assets"
S="main.c ui.c draw.c display.c assets.S"
aarch64-linux-gnu-gcc $F -mcpu=cortex-a76 -o /o/pixel-screen $S -lm & a=$!
gcc $F -o /o/pixel-screen-host $S -lm & b=$!
aarch64-linux-gnu-gcc $F -o /o/tear tear.c display.c & c=$!
aarch64-linux-gnu-gcc $F -o /o/speed speed.c display.c & d=$!
wait $a; wait $b; wait $c; wait $d'
ls -l "$WORK/screen"
