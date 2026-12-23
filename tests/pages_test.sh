F=/tmp/f; mkdir -p $F/bin $F/class/power_supply/max170xx_battery $F/class/power_supply/max77759-charger $F/class/net/wlan0/phy80211 $F/class/net/wlan0/statistics $F/class/net/usb0/statistics
echo 78 >$F/class/power_supply/max170xx_battery/capacity; echo 312 >$F/class/power_supply/max170xx_battery/temp; echo 734003200 >$F/class/net/wlan0/statistics/rx_bytes; echo 52428800 >$F/class/net/wlan0/statistics/tx_bytes
mk() { printf '#!/bin/sh\n%s\n' "$2" >$F/bin/$1; chmod +x $F/bin/$1; }
mk battery-status 'exit 0'; mk systemctl 'echo active'; mk iw 'printf "SSID: Home\033[2JWiFi\n signal: -58 dBm\n"'
mk ip 'case "$*" in *route*) echo "default via 192.168.1.1 dev wlan0";; *) echo "2: wlan0 inet 192.168.1.50/24 x"; echo "3: usb0 inet 172.16.42.1/24 x";; esac'
mk docker 'printf "nginx\trunning\tUp 3 days\nuptime-kuma\trunning\tUp 3 days (healthy)\nold-test\texited\tExited (1) 2 hours ago\n"'
mk nmcli 'printf "*:94:WPA2:5660 MHz:Home\n :33::2462 MHz:Coffee Shop\n"'
mk journalctl 'printf "example error one\nevil \033[31mred\033[2J text\n"'
export PATH=$F/bin:$PATH SCREEN_SYS=$F PYTHONDONTWRITEBYTECODE=1; echo 'http://{ip}:3000/' >/tmp/dash; export SCREEN_DASH=/tmp/dash
for p in 0 1 2 3 4 5; do python3 -I /w/rootfs/overlay/usr/local/sbin/status-screen --once $p >/tmp/p$p || exit 1; done
grep -lP '\x1b\[2J' /tmp/p? && { echo "FAIL control codes leaked"; exit 1; } || echo "ok   outside text cannot send control codes"
for p in 1 2 3 4 5; do sed 's/\x1b\[[0-9;]*m//g' /tmp/p$p; done
python3 -I - <<'P'
import re
L=[re.sub(r'\x1b\[[0-9;]*m','',l).rstrip('\n') for l in open('/tmp/p5')]
w=max(map(len,L)); assert w<=60; px=[]
for l in L:
    l=l.ljust(w); t=''.join('1 ' if c in '█▀' else '0 ' for c in l); b=''.join('1 ' if c in '█▄' else '0 ' for c in l)
    px+= [t,b]
S=8; H=len(px)*S
with open('/tmp/q.pgm','wb') as f:
    f.write(f'P5\n{w*S} {H}\n255\n'.encode())
    for r in px: f.write(b''.join(bytes([255*int(v)])*S for v in r.split())*S)
P
zbarimg -q --raw /tmp/q.pgm; [ "$(zbarimg -q --raw /tmp/q.pgm)" = http://192.168.1.50:3000/ ] && echo "ok   QR code scans to the right address"
echo 'javascript:alert(1)' >/tmp/dash; python3 -I /w/rootfs/overlay/usr/local/sbin/status-screen --once 5 | grep -q 'Bad address' && echo "ok   bad address refused"
