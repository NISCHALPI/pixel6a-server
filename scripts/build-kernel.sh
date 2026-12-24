#!/usr/bin/env bash
# Kernel, modules and device trees. About 40 minutes the first time, then only what changed.
source "$(dirname "$0")/lib.sh"
mkdir -p "$WORK/build" "$WORK/out"
kbuild bash -ec '
M="make -s O=/w/build ARCH=arm64 LLVM=1"
cp /w/build/.config /tmp/old 2>/dev/null || :
$M defconfig
scripts/kconfig/merge_config.sh -m -O /w/build /w/build/.config /w/device-ref/kernel/configs/omamobile.config /repo/kernel/pixel6a.config > /w/build/merge.log 2>&1
$M olddefconfig
bad=0; while read -r l; do grep -qxF -- "$l" /w/build/.config || { echo "option not granted: $l"; bad=1; }; done < <(grep ^CONFIG_ /repo/kernel/pixel6a.config); exit $bad'
say "Compiling with $JOBS jobs (log: work/build/build.log)"
kbuild nice -n 10 make O=/w/build ARCH=arm64 LLVM=1 -j"$JOBS" Image Image.gz dtbs modules > "$WORK/build/build.log" 2>&1 || { grep -E 'error:|Error [0-9]' "$WORK/build/build.log" | head; die "kernel build failed"; }
say "Modules and device trees"
kbuild bash -ec '
M="make -s O=/w/build ARCH=arm64 LLVM=1"; V=$($M kernelrelease)
rm -rf /w/out/modroot; $M INSTALL_MOD_PATH=/w/out/modroot INSTALL_MOD_STRIP=1 modules_install; rm -f /w/out/modroot/lib/modules/$V/build
D=/w/build/arch/arm64/boot/dts/exynos/google/gs101-bluejay.dtb; cp $D /w/out/gs101-bluejay-nowifi.dtb
for o in wifi-pool wifi-reviewed-controller wifi-endpoint; do dtc -q -@ -I dts -O dtb -o /tmp/$o.dtbo /w/device-ref/device/bluejay/overlays/$o.dtso; done
fdtoverlay -i $D -o /w/out/gs101-bluejay-wifi.dtb /tmp/wifi-pool.dtbo /tmp/wifi-reviewed-controller.dtbo /tmp/wifi-endpoint.dtbo
for o in gpu cpu-speed; do dtc -q -@ -I dts -O dtb -o /tmp/$o.dtbo /repo/kernel/$o.dtso; done; fdtoverlay -i /w/out/gs101-bluejay-wifi.dtb -o /w/out/gs101-bluejay-gpu.dtb /tmp/gpu.dtbo /tmp/cpu-speed.dtbo
# the top speeds that stay cool enough: see kernel/cpu-speed.dtso
for o in 0/opp-1704 0/opp-1803 2/opp-2188 2/opp-2252 2/opp-2401 2/opp-2507 2/opp-2630 2/opp-2704 2/opp-2802; do fdtput -r /w/out/gs101-bluejay-gpu.dtb /opp-table-${o}000000; done
for m in phy-gs201-pcie pcie-gs201 brcmfmac overlay veth br_netfilter clk-acpm panfrost gs101_acpm_tmu; do find /w/out/modroot -name $m.ko | grep -q . || { echo "missing module $m"; exit 1; }; done
echo "kernel $V: $(find /w/out/modroot -name "*.ko" | wc -l) modules"'
