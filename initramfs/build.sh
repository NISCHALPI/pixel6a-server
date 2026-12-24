# Runs in the image container (scripts/build-boot.sh). /repo: this repo, /w: work/
set -euo pipefail; umask 022
S=/tmp/stage I=/w/flash T=/tmp; mkdir $S
tar -xzf /w/aosp/alpine-minirootfs-*-aarch64.tar.gz -C $S
for a in /w/aosp/apks/*.apk; do tar -xzf "$a" -C $S --exclude=.PKGINFO --exclude='.SIGN.*' --exclude='.*.sh' 2>/dev/null; done
for f in sbin/e2fsck usr/sbin/resize2fs usr/sbin/dumpe2fs usr/sbin/dropbear; do [ -x $S/$f ] || { echo "missing $f"; exit 1; }; done
install -m755 /repo/initramfs/init $S/init; E=$S/etc
install -m755 /w/screen/pixel-screen $S/bin/pixel-screen       # the start-up animation
echo google,gs101-bluejay > $E/omamobile-compatible           # board checks, including the charge gate
echo omamobile-root > $E/omamobile-root-label                 # only ever mount a disk with this label
echo persistent-development > $E/omamobile-root-mode           # stay in rescue after a failed start
echo no > $E/omamobile-usb-recovery                            # do not restart just because no computer is attached
echo 'boot_b vendor_boot_b dtbo_b userdata' > $E/omamobile-ufs-rw; echo running > $E/omamobile-ufs-rw-slot
echo 'Pixel 6a server' > $E/omamobile-usb-product
install -d -m700 $S/root/.ssh; install -m600 /repo/private/pixel6a_ed25519.pub $S/root/.ssh/authorized_keys; chown -R 0:0 $S
(cd $S; find . -print0 | sort -z | cpio -0 -o -H newc -R 0:0 --quiet) > $T/i.cpio; lz4 -l -9 -f -q $T/i.cpio $T/initramfs.lz4

M="python3 /w/aosp/mkbootimg/mkbootimg.py" AVB="python3 -I /w/aosp/avb/avbtool.py" K=/w/aosp/avb/test/data/testkey_rsa4096.pem
CMD="console=tty0 earlycon=exynos4210,0x10A00000 clk_ignore_unused pd_ignore_unused printk.devkmsg=on fbcon=font:TER16x32 panic=10 bootconfig"
lz4 -l -9 -f -q /w/build/arch/arm64/boot/Image $T/Image.lz4; : | cpio -o -H newc --quiet > $T/empty.cpio
$M --header_version 4 --kernel $T/Image.lz4 --ramdisk $T/empty.cpio --cmdline '' --os_version "$OS_VERSION.0.0" --os_patch_level "${SECURITY_PATCH%-*}" --output $T/boot.img
# An unlocked bootloader accepts any key, but wants a footer. The index is Android's own, never higher.
salt=$(sha256sum $T/boot.img | cut -d' ' -f1)
$AVB add_hash_footer --image $T/boot.img --partition_name boot --partition_size 0x4000000 --algorithm SHA256_RSA4096 --key $K --salt "$salt" --rollback_index "$ROLLBACK_INDEX" --prop "com.android.build.boot.os_version:$OS_VERSION" --prop "com.android.build.boot.security_patch:$SECURITY_PATCH"
$AVB verify_image --image $T/boot.img --key $K; cp $T/boot.img $I/boot.img
vendor_boot() { # device tree, output: one copy per chip revision
  dtc -q -I dtb -O dts "$1" > $T/b.dts; grep -q 'soc_id = <0x984500[01] ' $T/b.dts
  for id in 0x9845001 0x9845000; do sed -E "s/soc_id = <0x984500[01] /soc_id = <$id /" $T/b.dts | dtc -q -I dts -O dtb -o $T/$id.dtb -; done
  cat $T/0x9845001.dtb $T/0x9845000.dtb > $T/dtb.img
  $M --header_version 4 --pagesize 0x800 --vendor_cmdline "$CMD" --dtb $T/dtb.img --ramdisk_type 1 --ramdisk_name '' --vendor_ramdisk_fragment $T/initramfs.lz4 --vendor_boot "$2"
}
vendor_boot /w/out/gs101-bluejay-gpu.dtb $I/vendor_boot.img
vendor_boot /w/out/gs101-bluejay-wifi.dtb $I/vendor_boot-nogpu.img
vendor_boot /w/out/gs101-bluejay-nowifi.dtb $I/vendor_boot-nowifi.img
dtc -q -@ -I dts -O dtb -o $T/o.dtbo /w/device-ref/device/bluejay/bluejay-m1-overlay.dts
python3 -I /w/aosp/libufdt/utils/src/mkdtboimg.py create $I/dtbo.img --page_size=4096 --id=0x20506 --rev=0x10000 $T/o.dtbo
cp $T/initramfs.lz4 /w/out/initramfs.cpio.lz4; chown "$OWNER" $I/*.img /w/out/initramfs.cpio.lz4
cd $I; sha256sum boot.img vendor_boot.img vendor_boot-nogpu.img vendor_boot-nowifi.img dtbo.img > BOOT_SHA256SUMS; chown "$OWNER" BOOT_SHA256SUMS; ls -l
