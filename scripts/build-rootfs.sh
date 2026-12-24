#!/usr/bin/env bash
# Debian + rootfs/overlay as work/flash/userdata.img. Installs inside an emulated
# ARM machine that runs our own kernel, so it also tests it. About 15 minutes.
source "$(dirname "$0")/lib.sh"
[[ -d $WORK/out/modroot ]] || die "run scripts/build-kernel.sh first"
[[ -s $WORK/firmware/stock/fw_bcmdhd.bin ]] || die "run scripts/get-firmware.sh first"
"$ROOT/scripts/build-screen.sh" >/dev/null; [[ -s $WORK/out/mesa.tar.gz ]] || die "run scripts/build-mesa.sh first"
[[ -s $PRIVATE/login_keys ]] || die "no login keys: run scripts/setup.sh"
mkdir -p "$WORK/flash"; docker volume create "$VOLUME" >/dev/null
root() { docker run --rm -e TIMEZONE -e OWNER="$(id -u):$(id -g)" -v "$ROOT:/repo:ro" -v "$WORK:/w" -v "$VOLUME:/r" pixel6a-image "$@"; }
say "Unpacking Debian and packing the overlay"; root bash /repo/rootfs/prepare.sh; screen=$(sha256sum < "$WORK/screen/pixel-screen")
say "Installing in the emulator (log: work/out/rootfs.log)"
timeout 2400 docker run --rm -v "$WORK:/w:ro" -v "$VOLUME:/r" pixel6a-image qemu-system-aarch64 -M virt -cpu cortex-a76 -accel tcg,thread=multi -smp 6 -m 4096 -nographic -no-reboot \
  -kernel /w/build/arch/arm64/boot/Image -drive if=none,id=d,file=/r/work.img,format=raw,cache=unsafe -device virtio-blk-pci,drive=d \
  -drive if=none,id=o,file=/r/ovl.img,format=raw,readonly=on -device virtio-blk-pci,drive=o -netdev user,id=n -device virtio-net-pci,netdev=n \
  -append "console=ttyAMA0 root=/dev/vda rw panic=5 loglevel=4 init=/stage2.sh" > "$WORK/out/rootfs.log" 2>&1 || true
grep -aq '^STAGE2-OK' "$WORK/out/rootfs.log" || { tail -20 "$WORK/out/rootfs.log"; die "the install did not finish"; }
say "Making the flashable image"; root bash /repo/rootfs/finish.sh; echo "$screen" > "$WORK/flash/screen-in-root"
