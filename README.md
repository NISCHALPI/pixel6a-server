# Pixel 6a web server

Turns a Google Pixel 6a (`bluejay`) into a small Debian 13 server that runs Docker over Wi-Fi, with a status screen on the phone's display.

It is an experiment built on a pre-release kernel. It works on one phone.

> [!WARNING]
> **Battery:** the Pixel 6a has a history of overheating batteries, and Linux replaces Android's battery protections. This project keeps charging **off** by default, but that has been checked on one phone only and for a short time. Don't leave the phone plugged in unattended, and don't use one with a swollen or damaged battery.
>
> **Your data:** unlocking the phone and installing this erases everything on it.

## What works

| | |
|---|---|
| Debian 13, SSH, `apt` | Yes |
| Docker and Compose | Yes |
| Wi-Fi | Yes, starts by itself. Long-term stability not tested yet |
| USB networking | Yes, the phone is `172.16.42.1` |
| Display, power and volume buttons | Yes (text screen) |
| Running from USB with the battery resting | Yes |
| Topping up the battery (`battery-charge`) | Built, **not tested on a phone** |
| Touch, sound, camera, Bluetooth, mobile data | No |

## Using the phone

- **Power:** screen on or off. It turns off after 30 seconds.
- **Volume Down / Up:** next or previous page: overview, containers, network, Wi-Fi networks, errors, QR code.
- **Hold Power for 2 seconds, then Volume Down:** shut down. Unplug the cable when asked.

On the phone, over SSH:

| Command | What it does |
|---|---|
| `battery-status` | Shows charging state, limits and temperature, and says if anything is unsafe |
| `battery-charge on 60` / `off` | Allows slow charging for up to 60 minutes. Stay with the phone |
| `nmtui connect` | Joins a Wi-Fi network |
| `wifi-start retry` | Tries Wi-Fi again after a failed start |

The address behind the QR code is in `/etc/pixel6a/dashboard`.

## Working on it

Most changes don't need flashing. Edit files in `rootfs/overlay/`, then:

```bash
scripts/test.sh       # fast checks, no phone needed
scripts/deploy.sh     # tests, then copies changes to the running phone
scripts/phone.sh      # log in, or: scripts/phone.sh battery-status
```

`deploy.sh` never deletes files on the phone, and leaves its name, disk and dashboard settings alone. New services still need `systemctl enable` once, and a line in `rootfs/stage2.sh` for future images.

## Building from scratch

You need Linux, Docker, `git`, `python3`, `adb`, `fastboot`, NetworkManager, and about 20 GB of free space.

1. **Get the sources:** `scripts/setup.sh`. It also makes your login key and `config.env`.
2. **Get the Wi-Fi firmware:** download the factory image from [Google](https://developers.google.com/android/images#bluejay), then run `scripts/get-firmware.sh <zip>`. Copy the three values it prints into `config.env`.
3. **Build:** `scripts/build-kernel.sh` (about 40 minutes the first time), `scripts/build-boot.sh`, then `scripts/build-rootfs.sh` (about 15 minutes).
4. **Test in the emulator:** `scripts/test-boot.sh`.
5. **Install:** follow [docs/INSTALL.md](docs/INSTALL.md).

## Layout

| Path | Contents |
|---|---|
| `kernel/` | Kernel options and the charging patch |
| `initramfs/` | Early boot: storage guard, charging check, rescue login |
| `rootfs/overlay/` | Our files on top of Debian: screen, battery and Wi-Fi scripts, services |
| `rootfs/` | How the Debian image is made |
| `scripts/` | Everything you run on the computer |
| `tests/` | Automated tests |
| `docs/` | [How it works](docs/HOW-IT-WORKS.md), [install and recovery](docs/INSTALL.md), [ideas](docs/ROADMAP.md) |
| `private/`, `work/`, `config.env` | Your key, downloads and settings. **Ignored by git** |

**Back up `private/`.** The key in it is the only way to log in to the phone.

## Credits

The 6a kernel, Wi-Fi and boot work is from [Omamobile](https://github.com/omamobile/omamobile) and its contributors. See [THIRD-PARTY.md](THIRD-PARTY.md).
