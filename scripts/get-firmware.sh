#!/usr/bin/env bash
# Takes the three Wi-Fi files out of Google's factory image. They are Google's and
# Broadcom's: they stay in work/ and must not be published.
source "$(dirname "$0")/lib.sh"
zip=${1:-}; [[ -f $zip ]] || die "usage: get-firmware.sh bluejay-...-factory-XXXXXXXX.zip"
sum=$(sha256sum "$zip" | cut -d' ' -f1); echo "SHA-256 $sum (compare it with Google's page)"
[[ $zip != *-factory-*.zip || $zip == *"-factory-${sum:0:8}.zip" ]] || die "the checksum does not match the file name"
mkdir -p "$WORK/firmware/stock"
python3 -I - "$zip" "$WORK/firmware" <<'P'
import shutil, sys, zipfile
z = zipfile.ZipFile(sys.argv[1]); inner = next(i for i in z.infolist() if '/image-bluejay-' in i.filename)
with zipfile.ZipFile(z.open(inner)) as i:
    for n in ('vendor.img', 'boot.img'):
        with i.open(n) as s, open(f'{sys.argv[2]}/{n}', 'wb') as d: shutil.copyfileobj(s, d, 1 << 22)
P
docker run --rm --network none -u "$(id -u):$(id -g)" -v "$WORK/firmware:/f" pixel6a-image sh -ec 'cd /f/stock; for n in fw_bcmdhd.bin bcmdhd.cal bcmdhd_clm.blob_ROW; do debugfs -R "dump /firmware/$n $n" ../vendor.img 2>/dev/null; test -s $n; done; ls -l'
say "Settings from this image, into config.env"
[[ -f $ROOT/config.env ]] || cp "$ROOT/config.example.env" "$ROOT/config.env"
new=$(python3 -I "$WORK/aosp/avb/avbtool.py" info_image --image "$WORK/firmware/boot.img" | sed -nE 's/^Rollback Index: +/ROLLBACK_INDEX=/p; s/.*os_version -> .([0-9.]+).*/OS_VERSION=\1/p; s/.*security_patch -> .([0-9-]+).*/SECURITY_PATCH=\1/p')
[[ $(grep -c = <<< "$new") == 3 ]] || die "could not read the Android version from boot.img"
while IFS='=' read -r k v; do sed -i "/^$k=/d" "$ROOT/config.env"; echo "$k=$v" >> "$ROOT/config.env"; done <<< "$new"; echo "$new"
rm -f "$WORK/firmware/vendor.img" "$WORK/firmware/boot.img"
