#!/bin/sh
# First process of the emulated machine: finishes the Debian install, then powers off.
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin HOME=/root DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8
fin() { set +e; trap - EXIT; cd /; sync; umount /mnt/o 2>/dev/null; mount -o remount,ro /; sync; echo o > /proc/sysrq-trigger; sleep 60; }
trap 'echo STAGE2-FAIL; fin' EXIT
mount -t proc proc /proc; mount -t sysfs sys /sys; mount -t devtmpfs dev /dev 2>/dev/null; mkdir -p /dev/pts; mount -t devpts devpts /dev/pts; mount -t tmpfs t /run; mount -o remount,rw /
/debootstrap/debootstrap --second-stage || { tail -30 /debootstrap/debootstrap.log; exit 1; }
# the installer unmounts these when it is done
mountpoint -q /proc || mount -t proc proc /proc; mountpoint -q /sys || mount -t sysfs sys /sys; mountpoint -q /dev/pts || mount -t devpts devpts /dev/pts
set -e
ip link set lo up; i=$(ls /sys/class/net | grep -E '^(eth|en)' | head -1); ip link set "$i" up; ip addr add 10.0.2.15/24 dev "$i"; ip route add default via 10.0.2.2; echo nameserver 10.0.2.3 > /etc/resolv.conf
for s in 'deb.debian.org/debian trixie' 'deb.debian.org/debian trixie-updates' 'security.debian.org/debian-security trixie-security'; do echo "deb http://$s main non-free-firmware"; done > /etc/apt/sources.list
printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d; chmod +x /usr/sbin/policy-rc.d
apt-get -q update; apt-get -qy -o Dpkg::Options::=--force-confold upgrade
apt-get -qy -o Dpkg::Options::=--force-confold install --no-install-recommends python3 tzdata unattended-upgrades htop linux-sysctl-defaults systemd-zram-generator gum libdrm2 libexpat1 libstdc++6
mkdir -p /mnt/o; mount -o ro /dev/vdb /mnt/o; cp -a /mnt/o/. /; umount /mnt/o; chmod 755 /
tz=$(cat /etc/pixel6a/timezone); [ -f "/usr/share/zoneinfo/$tz" ] && ln -sf "/usr/share/zoneinfo/$tz" /etc/localtime
update-alternatives --set regulatory.db /lib/firmware/regulatory.db-upstream
systemctl disable getty@tty1 || true
systemctl enable ssh NetworkManager systemd-timesyncd unattended-upgrades first-boot boot-ready battery-watch low-battery display-refresh status-screen wifi-start usb-link gpu-start cpu-speed health-log
mkdir -p /etc/systemd/system-generators; ln -sf /dev/null /etc/systemd/system-generators/systemd-gpt-auto-generator   # it wants the whole-disk node, which is hidden on purpose
systemctl set-default multi-user.target; systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
# the starting password is meant to be known: passwords only work over USB, and this one must be changed at the first login
useradd -m -s /bin/bash -G sudo,render,video,systemd-journal -c 'Pixel server' pixel; echo pixel:kintsu | chpasswd; chage -d 0 pixel
install -d -m700 -o pixel -g pixel /home/pixel/.ssh; install -m600 -o pixel -g pixel /etc/pixel6a/login_keys /home/pixel/.ssh/authorized_keys; rm /etc/pixel6a/login_keys
passwd -l root; depmod -a "$(uname -r)"
mkdir -p /run/sshd; ssh-keygen -A >/dev/null; sshd -t; if command -v docker; then echo "docker should not be here"; exit 1; fi
for x in python3 iw nmcli sshd htop pixel gpu-check; do command -v $x >/dev/null || { echo "missing $x"; exit 1; }; done
rm -f /etc/ssh/ssh_host_* /usr/sbin/policy-rc.d /stage2.sh; : > /etc/machine-id; apt-get clean; rm -rf /var/lib/apt/lists/* /tmp/*
trap - EXIT; echo STAGE2-OK; fin
