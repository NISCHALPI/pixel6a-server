#!/usr/bin/env bash
# Runs a command on the phone as root, or logs in. Over the USB cable: root is not allowed from other networks.
source "$(dirname "$0")/lib.sh"
ip=172.16.42.1; timeout 3 bash -c ": < /dev/tcp/$ip/22" 2>/dev/null || die "no phone on the USB cable (once per computer: scripts/usb-net.sh)"
exec ssh -i "$KEY" -o UserKnownHostsFile="$PRIVATE/known_hosts" -o StrictHostKeyChecking=accept-new -o HostKeyAlias=pixel6a -o ConnectTimeout=6 root@"$ip" "$@"
