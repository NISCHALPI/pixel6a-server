# Runs as root in the image container: check, shrink and convert for fastboot
set -euo pipefail; I=/r/work.img
e2fsck -fy $I >/dev/null 2>&1 || [ $? = 1 ]; e2fsck -fn $I >/dev/null 2>&1
resize2fs -M $I >/dev/null 2>&1; B=$(dumpe2fs -h $I 2>/dev/null | awk '/^Block count/{print $3}'); resize2fs $I $((B + 65536)) >/dev/null 2>&1; e2fsck -fn $I 2>/dev/null | tail -1
debugfs -R 'stat /usr/local/sbin/status-screen' $I 2>/dev/null | grep -q 'Mode:  0755'; debugfs -R 'ls /etc/ssh' $I 2>/dev/null | grep -q ssh_host_ && { echo "host keys in the image"; exit 1; }
img2simg $I /w/flash/userdata.img; chown "$OWNER" /w/flash/userdata.img; cd /w/flash; sha256sum userdata.img > ROOT_SHA256SUMS; chown "$OWNER" ROOT_SHA256SUMS; ls -l
