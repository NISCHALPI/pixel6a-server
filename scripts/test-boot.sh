#!/usr/bin/env bash
# Boots work/flash/userdata.img through the real early-boot image in the emulator and checks it.
# There is no battery chip there, so the alarm must be on: that is part of the test. With "docker" it also
# installs Docker the way a user would, and runs a container.
source "$(dirname "$0")/lib.sh"
docker run --rm -v "$WORK:/w:ro" -v "$VOLUME:/r" pixel6a-image sh -ec 'rm -f /r/disk.img /r/f.img; simg2img /w/flash/userdata.img /r/f.img; truncate -s 8G /r/disk.img
printf "label: gpt\nstart=2048,size=8192,name=boot_a\nstart=10240,size=8192,name=boot_b\nstart=18432,name=userdata\n" | sfdisk -q /r/disk.img; dd if=/r/f.img of=/r/disk.img bs=1M seek=9 conv=notrunc,sparse status=none; rm /r/f.img'
docker network inspect p6a-test >/dev/null 2>&1 || docker network create --subnet 10.99.7.0/24 p6a-test >/dev/null   # not Docker's own range, which the emulated phone uses
[[ ${KEEP:-} ]] || trap 'docker rm -f p6a-boot >/dev/null 2>&1 || true' EXIT; docker rm -f p6a-boot >/dev/null 2>&1 || true
docker run -d --name p6a-boot --network p6a-test -v "$KEY:/key:ro" -v "$VOLUME:/r" -v "$WORK:/w:ro" pixel6a-image qemu-system-aarch64 -M virt -cpu cortex-a76 -accel tcg,thread=multi -smp 6 -m 4096 -nographic -no-reboot \
  -kernel /w/build/arch/arm64/boot/Image -initrd /w/out/initramfs.cpio.lz4 -device ich9-ahci,id=a -drive if=none,id=d,file=/r/disk.img,format=raw,cache=unsafe -device ide-hd,drive=d,bus=a.0 \
  -netdev user,id=n,net=172.16.42.0/24,host=172.16.42.2,dns=172.16.42.3,dhcpstart=172.16.42.1,hostfwd=tcp::2226-172.16.42.1:22 -device virtio-net-pci,netdev=n -append 'console=tty0 console=ttyAMA0 clk_ignore_unused printk.devkmsg=on panic=10 androidboot.slot_suffix=_b' >/dev/null
# from inside the container, the emulated phone sees the address of the computer on the USB cable
v() { docker exec p6a-boot sh -c 'install -m600 /key /tmp/key; exec ssh -i /tmp/key -p 2226 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=10 "$@"' sh root@127.0.0.1 "$@"; }
for _ in $(seq 1 60); do sleep 3; ! v 'systemctl is-active -q status-screen' 2>/dev/null || { up=1; break; }; done; [[ ${up:-} ]] || { docker logs p6a-boot 2>&1 | tail -20; die "it did not start"; }
! docker run --rm --network p6a-test -v "$KEY:/key:ro" pixel6a-image sh -c 'install -m600 /key /tmp/key; ssh -i /tmp/key -p 2226 -o StrictHostKeyChecking=no -o ConnectTimeout=10 -o BatchMode=yes root@p6a-boot true' >/dev/null 2>&1 || die "root can log in from another network"; echo "ok   root refused from another network"
v 'set -e; ok() { echo "ok   $1"; }; not() { echo "FAIL $1"; exit 1; }
[ "$(cat /sys/module/max77759_charger/parameters/allow_charge)" = N ] || not "charging allowed"; ok "charging not allowed"
[ "$(hostname)" = kintsu ] || not hostname; ok "named kintsu"
! command -v docker >/dev/null || not "docker is there"; ok "no Docker"
for s in ssh NetworkManager battery-watch low-battery status-screen unattended-upgrades; do systemctl is-active -q $s || not "service $s"; done; for s in usb-link gpu-start cpu-speed health-log wifi-start display-refresh; do systemctl is-enabled -q $s || not "service $s"; done; ok "services"
[ "$(blockdev --getro /dev/sda1)" = 1 ] || not "other slot writable"; ok "other slot read-only"
[ "$(chage -l pixel | grep -c "must be changed")" -ge 1 ] || not "password not expired"; ok "starting password must be changed"
r() { sshd -T -C user=$1,host=x,addr=$2,laddr=$3,lport=22 | grep -E "^(passwordauthentication|permitrootlogin)" | sort | cut -d" " -f2 | xargs; }
[ "$(r pixel 172.16.42.2 172.16.42.1)" = "yes without-password" ] && [ "$(r pixel 192.168.1.9 192.168.1.5)" = "no no" ] && [ "$(r pixel 172.16.42.9 10.1.2.3)" = "no no" ] && [ "$(sysctl -n net.ipv4.conf.all.rp_filter)" = 1 ] || not "login rules"; ok "passwords and root only over USB"
[ "$(stat -c "%a %U" /home/pixel/.ssh/authorized_keys)" = "600 pixel" ] && [ "$(stat -c %a /)" = 755 ] || not "file rights"; [ -z "$(ls /etc/pixel6a | grep key)" ] || not "key left behind"; ok "login key"
setpriv --reuid pixel --regid pixel --init-groups env HOME=/home/pixel pixel status | grep -q "Unplug the phone now" || not "battery alarm"; ok "battery alarm without a battery chip"
unattended-upgrade --dry-run --debug 2>&1 | grep -i "allowed origins" | head -1 | grep -q "Debian-Security" || not updates; ok "security updates only"
LD_LIBRARY_PATH=/opt/mesa/lib ldd /opt/mesa/bin/gpu-smoke /opt/mesa/lib/libgallium-*.so | grep -q "not found" && not "graphics driver"; gpu-start | grep -q "not a Pixel 6a" || not "GPU guard"; cpu-speed | grep -q "not a Pixel 6a" || not "processor speed guard"; ok "graphics driver in place"
[ "$(cat /etc/pixel6a/gpu-mhz)" = 302 ] && infocmp xterm-ghostty >/dev/null && ok "settings"; sleep 5; [ -s /var/lib/pixel6a/history.csv ] || not history; setpriv --reuid pixel --regid pixel --init-groups pixel logs all -n 3 | grep -q kintsu || not "logs without a password"; [ "$(pixel time zone kathmandu >/dev/null; date +%z)" = +0545 ] || not "time zone"; command -v gum >/dev/null && ok "pixel command"; f=$(systemctl --failed --no-legend --plain | cut -d" " -f1 | grep -v display-refresh || true); [ -z "$f" ] || not "failed: $f"; ok "nothing failed"'
[[ ${1:-} == docker ]] || exit 0
v 'set -e; apt-get -q update >/dev/null; DEBIAN_FRONTEND=noninteractive apt-get -qy install docker.io >/tmp/log 2>&1 || { tail -5 /tmp/log; exit 1; }; systemctl stop battery-watch; systemctl start docker; docker run --rm hello-world 2>/dev/null | grep -q "Hello from Docker"; echo "ok   Docker, installed with apt"'
