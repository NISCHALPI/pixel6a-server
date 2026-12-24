#!/usr/bin/env bash
# Gives this computer an address on the USB cable. Once per computer: the phone keeps the same USB address from start to start.
source "$(dirname "$0")/lib.sh"
n=; for d in /sys/class/net/*; do [[ $(readlink "$d/device/driver" 2>/dev/null || true) != *cdc_ncm ]] || n=${d##*/}; done
[[ -n $n ]] || die "no phone on USB"
nmcli con delete pixel6a-usb >/dev/null 2>&1 || true
nmcli con add type ethernet con-name pixel6a-usb ifname "$n" ipv4.method manual ipv4.addresses 172.16.42.2/24 ipv4.never-default yes ipv6.method disabled >/dev/null
nmcli con up pixel6a-usb >/dev/null; echo "phone at 172.16.42.1 through $n"
