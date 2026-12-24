<h1 align="center">Kintsu</h1>
<p align="center">An old Pixel 6a, mended into a small Linux server.</p>
<p align="center"><img src="docs/images/start-up.gif" width="280" alt="Start-up: a blue tea bowl is repaired with gold, then the home screen appears"></p>

Kintsu turns a Google Pixel 6a (`bluejay`) into a plain Debian 13 server you log in to over SSH. It runs its own kernel, keeps the battery resting while it's plugged in, and shows what it is doing on the phone's screen. Nothing else is installed: add Docker or anything else with `apt`.

The name comes from *kintsugi*, repairing broken pottery with gold. The phone it was built on has a badly cracked screen.

> [!WARNING]
> **This is an experiment, tested on one phone, with a pre-release kernel.**
>
> **Battery:** the Pixel 6a has a history of overheating batteries, and Linux replaces Android's battery protections. Kintsu keeps charging **off** unless you start it by hand, but that has only been checked for a short time. Don't leave the phone plugged in unattended, and don't use one with a swollen or damaged battery.
>
> **Your data:** unlocking the phone and installing this erases everything on it.

## The screen

![Start-up, home, networks and system screens](docs/images/screens.png)

![The menu, the first start and a battery alarm](docs/images/more-screens.png)

Three buttons run everything, because touch isn't supported. The hints on the right sit beside the real buttons.

**Try it without a phone:** download [design/prototype.html](design/prototype.html) and open it in a browser. It's the clickable design this was built from.

## What works

| | |
|---|---|
| Debian 13, SSH, `apt`, daily security updates | Yes |
| Docker | Not installed; the kernel is ready for it |
| Wi-Fi | Yes, starts by itself. Long-term stability not tested yet |
| USB networking | Yes, the phone is `172.16.42.1`. Reconnects after a replug |
| Display, power and volume buttons | Yes, animated at 60 pictures a second |
| Graphics chip | OpenGL ES 3.1 without a desktop, 151 to 762 MHz. No Vulkan |
| Compressed memory | Yes, on by default, for running more than the 5.5 GB would hold |
| Processor speed control | Yes, up to 1.6, 2.25 and 2.05 GHz. The top cores are held below their designed 2.8 GHz because of [heat](docs/HOW-IT-WORKS.md#processor-speed) |
| Chip temperature | Yes. The processor slows down from 75 °C, the graphics chip from 80 °C |
| Running from USB with the battery resting | Yes |
| Topping up the battery | Starts and stops on the phone. **A real charge from a low battery is not tested** |
| Touch, sound, camera, Bluetooth, mobile data, video encoding | No |

## First login

1. Plug the phone into your computer. Once per computer, run `scripts/usb-net.sh`.
2. `ssh pixel@172.16.42.1`. The starting password is `kintsu`, and you choose your own straight away.
3. Join Wi-Fi: `pixel wifi`.

| From | Password | Key | Root |
|---|---|---|---|
| USB cable | Yes | Yes | With the project's key |
| Wi-Fi | No | Yes | Never |

The image accepts the keys in `private/login_keys`; `scripts/setup.sh` puts this computer's own key there. To add another computer, log in over USB and run `pixel keys add`.

## Using the phone

- **Power:** screen on or off. It turns off after 30 seconds.
- **Volume Up / Down:** back or next: home, networks, system.
- **Hold Power for a second:** menu. It closes by itself after 10 seconds.
  - **Volume Up:** charge for 60 minutes, or stop charging. Stay with the phone.
  - **Volume Down:** shut down. Unplug the cable when asked.
  - **Power:** cancel.

## The `pixel` command

Type `pixel` for a menu, or use the commands directly. From another computer: `ssh kintsu pixel status`.

![pixel status and pixel history](docs/images/command.png)

| Command | What it does |
|---|---|
| `pixel status`, `--watch`, `--json` | Battery, network and storage at a glance, live, or for a script |
| `pixel test`, `pixel test full` | Checks that everything works; `full` adds storage and all 8 cores under load |
| `pixel history 24` | Heat, battery and Wi-Fi over time. Recorded once a minute, kept for one to two weeks |
| `pixel logs`, `pixel logs wifi -f` | What happened, by topic or service; `-f` follows |
| `pixel services`, `restart NAME` | What is running |
| `pixel wifi` | Shows the networks nearby and joins one |
| `pixel charge`, `on 60`, `off` | Shows, starts or stops charging. Only with someone beside the phone |
| `pixel screen on`, `off`, `networks`, `system` | The phone's own screen |
| `pixel speed`, `gpu 302` | Processor and graphics speed |
| `pixel time`, `zone`, `format`, `sync`, `server`, `set` | Time zone, 12 or 24 hours, network time |
| `pixel name`, `password`, `keys`, `update` | The phone's name, your password, who may log in over Wi-Fi, software updates |
| `pixel restart`, `off` | Asks first |
| `gpu-check` | Draws on the graphics chip and checks every pixel |

## Examples

**A shorter login.** Copy [examples/ssh-config](examples/ssh-config) into `~/.ssh/config`, then `ssh kintsu`.

**A website in Docker, started from your computer.** On the phone, once:

```bash
sudo apt install docker.io && sudo usermod -aG docker pixel
```

On your computer, once, with the shortcut above:

```bash
docker context create kintsu --docker "host=ssh://kintsu"
```

Then, in [examples/website](examples/website):

```bash
docker --context kintsu compose up -d --build
```

The files are read on your computer, and the container runs on the phone. Folders in `volumes:` mean folders on the phone, so copy your files into the image, as this example does. Anyone who can log in as `pixel` can then control the whole phone through Docker.

**The graphics chip in a container:** [examples/graphics](examples/graphics) draws test pictures and checks every pixel. For your own container, copy its device, volume and environment lines.

**A faster graphics chip:** 302 MHz settles near 69 °C under constant load. 471 MHz reached 75 °C in half a minute, so keep an eye on it.

```bash
pixel speed gpu 471
```

## Building it yourself

You need a Pixel 6a you can erase, Linux with Docker, and [Google's factory image](https://developers.google.com/android/images#bluejay) for the Wi-Fi firmware, which can't be shared here.

```bash
git clone https://github.com/NISCHALPI/pixel6a-server.git && cd pixel6a-server
```

```bash
scripts/build.sh ~/Downloads/bluejay-*-factory-*.zip
```

That downloads pinned sources, builds the kernel, the graphics driver and Debian, and starts the result in an emulator to check it. It takes an hour or two the first time and doesn't touch the phone.

Then **[install it](docs/INSTALL.md)**. To change something, see **[building and changing it](docs/BUILDING.md)**.

## Layout

| Path | Contents |
|---|---|
| `design/` | The clickable prototype and the bowl drawing |
| `docs/` | [How it works](docs/HOW-IT-WORKS.md), [building and changing it](docs/BUILDING.md), [install and recovery](docs/INSTALL.md), [ideas and open problems](docs/ROADMAP.md) |
| `examples/` | Small things to run on the server |
| `kernel/` | Kernel options, the charging, display and USB patches, the graphics chip's hardware description, the processor's speed limits |
| `initramfs/` | Early boot: storage guard, charging check, start-up animation, rescue login |
| `rootfs/` | How the Debian image is made. Our own files are in `rootfs/overlay/` |
| `screen/` | The program that draws the phone's screen, and the tearing test |
| `scripts/` | Everything you run on the computer. Start with `build.sh` |
| `docker/` | Containers used for building and testing |
| `tests/` | Automated tests: `scripts/test.sh` runs them all. `tests/phone/` has load, speed and cable tests for a real phone |
| `private/`, `work/`, `config.env` | Your keys, downloads and settings. **Ignored by git** |

**Back up `private/`.** It holds the project's root key.

## Licence and credits

Kintsu's own code is under the [MIT licence](LICENSE). The kernel patches are GPL-2.0, and other parts keep their own licences: see [THIRD-PARTY.md](THIRD-PARTY.md).

The 6a kernel, Wi-Fi, graphics and boot work is from [Omamobile](https://github.com/omamobile/omamobile) and its contributors.

Not affiliated with Google. Pixel is a trademark of Google LLC.
