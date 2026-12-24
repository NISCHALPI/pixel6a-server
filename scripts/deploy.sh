#!/usr/bin/env bash
# Copies rootfs/overlay onto the running phone and restarts what changed. No flashing, nothing erased.
source "$(dirname "$0")/lib.sh"
"$ROOT/scripts/test.sh"
say "Copying to the phone"
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; cp -r "$ROOT/rootfs/overlay/." "$t"; install -m755 "$WORK/screen/pixel-screen" "$t/usr/local/bin/"
tar -C "$t" -cf - --owner=0 --group=0 --mode=go-w --exclude=./etc/hostname --exclude=./etc/hosts --exclude=./etc/fstab --exclude=./etc/pixel6a . | "$ROOT/scripts/phone.sh" '
set -e; t=$(mktemp -d); tar -C $t -m -xpf -; cd $t; changed=
for f in $(find . -type f | cut -c3-); do cmp -s "$f" "/$f" || { install -D -m "$(stat -c %a "$f")" "$f" "/$f"; changed="$changed $f"; echo "updated /$f"; }; done
cd /; rm -rf $t; [ -n "$changed" ] || { echo "nothing to update"; exit 0; }
sync; systemctl daemon-reload
systemctl enable -q usb-link gpu-start cpu-speed health-log
for s in status-screen battery-watch low-battery usb-link health-log; do case "$changed" in *$s*) systemctl restart $s;; *bin/pixel-screen*) [ $s != status-screen ] || systemctl restart $s;; esac; done
sleep 3; systemctl is-active status-screen battery-watch low-battery usb-link; battery-status check'
