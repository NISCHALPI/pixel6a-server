# Pi-hole for your Tailscale devices

Blocks known advert and tracking sites for the devices on your tailnet. It joins Tailscale as its own device, `pihole`, and opens nothing on the Wi-Fi.

1. Copy this folder to the server and run `docker compose up -d` in it.
2. Open the sign-in link shown by `docker compose logs tailscale`.
3. Choose your password: `docker exec -it pihole-app-1 pihole setpassword`. The page is at `https://pihole.<your-tailnet>.ts.net/admin`.
4. Test it from your computer before switching anything over: `dig +short @<pihole's 100.x address> doubleclick.net` should print `0.0.0.0`.
5. On Tailscale's [DNS page](https://login.tailscale.com/admin/dns), add that 100.x address as a custom nameserver, then turn on **Override DNS servers**.
6. On the [Machines page](https://login.tailscale.com/admin/machines), turn off key expiry for `pihole`.

## Stronger blocking

Pi-hole starts with one list. In its page, open **Lists**, add these as blocklists, then run `docker exec pihole-app-1 pihole -g`. They refresh every Sunday.

- `https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/pro.txt`: adverts, trackers and scams
- `https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/popupads.txt`: pop-up adverts
- `https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/tif.medium.txt`: known dangerous sites

If a site breaks, find the blocked name in **Query Log** and allow it.

**If the server is off,** devices on the tailnet can't look up sites. Turn off **Override DNS servers**, or disconnect Tailscale on that device, until it is back.

**What it can't block:** adverts served from the same address as the page or video, and browsers that use their own "secure DNS".

Pi-hole lists which device looked up which site, and keeps it for a week.

Update: `docker compose pull && docker compose up -d`.
