# Ideas and open problems

## Fix first
- [ ] **Restart limit:** slot B falls back to Android after 3 restarts ([details](INSTALL.md#slot-bs-restart-limit)). Marking the slot as good writes to a protected partition, and upstream has that on hold, so it needs care.
- [ ] Test `battery-charge` on the phone, with someone watching.
- [ ] Run for several hours: Wi-Fi stability, temperature under load.
- [ ] Give the USB network a fixed name.

## Features
- [ ] Container dashboard, and use it for the QR code
- [ ] Alerts when a service stops or the battery gets warm
- [ ] Quick actions on the screen: restart Docker, Wi-Fi or the phone
- [ ] Graphs of temperature, load and traffic
- [ ] Secure remote access
- [ ] Nightly backups to a computer
