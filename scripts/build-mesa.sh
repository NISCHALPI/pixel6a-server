#!/usr/bin/env bash
# The graphics driver (Mesa 26.2.4 plus the Mali-G78 entry) as work/out/mesa.tar.gz, for /opt/mesa.
# Debian's own Mesa does not know this GPU. OpenGL ES without a window system; no Vulkan for the G78.
source "$(dirname "$0")/lib.sh"
V=26.2.4 SUM=bce5f7fbebb934373b86c999a064d52fb5065878dc57f287f95346648ec832e9; M=$WORK/mesa; mkdir -p "$M"; cd "$M"
echo "$SUM  mesa-$V.tar.xz" | sha256sum -c --quiet 2>/dev/null || { curl -fsSLO "https://archive.mesa3d.org/mesa-$V.tar.xz"; echo "$SUM  mesa-$V.tar.xz" | sha256sum -c; }
if [[ ! -f mesa-$V/.patched ]]; then
  rm -rf "mesa-$V"; tar -xf "mesa-$V.tar.xz"
  for p in "$WORK"/device-ref/packages/mesa/000[1-4]*.patch; do patch -d "mesa-$V" -p1 --fuzz=0 -s < "$p"; done; touch "mesa-$V/.patched"
fi
docker image inspect pixel6a-mesa >/dev/null 2>&1 || image mesa
docker run --rm --network none -u "$(id -u):$(id -g)" -e HOME=/tmp -v "$M:/m" -w "/m/mesa-$V" pixel6a-mesa nice -n 10 bash -ec '
O="--buildtype=release -Dvulkan-drivers= -Dplatforms= -Dglx=disabled -Dgallium-va=disabled -Dvalgrind=disabled -Dlibunwind=disabled -Dlmsensors=disabled -Dgles1=disabled"
if [ ! -f /m/native/.done ]; then   # its own shader compilers first: they run on this computer
  rm -rf /m/b1; meson setup /m/b1 . $O --prefix=/m/native -Dgallium-drivers=panfrost -Dtools=panfrost -Dllvm=enabled -Degl=disabled -Dgbm=disabled -Dmesa-clc=enabled -Dinstall-mesa-clc=true -Dprecomp-compiler=enabled -Dinstall-precomp-compiler=true
  ninja -C /m/b1 -j'"$JOBS"' install; touch /m/native/.done
fi
cat > /tmp/cross <<X
[binaries]
c = "aarch64-linux-gnu-gcc"
cpp = "aarch64-linux-gnu-g++"
ar = "aarch64-linux-gnu-gcc-ar"
strip = "aarch64-linux-gnu-strip"
pkg-config = "/usr/bin/pkg-config"
[properties]
pkg_config_libdir = "/usr/lib/aarch64-linux-gnu/pkgconfig:/usr/share/pkgconfig"
[host_machine]
system = "linux"
cpu_family = "aarch64"
cpu = "armv8"
endian = "little"
X
sed -i "s/\"/\x27/g" /tmp/cross
export PATH=/m/native/bin:$PATH; rm -rf /m/b2 /m/dest
meson setup /m/b2 . $O --cross-file /tmp/cross --prefix=/opt/mesa --libdir=lib -Dgallium-drivers=panfrost,softpipe -Dllvm=disabled -Degl=enabled -Dgbm=enabled -Dglvnd=disabled -Dgles2=enabled -Dmesa-clc=system -Dprecomp-compiler=system
DESTDIR=/m/dest ninja -C /m/b2 -j'"$JOBS"' install; rm -rf /m/dest/opt/mesa/include /m/dest/opt/mesa/lib/pkgconfig
aarch64-linux-gnu-strip --strip-unneeded $(find /m/dest -name "*.so*" -type f)'
# a drawing test that checks every pixel (from the 6a's GPU bring-up)
cp "$WORK/device-ref/device/bluejay/bringup/bluejay-gpu-smoke.c" "$M/smoke.c"; mkdir -p "$M/dest/opt/mesa/bin"
docker run --rm --network none -u "$(id -u):$(id -g)" -v "$M:/m" -v "$ROOT/tests/phone:/g:ro" pixel6a-mesa sh -ec 'S=/m/mesa-'"$V"'
aarch64-linux-gnu-gcc -O2 -I$S/include -I$S/src/gbm/main -o /m/dest/opt/mesa/bin/gpu-smoke /m/smoke.c -L/m/dest/opt/mesa/lib -lEGL -lGLESv2 -lgbm -Wl,--allow-shlib-undefined
aarch64-linux-gnu-gcc -O2 -Wall -I$S/include -I$S/src/gbm/main -o /m/dest/opt/mesa/bin/gpu-load /g/gpu-load.c -L/m/dest/opt/mesa/lib -lEGL -lGLESv2 -lgbm -Wl,--allow-shlib-undefined
aarch64-linux-gnu-readelf -d /m/dest/opt/mesa/lib/*.so* /m/dest/opt/mesa/bin/gpu-smoke | grep NEEDED | sort -u'
tar -C "$M/dest/opt" --owner=0 --group=0 -czf "$WORK/out/mesa.tar.gz" mesa; ls -l "$WORK/out/mesa.tar.gz"
