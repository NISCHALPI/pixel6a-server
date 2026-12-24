# Building and changing it

## What you need
- Linux on a PC, about 20 GB of free space, and Docker you can use without `sudo`
- `git`, `python3`, `curl`, `adb` and `fastboot`, and NetworkManager for the USB cable
- The Pixel 6a's factory image from [Google](https://developers.google.com/android/images#bluejay). Only three Wi-Fi files and the version numbers are taken from it

## Build
```bash
scripts/build.sh bluejay-...-factory-XXXXXXXX.zip
```

| Step | Script | First time |
|---|---|---|
| 1. Sources, tools, your login key, `config.env` | `setup.sh` | A few minutes |
| 2. Wi-Fi firmware and version numbers | `get-firmware.sh` | A minute |
| 3. Kernel, modules, hardware description | `build-kernel.sh` | 40 minutes |
| 4. Graphics driver (Mesa) | `build-mesa.sh` | Several minutes |
| 5. Start-up images | `build-boot.sh` | Seconds |
| 6. Debian and our files | `build-rootfs.sh` | 15 minutes |
| 7. Start it all in an emulator and check it | `test-boot.sh` | 3 minutes |

The result is in `work/flash`. Run `build.sh` again after a change; it only redoes what is needed. Each script also works alone. Set your time zone and the number of compile jobs in `config.env`.

**Don't publish `work/`.** `userdata.img` contains Google's Wi-Fi firmware and your login keys.

## Change something
Most changes don't need a new image. Edit files in `rootfs/overlay/`, then:

| Command | What it does |
|---|---|
| `scripts/test.sh` | Fast checks, no phone needed |
| `scripts/deploy.sh` | The same checks, then copies what changed to the running phone |
| `scripts/phone.sh` | Logs in as root over USB, or runs one command |
| `scripts/restart-phone.sh` | Restarts the phone and resets its [restart counter](INSTALL.md#the-restart-limit) |

- **`screen/`:** also run `scripts/build-boot.sh` and `scripts/flash.sh boot`. The start-up image has its own copy of the drawing program, and the start-up animation is cut short when the two differ.
- **`kernel/`:** `scripts/build-kernel.sh`, `scripts/build-boot.sh`, then `scripts/flash.sh boot`. Your data stays. After editing a patch, delete `work/linux` first.
- **A new service:** add it to `rootfs/stage2.sh` for new images, and to `scripts/deploy.sh`.
- **Never deployed:** the phone's name, disk settings and `/etc/pixel6a`.

## Test a real phone
| Command | What it does |
|---|---|
| `scripts/test-phone.sh` | About 45 checks over the USB cable. Add `docker` for containers, or `restart` to see that everything comes back |
| `tests/phone/usb-replug.sh` | A pretend unplug in the middle of traffic |
| `tests/phone/cpu-speed.py`, `gpu-speed.py` | Run on the phone as root: speed, heat and right answers at a chosen speed. They stop when it gets too hot |

## The pictures in the README
`python3 scripts/readme/pictures.py` draws them with the phone's own drawing program and made-up facts. `scripts/readme/terminal.py` turns terminal output into a picture: replace real network names and addresses first.
