#!/usr/bin/env bash
# boot, vendor_boot (with and without Wi-Fi) and dtbo images into work/flash.
source "$(dirname "$0")/lib.sh"
[[ -f $WORK/out/gs101-bluejay-wifi.dtb ]] || die "run scripts/build-kernel.sh first"
[[ -f $KEY.pub ]] || die "no login key: run scripts/setup.sh"
mkdir -p "$WORK/flash"
"$ROOT/scripts/build-screen.sh" >/dev/null
docker run --rm --network none -e OS_VERSION -e SECURITY_PATCH -e ROLLBACK_INDEX -e OWNER="$(id -u):$(id -g)" -v "$ROOT:/repo:ro" -v "$WORK:/w" pixel6a-image bash /repo/initramfs/build.sh
sha256sum < "$WORK/screen/pixel-screen" > "$WORK/flash/screen-in-boot"
