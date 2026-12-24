#!/bin/sh
# The battery's guards, with a pretend phone: charging must never go on without a time limit.
#   guard_test.sh DIR      DIR: rootfs/overlay/usr/local/sbin
set -e; T=$(mktemp -d); trap 'rm -rf $T' EXIT; D=$T/run; mkdir -p $T/bin $D $T/cpu/policy0
no() { echo "FAIL $1"; exit 1; }
for f in battery-charge battery-watch; do sed "s#/sys/module/max77759_charger/parameters/allow_charge#$T/allow#; s#/sys/class/power_supply/max77759-charger/online#$T/online#; s#/run/#$D/#g; s#/sys/devices/system/cpu/cpufreq#$T/cpu#; s#^while sleep 30; do#for once in 1; do#" $1/$f > $T/bin/$f; done
printf '#!/bin/sh\n[ "$1" = is-active ] && exit 0; echo "$@" >> %s/calls\n' $T > $T/bin/systemctl
printf '#!/bin/sh\n[ ! -e %s/notimer ]\n' $T > $T/bin/systemd-run
printf '#!/bin/sh\n[ ! -e %s/hot ] || { echo "UNSAFE battery is hot"; exit 1; }\n' $T > $T/bin/battery-status
printf '#!/bin/sh\n' > $T/bin/wall; chmod +x $T/bin/*; PATH=$T/bin:$PATH
yes() { [ "$(cat $T/allow)" = "$1" ] || no "$2 (allow is $(cat $T/allow))"; echo "ok   $2"; }
echo 1 > $T/online; echo 300000 > $T/cpu/policy0/cpuinfo_min_freq; echo 1598000 > $T/cpu/policy0/cpuinfo_max_freq
battery-charge on 5 >/dev/null; yes 1 "charging starts with a timer"
: > $T/notimer; battery-charge on 5 >/dev/null && no "should have failed"; yes 0 "no new timer: charging stops, even if it was on"
rm $T/notimer; battery-charge on 5 >/dev/null; echo Y > $T/allow; battery-watch; yes Y "the watcher leaves a timed charge alone"
echo 1 > $D/charge-until; battery-watch >/dev/null; yes 0 "time long over: the watcher stops it"
echo Y > $T/allow; rm -f $D/charge-until; battery-watch >/dev/null; yes 0 "no time limit at all: the watcher stops it"
echo Y > $T/allow; echo 999999999 > $D/charge-until; : > $T/hot; battery-watch >/dev/null; yes 0 "hot: charging stops"
grep -q 'stop docker' $T/calls && [ -e $D/docker-stopped ] && [ "$(cat $T/cpu/policy0/scaling_max_freq)" = 300000 ] || no "hot: Docker and the processor"; echo "ok   hot: Docker stops, the processor slows down"
rm $T/hot; battery-watch; [ "$(cat $T/cpu/policy0/scaling_max_freq)" = 1598000 ] || no "cool again"; echo "ok   cool again: full speed"
for f in poweroff shutdown; do sed "s#/sys/class/power_supply/max77759-charger/online#$T/online#; s#/usr/sbin/#echo ran #" $1/$f > $T/bin/$f; done; chmod +x $T/bin/*
poweroff 2>/dev/null && no "poweroff with the cable in"; shutdown -h now 2>/dev/null && no "shutdown with the cable in"
[ "$(shutdown -r now)" = "ran shutdown -r now" ] && [ "$(poweroff --anyway)" = "ran poweroff" ] || no "restart, or --anyway"
echo 0 > $T/online; [ "$(shutdown now)" = "ran shutdown now" ] || no "unplugged"; echo "ok   switching off asks to unplug first"
