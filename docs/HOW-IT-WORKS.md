# How it works

## Start-up
1. The bootloader starts slot B's kernel and early-boot system. **It hands over with battery charging on**, aiming for 4.35 V.
2. The charger driver, built into the kernel, turns charging off in the first fraction of a second. This was measured at 0.24 s.
3. The early-boot system makes every partition read-only, except slot B's boot images and `userdata`.
4. **Charging check:** if it can't confirm that charging is off and the temperature is readable, it stays in rescue mode and says to unplug the phone.
5. Debian starts from `userdata`. Wi-Fi comes up last.

## Battery rules
| Layer | Rule |
|---|---|
| Kernel (`kernel/*.patch`) | No charging unless root allows it. Never above 4.0 V or 467 mA, below 0 °C, from 55 °C, or without a temperature reading |
| Early boot (`initramfs/init`) | No normal start unless charging is confirmed off |
| `battery-watch` | Every 30 s. On anything unsafe, including 45 °C: forbids charging, stops Docker, shows a warning |
| `low-battery` | On battery at 3.5 V or less, three readings in a row: stops Docker and shuts down cleanly |

With charging off, the phone runs from USB power and the battery rests. **Leaving the charger driver out does not stop charging**, because the bootloader has already turned it on.

These rules apply only while Linux runs. When the phone is off or in the bootloader with the cable in, the bootloader decides. That's why shutting down asks you to unplug.

**Don't loosen these limits to make something else work.** `tests/charger_test.py` runs the driver's real decision code against a simulated chip.

## Display
The bootloader sets the screen up and then stops sending new frames, so it stays on the Google logo. `display-refresh` turns frames back on by changing one register, after checking that the hardware reads as expected. The panel isn't fully controlled, so "off" means all black.

The console font is made by `tests/makefont.py`. ASCII characters must sit at their own numbers, because the console clears the screen with character 32.

## Wi-Fi
The BCM4389 chip needs its PCIe link, then the `brcmfmac` driver, then three firmware files. `wifi-start` does this in the tested order. If a start never finishes, the next one leaves Wi-Fi off.

## Good to know
- The USB network interface gets a new name on every start, so run `scripts/usb-net.sh` again.
- `/etc/modprobe.d/pixel6a.conf` blocks drivers that haven't been tested on the 6a. Don't unblock several at once.
- `apt` doesn't update the kernel. Security fixes for it mean rebuilding and running `scripts/flash.sh boot`.
