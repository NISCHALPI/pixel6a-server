# Runs the status service's facts and the pixel command against a made-up phone, then draws them.
F=/tmp/f; mkdir -p $F/bin $F/class/power_supply/max170xx_battery $F/class/power_supply/max77759-charger $F/class/net/wlan0/phy80211 $F/class/net/wlan0/statistics $F/class/net/usb0
B=$F/class/power_supply/max170xx_battery C=$F/class/power_supply/max77759-charger
echo 78 >$B/capacity; echo 312 >$B/temp; echo 3950000 >$B/voltage_now; echo 1 >$C/online; echo Discharging >$C/status; echo 1 >$F/class/net/usb0/carrier; echo 734003200 >$F/class/net/wlan0/statistics/rx_bytes
mk() { printf '#!/bin/sh\n%s\n' "$2" >$F/bin/$1; chmod +x $F/bin/$1; }
mk battery-status 'exit 0'; mk battery-charge 'echo "called $*" >>/tmp/charge'; mk loginctl 'echo " 3 0 root - 99 user - no -"'
mk iw 'printf "SSID: Home\033[2JWiFi\n signal: -58 dBm\n"'
mk ip 'echo "2: wlan0 inet 192.168.1.50/24 x"; echo "3: usb0 inet 172.16.42.1/24 x"'
mk nmcli 'printf "*:94:WPA2:5660 MHz:Home\n :33::2462 MHz:Evil\033[2J\\\\:net\n"'
mk systemctl 'printf "one.service loaded failed\ntwo.service loaded failed\n"'
export PATH=$F/bin:$PATH SCREEN_SYS=$F SCREEN_ALLOW=/tmp/allow SCREEN_UNTIL=/tmp/until SCREEN_LOW=/tmp/low SCREEN_SHADOW=/tmp/shadow PYTHONDONTWRITEBYTECODE=1; echo N >/tmp/allow
S="python3 -I /repo/rootfs/overlay/usr/local/sbin/status-screen --once" P="python3 /repo/rootfs/overlay/usr/local/bin/pixel"
ok() { echo "ok   $1"; }; has() { $S | grep -q -- "$1" || { echo "FAIL missing: $1"; $S; exit 1; }; }
has 'title=Battery resting'; has 'battery_text=78%'; has '^wifi=ssh root@192.168.1.50'; has '^wifi_note=on Home.*, with your key'; has 'Services	2 failed'; has 'People logged in	1'; ok "facts"
$S | grep -qP '[\x00-\x08\x0b-\x1f\x7f]' && { echo "FAIL control codes leaked"; exit 1; }; has 'net=33	0	Evil?\[2J:net'; ok "outside names cannot send control codes"
echo Y >/tmp/allow; echo $(( $(cut -d. -f1 /proc/uptime) + 1500 )) >/tmp/until; echo Charging >$C/status; has 'Charging slowly, 25 minutes left'; has 'charge=Stop charging'
$P charge | grep -q '25 minutes left' || exit 1; echo N >/tmp/allow; echo Discharging >$C/status; ok "charging shows the time left"
echo y | $P charge on 30 >/dev/null; echo n | $P charge on >/dev/null 2>&1; $P charge on </dev/null >/dev/null 2>&1; [ "$(cat /tmp/charge)" = "called on 30" ] || { echo FAIL; cat /tmp/charge; exit 1; }; ok "charging needs a yes from someone beside the phone"
echo 3550 mV >/tmp/low; has 'Battery nearly empty'; rm /tmp/low
echo 470 >$B/temp; mk battery-status 'echo "UNSAFE - UNPLUG THE PHONE:  battery is hot. "; exit 1'; has alarm=1; has 'detail=The battery is too hot'; has 'battery_text=47'; ok "alarm"
$P status | grep -q 'Unplug the phone now' && $P status | grep -q 'Linux' || exit 1; $P nonsense >/dev/null && exit 1; ok "pixel command"
{ $S; echo view=home; } >/tmp/s; /repo/work/screen/pixel-screen-host --picture /tmp/o.ppm /tmp/s 0.5 && [ "$(stat -c %s /tmp/o.ppm)" = 7776017 ] && ok "the drawing program takes them"
rm -r $B $C $F/class/net; $S >/dev/null && ok "nothing connected at all"
