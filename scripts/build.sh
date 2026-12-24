#!/usr/bin/env bash
# Everything, from an empty folder to a tested install image. Run it again after a change: it only redoes what is needed.
#   scripts/build.sh bluejay-...-factory-XXXXXXXX.zip     the first time: Google's factory image, for the Wi-Fi firmware
#   scripts/build.sh                                      after that
# An hour or two the first time, 20 GB of space. Nothing here touches the phone.
source "$(dirname "$0")/lib.sh"
zip=${1:-}; [[ -z $zip || -f $zip ]] || die "no such file: $zip"
[[ -s $WORK/firmware/stock/fw_bcmdhd.bin || -n $zip ]] || die "the first build needs Google's factory image: see docs/BUILDING.md"
[[ -z $zip ]] || zip=$(realpath "$zip")
for x in docker git python3 curl ssh-keygen; do command -v $x >/dev/null || die "$x is not installed"; done
docker info >/dev/null 2>&1 || die "Docker is not running, or you may not use it"
S=$ROOT/scripts n=0; step() { n=$((n + 1)); printf '\n\033[1m[%s/7] %s\033[0m\n' "$n" "$1"; shift; "$@"; }
step "Sources and tools" "$S/setup.sh"
if [[ -n $zip ]]; then step "Wi-Fi firmware" "$S/get-firmware.sh" "$zip"; else step "Wi-Fi firmware" echo "already there"; fi
step "Kernel" "$S/build-kernel.sh"
if [[ ! -s $WORK/out/mesa.tar.gz || -n $(find "$S/build-mesa.sh" "$ROOT/docker/mesa.Dockerfile" "$ROOT/tests/phone/gpu-load.c" -newer "$WORK/out/mesa.tar.gz") ]]; then step "Graphics driver" "$S/build-mesa.sh"; else step "Graphics driver" echo "already built"; fi
step "Start-up images" "$S/build-boot.sh"
step "Debian (about 15 minutes)" "$S/build-rootfs.sh"
step "Trying it in the emulator" "$S/test-boot.sh"
printf '\nReady: work/flash\nTo install it on the phone, which erases it: docs/INSTALL.md\n'
