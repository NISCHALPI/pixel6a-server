#!/usr/bin/env bash
# Restarts through the bootloader and resets slot B's restart counter. Needs the USB cable.
source "$(dirname "$0")/lib.sh"
"$ROOT/scripts/phone.sh" 'sync; systemctl reboot --reboot-argument=bootloader' || true
for _ in $(seq 1 30); do sleep 2; [[ $(fb product) != bluejay ]] || break; done
[[ $(fb product) == bluejay ]] || die "the phone did not reach the bootloader"
fastboot --set-active=b; echo "tries left: $(fb slot-retry-count:b)"; fastboot reboot
