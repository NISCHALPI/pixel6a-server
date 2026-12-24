# Runs as root in the image container (scripts/build-rootfs.sh). /r: Docker volume
set -euo pipefail
if [ ! -f /r/base.done ]; then
  rm -rf /r/base; debootstrap --foreign --arch=arm64 --variant=minbase --include="$(grep -v '^#' /repo/rootfs/packages.txt | xargs | tr ' ' ,)" trixie /r/base http://deb.debian.org/debian > /tmp/log 2>&1 || { tail /tmp/log; exit 1; }
  touch /r/base.done
fi
rm -rf /r/base/usr/lib/modules; mkdir -p /r/base/usr/lib/modules; cp -r /w/out/modroot/lib/modules/. /r/base/usr/lib/modules/
install -m755 /repo/rootfs/stage2.sh /r/base/stage2.sh
rm -f /r/work.img /r/ovl.img; mke2fs -q -t ext4 -L omamobile-root -d /r/base /r/work.img 5G
O=/tmp/o; cp -r --preserve=mode /repo/rootfs/overlay $O
install -m755 /w/screen/pixel-screen $O/usr/local/bin/pixel-screen
mkdir -p $O/opt; tar -C $O/opt -xzf /w/out/mesa.tar.gz   # the graphics driver
B=$O/usr/lib/firmware/brcm N=brcmfmac4389c1-pcie F=/w/firmware/stock; mkdir -p $B $O/root/.ssh $O/var/lib/omamobile
cp $F/fw_bcmdhd.bin $B/$N.bin; cp $F/bcmdhd.cal "$B/$N.google,gs101-bluejay.txt"; cp $F/bcmdhd_clm.blob_ROW "$B/$N.google,gs101-bluejay.clm_blob"
cp /repo/private/pixel6a_ed25519.pub $O/root/.ssh/authorized_keys; echo "$TIMEZONE" > $O/etc/pixel6a/timezone; cp /repo/private/login_keys $O/etc/pixel6a/login_keys
chown -R 0:0 $O; chmod -R go-w $O; find $O -type d -exec chmod 755 {} +; chmod 644 $B/*; chmod 700 $O/root $O/root/.ssh; chmod 600 $O/root/.ssh/authorized_keys
mke2fs -q -t ext4 -O ^has_journal -d $O /r/ovl.img 96M
