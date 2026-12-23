# Install and recovery

## Before you start
- Check the phone: no swelling, no lifted screen, no unusual heat. Take the case off.
- In Android, turn on **OEM unlocking** in Developer options. If it's greyed out, this can't work.
- Back up the phone, including authenticator apps. Unlocking erases it.
- Stay with the phone the whole time.

To reach the **bootloader**: turn the phone off, unplug it, hold **Volume Down**, then **Power**. Plug it back in.

## Install
1. **Unlock** (erases the phone): `fastboot flashing unlock`, then confirm on the phone.
2. **Put the same new bootloader on both slots** before switching slots. An old one on the other slot may refuse to start. Unzip the factory image and, in its folder:
   ```bash
   fastboot flash bootloader bootloader-bluejay-*.img
   fastboot flash --slot=other bootloader bootloader-bluejay-*.img
   fastboot reboot-bootloader
   ```
3. **Android on slot A**, as the way back: `fastboot --set-active=a`, `fastboot reboot-bootloader`, then run the factory image's `flash-all.sh`. Check that Android reaches its welcome screen.
4. **Debian on slot B:** back in the bootloader, run `scripts/flash.sh all`.
5. **Watch the screen.** If it says **UNPLUG THE PHONE NOW**, do it.
6. **Connect:** `scripts/usb-net.sh`, then `scripts/phone.sh battery-status`. It must say `OK`, with charging not allowed and a 4000 mV limit. If not, unplug the phone and stop.
7. **Wi-Fi:** `scripts/phone.sh -t nmtui connect`. Put the address from the phone's screen in `config.env`.

## Slot B's restart limit
Slot B is not marked as good, so the bootloader gives it 3 starts and then falls back to Android. `scripts/restart-phone.sh` restarts through the bootloader and resets the counter.

If the phone does fall back, **don't let Android erase or reset anything**: the storage holds Debian. Go to the bootloader and run `fastboot --set-active=b`, then `fastboot reboot`.

## If something goes wrong
- **Debian doesn't start:** the early-boot system stays reachable over USB. Run `scripts/usb-net.sh` and `scripts/phone.sh`, and look at `dmesg`. After a failed start it stays there on purpose; mount the disk and delete `/var/lib/omamobile/root-boot-pending` to try again.
- **Wi-Fi breaks the start:** the next start leaves Wi-Fi off. To rule it out completely: `fastboot flash vendor_boot_b work/flash/vendor_boot-nowifi.img`.
- **Phone frozen:** hold **Power** for about 30 seconds.
- **Back to Android:** in the bootloader, `fastboot --set-active=a`, then `fastboot -w` (erases Debian) and `fastboot reboot`. Only lock the bootloader again once stock Android is on both slots and starts.
