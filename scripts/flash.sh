#!/usr/bin/env bash
# flash.sh boot    boot images to slot B; Debian and your data stay
# flash.sh all     boot images and a fresh Debian: ERASES everything on the phone's storage
source "$(dirname "$0")/lib.sh"
what=${1:-}; [[ $what == boot || $what == all ]] || die "usage: flash.sh boot|all"
cd "$WORK/flash"; sha256sum -c --quiet BOOT_SHA256SUMS; [[ $what == boot ]] || sha256sum -c --quiet ROOT_SHA256SUMS
[[ $(fastboot devices | grep -c .) == 1 ]] || die "need exactly one phone in the bootloader (Volume Down + Power)"
[[ $(fb product) == bluejay ]] || die "this is not a Pixel 6a"
[[ $(fb unlocked) == yes ]] || die "the bootloader is locked"
[[ $(fb partition-size:boot_b) == 0x4000000 ]] || die "unexpected boot partition size"
if [[ $what == all ]]; then read -rp "This erases everything on the phone's storage. Type 'erase' to go on: " a; [[ $a == erase ]] || die "stopped"; fi
for p in boot vendor_boot dtbo; do fastboot flash "${p}_b" "$p.img"; done
[[ $what == boot ]] || fastboot flash userdata userdata.img
fastboot --set-active=b; fastboot reboot
echo "Stay with the phone. If it says UNPLUG THE PHONE NOW, do so. Then: scripts/usb-net.sh; scripts/phone.sh battery-status"
