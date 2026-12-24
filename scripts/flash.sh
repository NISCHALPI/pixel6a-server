#!/usr/bin/env bash
# flash.sh boot    boot images to slot B; Debian and your data stay
# flash.sh all     boot images and a fresh Debian: ERASES everything on the phone's storage
# flash.sh spare   boot images to slot A, the spare. Only do this with a version that has proved itself on slot B
source "$(dirname "$0")/lib.sh"
what=${1:-}; [[ $what == boot || $what == all || $what == spare ]] || die "usage: flash.sh boot|all|spare"
cd "$WORK/flash"; sha256sum -c --quiet BOOT_SHA256SUMS; [[ $what != all ]] || sha256sum -c --quiet ROOT_SHA256SUMS
[[ $what != all ]] || cmp -s screen-in-boot screen-in-root || die "the start-up image and Debian have different versions of the screen: run build-boot.sh and build-rootfs.sh"
[[ $(fastboot devices | grep -c .) == 1 ]] || die "need exactly one phone in the bootloader (Volume Down + Power)"
[[ $(fb product) == bluejay ]] || die "this is not a Pixel 6a"
[[ $(fb unlocked) == yes ]] || die "the bootloader is locked"
[[ $(fb partition-size:boot_b) == 0x4000000 ]] || die "unexpected boot partition size"
if [[ $what == all ]]; then read -rp "This erases everything on the phone's storage. Type 'erase' to go on: " a; [[ $a == erase ]] || die "stopped"; fi
slot=b; [[ $what != spare ]] || slot=a
for p in boot vendor_boot dtbo; do fastboot flash "${p}_$slot" "$p.img"; done
[[ $what != all ]] || fastboot flash userdata userdata.img
fastboot --set-active=b; fastboot reboot
echo "Stay with the phone. If it says UNPLUG THE PHONE NOW, do so. Then: scripts/usb-net.sh; scripts/phone.sh battery-status"
