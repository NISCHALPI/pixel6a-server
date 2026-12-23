#!/bin/sh
# First process of the emulated machine: finishes the Debian install, then powers off.
export PATH=/usr/sbin:/usr/bin:/sbin:/bin HOME=/root DEBIAN_FRONTEND=noninteractive LC_ALL=C.UTF-8
fin() { set +e; trap - EXIT; cd /; sync; umount /mnt/o 2>/dev/null; mount -o remount,ro /; sync; echo o > /proc/sysrq-trigger; sleep 60; }
trap 'echo STAGE2-FAIL; fin' EXIT
mount -t proc proc /proc; mount -t sysfs sys /sys; mount -t devtmpfs dev /dev 2>/dev/null; mkdir -p /dev/pts; mount -t devpts devpts /dev/pts; mount -t tmpfs t /run; mount -o remount,rw /
/debootstrap/debootstrap --second-stage || { tail -30 /debootstrap/debootstrap.log; exit 1; }
set -e
ip link set lo up; i=$(ls /sys/class/net | grep -E '^(eth|en)' | head -1); ip link set "$i" up; ip addr add 10.0.2.15/24 dev "$i"; ip route add default via 10.0.2.2; echo nameserver 10.0.2.3 > /etc/resolv.conf
for s in 'deb.debian.org/debian trixie' 'deb.debian.org/debian trixie-updates' 'security.debian.org/debian-security trixie-security'; do echo "deb http://$s main non-free-firmware"; done > /etc/apt/sources.list
printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d; chmod +x /usr/sbin/policy-rc.d
install -d /etc/apt/keyrings; curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
gpg --show-keys --with-colons /etc/apt/keyrings/docker.asc | grep -q 9DC858229FC7DD38854AE2D88D81803C0EBFCD88
echo 'deb [arch=arm64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian trixie stable' > /etc/apt/sources.list.d/docker.list
apt-get -q update; apt-get -qy -o Dpkg::Options::=--force-confold upgrade
apt-get -qy -o Dpkg::Options::=--force-confold install --no-install-recommends docker-ce docker-ce-cli containerd.io docker-compose-plugin python3 qrencode tzdata
mkdir -p /mnt/o; mount -o ro /dev/vdb /mnt/o; cp -a /mnt/o/. /; umount /mnt/o; chmod 755 /
tz=$(cat /etc/pixel6a/timezone); [ -f "/usr/share/zoneinfo/$tz" ] && ln -sf "/usr/share/zoneinfo/$tz" /etc/localtime
update-alternatives --set regulatory.db /lib/firmware/regulatory.db-upstream
systemctl disable getty@tty1 || true
systemctl enable ssh NetworkManager docker systemd-timesyncd first-boot boot-ready battery-watch low-battery display-refresh status-screen wifi-start
systemctl set-default multi-user.target; systemctl mask sleep.target suspend.target hibernate.target hybrid-sleep.target
passwd -l root; depmod -a "$(uname -r)"
for x in docker containerd qrencode python3 iw nmcli sshd; do command -v $x >/dev/null || { echo "missing $x"; exit 1; }; done
rm -f /etc/ssh/ssh_host_* /usr/sbin/policy-rc.d /stage2.sh; : > /etc/machine-id; apt-get clean; rm -rf /var/lib/apt/lists/* /tmp/*
trap - EXIT; echo STAGE2-OK; fin
