#!/usr/bin/env bash
# Runs a command on the phone, or logs in. Over Wi-Fi if PHONE_WIFI_IP is set and answers, else USB.
source "$(dirname "$0")/lib.sh"
ip=172.16.42.1; [[ -z $PHONE_WIFI_IP ]] || ! timeout 2 bash -c ": < /dev/tcp/$PHONE_WIFI_IP/22" 2>/dev/null || ip=$PHONE_WIFI_IP
exec ssh -i "$KEY" -o UserKnownHostsFile="$PRIVATE/known_hosts" -o StrictHostKeyChecking=accept-new -o HostKeyAlias=pixel6a -o ConnectTimeout=6 root@"$ip" "$@"
