# Third-party work

| Part | From | Licence |
|---|---|---|
| `initramfs/init` | [Omamobile](https://github.com/omamobile/omamobile), changed: charging check, Debian names | MIT, below |
| `rootfs/overlay/etc/modprobe.d/pixel6a.conf`, `systemd/system.conf.d`, `systemd/sleep.conf.d` | Omamobile, some changed | MIT, below |
| `kernel/*.patch` | Changes the Linux kernel's `max77759_charger.c` | GPL-2.0 |
| `console.font` | Drawn from [DejaVu Sans Mono](https://dejavu-fonts.github.io/License.html) | Bitstream Vera / DejaVu |

The scripts download the rest at pinned versions: the kernel (GPL-2.0), Omamobile's device files, Android's image tools, Alpine and Debian packages, and Docker.

**The Wi-Fi firmware belongs to Google and Broadcom.** It isn't in this repo, and neither it nor images containing it (`userdata.img`) may be published.

## Omamobile

MIT License

Copyright (c) 2026 Derek Ross and Omamobile contributors

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
