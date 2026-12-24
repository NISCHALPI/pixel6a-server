# How it works

## Start-up
1. The bootloader starts slot B's kernel and early-boot system. **It hands over with battery charging on**, aiming for 4.35 V.
2. The charger driver, built into the kernel, turns charging off in the first fraction of a second. This was measured at 0.24 s.
3. The early-boot system makes every partition read-only, except slot B's boot images and `userdata`.
4. **Charging check:** if it can't confirm that charging is off and the temperature is readable, it stays in rescue mode and says to unplug the phone.
5. Debian starts from `userdata`. Wi-Fi and then the graphics chip come up last.

## Battery rules
| Layer | Rule |
|---|---|
| Kernel (`kernel/*.patch`) | No charging unless root allows it. Never above 4.0 V or 467 mA, below 0 °C, from 55 °C, or without a temperature reading |
| Early boot (`initramfs/init`) | No normal start unless charging is confirmed off |
| `battery-watch` | Every 30 s. On anything unsafe, including 45 °C: forbids charging, stops Docker if it is there, shows a warning |
| `low-battery` | On battery at 3.5 V or less, three readings in a row: shuts down cleanly |

Charging can only be started by hand, from the phone's menu or with `pixel charge`. It always has a time limit, needs the cable in and a passing safety check, and sets its stop timer before it starts.

With charging off, the phone runs from USB power and the battery rests. **Leaving the charger driver out does not stop charging**, because the bootloader has already turned it on.

These rules apply only while Linux runs. When the phone is off or in the bootloader with the cable in, the bootloader decides. That's why shutting down asks you to unplug. `poweroff` and `shutdown` refuse with the cable in too, unless you add `--anyway`; `systemctl poweroff` doesn't ask.

`battery-watch` checks every 30 seconds. If the battery is too hot or anything looks unsafe, it forbids charging, stops Docker and holds the processor at its lowest speeds. The processor recovers by itself; Docker waits for you. It also stops any charge that has no time limit left.

**Don't loosen these limits to make something else work.** `tests/charger_test.py` runs the driver's real decision code against a simulated chip.

## Display
The bootloader sets the screen up and then stops sending new frames, so it stays on the Google logo. One register, changed only after checking that the hardware reads as expected, turns frames back on. The panel isn't fully controlled, so "off" means all black.

- **`pixel-screen`** (C, in `screen/`) draws everything with the processor and takes plain `key=value` lines from a pipe. It is one file with its fonts and pictures inside, so early boot can run it.
- **`status-screen`** (Python) handles the buttons, charging and facts, and sends them to it.
- **Start-up:** early boot starts the animation in the background; nothing waits for it. Debian takes the same program over if both copies are identical. It is stopped before any battery warning, because it covers the text console.
- **No tearing:** a picture is sent 6 ms after the panel starts a refresh. On a real phone, 4 to 8 ms looked clean and 0 ms tore (`screen/tear.c`).
- **Kernel patch 0002** lets the processor read pictures through its cache. Before it, sending one took 18 to 24 ms, longer than a refresh.

`tests/screen_test.c` draws every screen in every situation and fails if any text overlaps.

## Graphics chip
`gpu-start` runs last. It refuses to start without the hardware watchdog or a temperature reading. If a start never finishes, the next one leaves the chip off (`gpu-start retry` clears that). The power firmware picks the voltages; Linux only picks a speed. It holds processor speed control back until `cpu-speed` runs.

The driver is Mesa 26.2.4 with an entry for this chip, in `/opt/mesa`, apart from Debian's own.

## Processor speed
The bootloader leaves the cores at fixed speeds: 1.6 GHz (A55), 1.2 (A76) and 1.1 (X1). `cpu-speed` hands them to Linux, which slows them when idle and speeds them up when busy. It needs the watchdog, three temperature readings and a boot image with the limits below. If the phone freezes within two minutes, the next start leaves it off (`cpu-speed retry` clears that).

| Cores | Fixed before | Limit now | Designed maximum |
|---|---|---|---|
| 4 × A55 | 1.60 GHz | 1.60 GHz | 1.80 GHz |
| 2 × A76 | 1.20 GHz | 2.25 GHz | 2.25 GHz |
| 2 × X1 | 1.11 GHz | 2.05 GHz | 2.80 GHz |

The limits come from `tests/phone/cpu-speed.py` on a real phone. One X1 core holds 72 °C at 2.05 GHz, but reached 85 °C in 4 seconds at 2.5 and 93 °C at 2.8. The kernel slows the processor from 75 °C, so with all eight cores busy, higher limits did no more work. The higher speeds are removed from the boot image (`scripts/build-kernel.sh`), so nothing running on the phone can choose them.

## Wi-Fi
The BCM4389 chip needs its PCIe link, then the `brcmfmac` driver, then three firmware files. `wifi-start` does this in the tested order. If the phone freezes during a start, the next one leaves Wi-Fi off (`wifi-start retry` clears that). An ordinary failure is tried again at the next start.

## Good to know
- After an unplug, the phone's USB chip leaves the data lines open. `usb-link` closes them again.
- **Kernel patch 0003** drops a half-filled bundle of network packets left over from the unplug. Before it, the cable reconnected but the phone's replies could stay stuck.
- **The clock** on the screen comes from `status-screen`: the drawing program starts in early boot, where there are no time zones.
- `health-log` writes a line a minute to `/var/lib/pixel6a/history.csv` for `pixel history`.
- **Compressed memory** (`systemd-zram-generator`, up to 2.7 GB): when memory gets tight, idle data is squeezed and kept in memory. Nothing is written to the phone's storage, which can't be replaced. In a test with real files, 604 MB took 261 MB.
- `unattended-upgrades` installs Debian security fixes every day and never restarts the phone.
- `/etc/modprobe.d/pixel6a.conf` blocks drivers that haven't been tested on the 6a. Don't unblock several at once.
- `apt` doesn't update the kernel. Security fixes for it mean rebuilding and running `scripts/flash.sh boot`.
