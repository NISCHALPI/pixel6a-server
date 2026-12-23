#!/usr/bin/env bash
# Boots work/flash/userdata.img through the real early-boot image in the emulator and checks it.
# There is no battery chip there, so the safety watch must stop Docker: that is part of the test.
source "$(dirname "$0")/lib.sh"
docker run --rm -v "$WORK:/w:ro" -v "$VOLUME:/r" pixel6a-image sh -ec 'rm -f /r/disk.img /r/f.img; simg2img /w/flash/userdata.img /r/f.img; truncate -s 8G /r/disk.img
printf "label: gpt\nstart=2048,size=8192,name=boot_a\nstart=10240,size=8192,name=boot_b\nstart=18432,name=userdata\n" | sfdisk -q /r/disk.img; dd if=/r/f.img of=/r/disk.img bs=1M seek=9 conv=notrunc,sparse status=none; rm /r/f.img'
docker network inspect p6a-test >/dev/null 2>&1 || docker network create --subnet 10.99.7.0/24 p6a-test >/dev/null   # not Docker's own range, which the emulated phone uses
trap 'docker rm -f p6a-boot >/dev/null 2>&1 || true' EXIT; docker rm -f p6a-boot >/dev/null 2>&1 || true
docker run -d --name p6a-boot --network p6a-test -p 127.0.0.1:2226:2226 -v "$VOLUME:/r" -v "$WORK:/w:ro" pixel6a-image qemu-system-aarch64 -M virt -cpu cortex-a76 -accel tcg,thread=multi -smp 6 -m 4096 -nographic -no-reboot \
  -kernel /w/build/arch/arm64/boot/Image -initrd /w/out/initramfs.cpio.lz4 -device ich9-ahci,id=a -drive if=none,id=d,file=/r/disk.img,format=raw,cache=unsafe -device ide-hd,drive=d,bus=a.0 \
  -netdev user,id=n,hostfwd=tcp::2226-:22 -device virtio-net-pci,netdev=n -append 'console=tty0 console=ttyAMA0 clk_ignore_unused printk.devkmsg=on panic=10 androidboot.slot_suffix=_b' >/dev/null
v() { ssh -i "$KEY" -p 2226 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null -o LogLevel=ERROR -o ConnectTimeout=20 root@127.0.0.1 "$@"; }
for _ in $(seq 1 30); do sleep 6; ! v 'systemctl is-active -q docker' 2>/dev/null || { up=1; break; }; done; [[ ${up:-} ]] || { docker logs p6a-boot 2>&1 | tail -20; die "it did not start"; }
v 'set -e; uname -r; [ "$(cat /sys/module/max77759_charger/parameters/allow_charge)" = N ]; echo "charging not allowed: ok"
systemctl is-active ssh NetworkManager battery-watch low-battery status-screen >/dev/null; echo "services: ok"
[ "$(blockdev --getro /dev/sda1)" = 1 ]; echo "other slot read-only: ok"
for i in $(seq 1 12); do systemctl is-active -q docker || break; sleep 5; done; ! systemctl is-active -q docker; echo "safety stop: ok"
systemctl stop battery-watch; systemctl start docker; docker run --rm hello-world 2>/dev/null | grep -q "Hello from Docker"; echo "container: ok"'
