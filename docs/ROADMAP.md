# Ideas and open problems

## Fix first
- [x] **Restart limit: accepted.** After about 3 restarts per slot, the phone stops in the bootloader, with nothing erased. `scripts/restart-phone.sh` resets the counter ([details](INSTALL.md#the-restart-limit)). Marking a slot as good would remove the limit, but it means writing to the protected `devinfo` partition. This phone's record is version 3.19, and Omamobile only trusts the layout of 3.15 ([#804](https://github.com/omamobile/omamobile/issues/804), [#252](https://github.com/omamobile/omamobile/issues/252)). **Don't write to it** unless they confirm 3.19.
- [ ] Test a real charge from about 80%, with someone watching.
- [ ] Run for several days: Wi-Fi stability, temperature under load (`pixel history` records both).
- [ ] Keep a record of kernel crashes. After a test crash the phone was back in 22 seconds with its data, but nothing says why it crashed (`/sys/fs/pstore` is empty).
- [x] Give the USB network a fixed name.
- [x] Volume Up once seemed to stop registering. Measured at the pins, 37 of 37 presses arrived; `pixel logs screen` lists them.

## Features
- [ ] A real display driver, so pictures need no copying
- [x] Processor speed control
- [ ] Desktop window support in the graphics driver, if an app needs it
- [ ] Alerts when a service stops or the battery gets warm
- [ ] Secure remote access, such as Tailscale
- [ ] Nightly backups to a computer
