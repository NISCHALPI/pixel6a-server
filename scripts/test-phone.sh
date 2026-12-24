#!/usr/bin/env bash
# Checks a real, installed phone over the USB cable. It cleans up after itself.
#   test-phone.sh            Debian, services, login rules, battery, screen, graphics, Wi-Fi
#   test-phone.sh docker     containers too (Docker must be installed)
#   test-phone.sh restart    restarts the phone and checks that everything comes back
source "$(dirname "$0")/lib.sh"
p() { "$ROOT/scripts/phone.sh" "$@"; }
if [[ ${1:-} == restart ]]; then
  p 'mkdir -p /srv/kintsu-test; printf "[Unit]\nDescription=Kintsu test\n[Service]\nExecStart=/usr/bin/python3 -m http.server 8099 --directory /srv/kintsu-test\nDynamicUser=yes\n[Install]\nWantedBy=multi-user.target\n" > /etc/systemd/system/kintsu-test.service; echo survived > /srv/kintsu-test/index.html; systemctl daemon-reload; systemctl enable -q --now kintsu-test
    if command -v docker >/dev/null; then docker rm -f kintsu-test >/dev/null 2>&1; docker run -d --name kintsu-test --restart unless-stopped -p 8098:80 nginx:alpine >/dev/null; fi; cat /proc/sys/kernel/random/boot_id' > /tmp/kintsu-boot.$$
  old=$(tail -1 /tmp/kintsu-boot.$$); rm /tmp/kintsu-boot.$$; "$ROOT/scripts/restart-phone.sh" >/dev/null 2>&1 || die "the restart failed"
  s=$SECONDS; until [[ $(p cat /proc/sys/kernel/random/boot_id 2>/dev/null || echo "$old") != "$old" ]]; do (( SECONDS - s < 120 )) || die "not back after two minutes"; sleep 2; done; echo "ok   back over USB after $((SECONDS - s)) s"; sleep 15
  p 'r=0; t() { n=$1; shift; if "$@" >/dev/null 2>&1; then echo "ok   $n"; else echo "FAIL $n"; r=1; fi; }
    t "own service came back" sh -c "curl -s http://127.0.0.1:8099/ | grep -q survived"; if command -v docker >/dev/null; then t "container came back" sh -c "curl -s http://127.0.0.1:8098/ | grep -qi nginx"; docker rm -f kintsu-test >/dev/null; fi
    systemctl disable -q --now kintsu-test; rm -rf /etc/systemd/system/kintsu-test.service /srv/kintsu-test; systemctl daemon-reload
    t "start-up animation carried into Debian" sh -c "tr \"\\0\" \" \" < /proc/$(cat /run/pixel-screen.pid)/cmdline | grep -q -- --boot"; t "graphics chip on" test -c /dev/dri/renderD128; t "Wi-Fi reconnected" sh -c "nmcli -t -f STATE g | grep -qx connected"; t "nothing failed" sh -c "! systemctl --failed --no-legend | grep ."; t "battery safe" battery-status check; exit $r'
  exec "$0"
fi
p "docker=${1:-} bash -s" <<'E2'
r=0; T=$(mktemp -d /var/tmp/kintsu.XXXX); chmod 755 $T; trap 'rm -rf $T' EXIT
t() { local n=$1; shift; if "$@" > $T/log 2>&1; then echo "ok   $n"; else echo "FAIL $n"; head -3 $T/log | cut -c1-160; r=1; fi; }
s() { t "$1" sh -c "$2"; }
echo "-- Debian"
s "Debian 13 on our kernel" '. /etc/os-release; [ "$VERSION_ID" = 13 ] && uname -r | grep -q pixel6a'
s "systemd is happy" 'x=$(systemctl is-system-running); echo "$x"; systemctl --failed --no-legend; [ "$x" = running ]'
for u in ssh NetworkManager systemd-timesyncd unattended-upgrades battery-watch low-battery status-screen usb-link gpu-start cpu-speed wifi-start health-log; do s "service $u" "systemctl is-active $u"; done
s "clock is right" 'for i in 1 2 3 4 5 6 7 8 9 10 11 12; do timedatectl show -p NTPSynchronized --value | grep -x yes && exit 0; sleep 5; done; exit 1'
s "root disk is writable and grew" '[ "$(df --output=size -B1G / | tail -1)" -gt 90 ] && touch /var/tmp/x && rm /var/tmp/x'
s "logs survive restarts" '[ -d /var/log/journal ]'
echo "-- Your own services"
s "a service with limits" 'systemd-run -q --wait --collect -p MemoryMax=64M -p CPUQuota=50% -p DynamicUser=yes true'
s "a service that crashes is started again" 'systemd-run -q --collect --unit=kintsu-crash -p Restart=always -p RestartSec=1 sleep 1000; sleep 1; a=$(systemctl show -p MainPID --value kintsu-crash); kill -9 $a; sleep 3; b=$(systemctl show -p MainPID --value kintsu-crash); systemctl stop kintsu-crash; echo "$a $b"; [ "$b" -gt 0 ] && [ "$a" != "$b" ]'
s "a timer" "systemd-run -q --collect --unit=kintsu-timer --on-active=1 --timer-property=AccuracySec=100ms touch $T/timer; sleep 3; [ -e $T/timer ]"
s "a memory hog is stopped, not the phone" '! systemd-run -q --wait --collect -p MemoryMax=50M -p MemorySwapMax=0 python3 -c "b=bytearray(300*1024*1024)"'
s "compressed memory is on" 'swapon --noheadings --show=NAME | grep -x /dev/zram0 && grep -q "\[zstd\]" /sys/block/zram0/comp_algorithm && [ "$(sysctl -n vm.swappiness)" = 100 ]'
s "apt installs and removes a program" 'export DEBIAN_FRONTEND=noninteractive; apt-get -q update && apt-get -qy install --no-install-recommends hello && hello && apt-get -qy purge hello'
echo "-- Network and login"
s "internet by name, with HTTPS" 'curl -sS -m 15 -o /dev/null https://deb.debian.org/'
s "IPv4 to a second site" 'curl -4 -sS -m 15 -o /dev/null https://www.debian.org/'
L() { sshd -T -C user=$1,host=x,addr=$2,laddr=$3,lport=22 | grep -E "^(passwordauthentication|permitrootlogin)" | sort | cut -d" " -f2 | xargs; }
w=$(ip -4 -o addr show scope global | awk '$2 ~ /^wl/{print $4}' | cut -d/ -f1 | head -1)
[ "$(L pixel 172.16.42.2 172.16.42.1)" = "yes without-password" ] && echo "ok   USB: password or key" || { echo "FAIL USB login rules"; r=1; }
[ "$(L pixel 172.16.42.2 ${w:-10.0.0.1})" = "no no" ] && echo "ok   Wi-Fi: only a key, never root" || { echo "FAIL Wi-Fi login rules"; r=1; }
s "only SSH is open to the network" "ss -Hltn | awk '{print \$4}' | grep -v -E '^(127\\.|\\[::1\\])' | grep -v -E ':22\$' > $T/open; [ -n \"\$(command -v docker)\" ] || ! grep . $T/open"
echo "-- Phone"
s "battery safe, charging not allowed" 'battery-status check && [ "$(cat /sys/module/max77759_charger/parameters/allow_charge)" = N ]'
s "charge limits" '[ "$(cat /sys/class/power_supply/max77759-charger/constant_charge_voltage_max)" -le 4000000 ] && [ "$(cat /sys/class/power_supply/max77759-charger/constant_charge_current_max)" -le 466680 ]'
s "watchdog" '[ "$(cat /sys/class/watchdog/watchdog0/state)" = active ]'
s "chip temperature" 'for z in /sys/class/thermal/thermal_zone*; do echo "$(cat $z/type) $(cat $z/temp)"; done | awk "/gpu-thermal/{f=(\$2>5000&&\$2<85000)}END{exit !f}"'
s "processor speed control, with its limits" 'f=/sys/devices/system/cpu/cpufreq; [ "$(cat $f/policy*/cpuinfo_max_freq | xargs)" = "1598000 2253000 2048000" ] && [ "$(cat $f/policy*/scaling_governor | sort -u)" = schedutil ] && [ "$(grep -l "^cpufreq-cpu" /sys/class/thermal/cooling_device*/type | wc -l)" = 3 ]'
s "graphics chip draws correctly" 'gpu-check'
s "graphics for the pixel user" 'setpriv --reuid pixel --regid pixel --init-groups env HOME=/home/pixel gpu-check'
s "pixel status" 'setpriv --reuid pixel --regid pixel --init-groups env HOME=/home/pixel pixel status | grep -q Battery'
pixel screen off; sleep 1; pixel screen on; sleep 5; pixel screen off; sleep 1
f=$({ cat /run/pixel-screen.log 2>/dev/null; journalctl -b -u status-screen -o cat; } | grep "frames," | tail -1); l=$(echo "$f" | sed -n 's/.*, \([0-9]*\) late.*/\1/p'); [ -n "$l" ] && [ "$l" -le 3 ] && echo "ok   smooth screen: $f" || { echo "FAIL screen: ${f:-no report}"; r=1; }
s "pixel test, as the pixel user" 'setpriv --reuid pixel --regid pixel --init-groups env HOME=/home/pixel pixel test'
s "no GPU, disk or kernel faults" '! dmesg | grep -i -E "panfrost.*(fault|timeout|error)|EXT4-fs error|I/O error|Oops:|BUG:|soft lockup"'
if [ "$docker" = docker ]; then echo "-- Containers"
  s "Docker runs" 'docker info'
  s "hello-world" 'docker run --rm hello-world | grep -q "Hello from Docker"'
  s "a website on a port" 'docker rm -f kt >/dev/null 2>&1; docker run -d --name kt -p 8097:80 nginx:alpine && sleep 2 && curl -s http://127.0.0.1:8097/ | grep -qi nginx'
  s "internet from inside" 'docker exec kt wget -q -T 15 -O /dev/null https://deb.debian.org/'
  s "it restarts by itself after a crash" 'docker update --restart unless-stopped kt; kill -9 $(docker inspect -f "{{.State.Pid}}" kt); sleep 4; [ "$(docker inspect -f "{{.State.Running}} {{.RestartCount}}" kt)" = "true 1" ]'
  s "two containers find each other by name" 'docker network create ktn; docker network connect ktn kt; docker run --rm --network ktn nginx:alpine wget -q -O /dev/null http://kt/; x=$?; docker rm -f kt; docker network rm ktn; exit $x'
  s "files on a volume stay" 'docker run --rm -v ktv:/d nginx:alpine sh -c "echo kept > /d/f"; docker run --rm -v ktv:/d nginx:alpine cat /d/f | grep -x kept; x=$?; docker volume rm ktv; exit $x'
  s "memory limit holds" '! docker run --rm -m 32m --memory-swap 32m nginx:alpine sh -c "head -c 200m /dev/zero | tail"'
  s "Compose" "mkdir $T/c; printf 'services:\n  a:\n    image: nginx:alpine\n    ports: [\"8096:80\"]\n' > $T/c/compose.yaml; cd $T/c; c='docker compose'; \$c version || c=docker-compose; \$c up -d && sleep 2 && curl -s http://127.0.0.1:8096/ | grep -qi nginx; x=\$?; \$c down; exit \$x"
  s "graphics chip inside a container" "printf 'FROM debian:trixie-slim\nRUN apt-get -q update && apt-get -qy install --no-install-recommends libdrm2 libexpat1 libstdc++6\n' | docker build -q -t ktg - && docker run --rm --device /dev/dri/renderD128 -v /opt/mesa:/opt/mesa:ro -e LD_LIBRARY_PATH=/opt/mesa/lib ktg /opt/mesa/bin/gpu-smoke; x=\$?; docker rmi ktg; exit \$x"
fi
[ $r = 0 ] && echo "ALL OK" || echo "SOMETHING FAILED"; exit $r
E2
