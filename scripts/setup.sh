#!/usr/bin/env bash
# Downloads the pinned sources and tools into work/, and makes your login key.
source "$(dirname "$0")/lib.sh"
mkdir -p "$WORK/aosp" "$PRIVATE"; chmod 700 "$PRIVATE"
[[ -f $ROOT/config.env ]] || cp "$ROOT/config.example.env" "$ROOT/config.env"
# keys the pixel user may log in with over Wi-Fi: this computer's own, if it has one
[[ -f $KEY ]] || ssh-keygen -q -t ed25519 -N '' -C pixel6a-server -f "$KEY"
[[ -s $PRIVATE/login_keys ]] || cat ~/.ssh/id_*.pub > "$PRIVATE/login_keys" 2>/dev/null || { cp "$KEY.pub" "$PRIVATE/login_keys"; echo "you have no SSH key of your own: the project's key (private/) may log in instead"; }
pin() { # repo commit dir
  [[ -d $3/.git ]] || { git init -q "$3"; git -C "$3" remote add origin "$1"; }
  [[ $(git -C "$3" rev-parse -q --verify HEAD || true) == "$2" ]] && return
  git -C "$3" fetch -q --depth 1 origin "$2"; git -C "$3" checkout -q "$2"
}
say "Kernel source"; pin "$KERNEL_REPO" "$KERNEL_COMMIT" "$WORK/linux"
for p in "$ROOT"/kernel/*.patch; do
  if git -C "$WORK/linux" apply --reverse --check "$p" 2>/dev/null; then echo "already applied: ${p##*/}"
  else git -C "$WORK/linux" apply "$p"; echo "applied: ${p##*/}"; fi
done
say "Device files"; pin "$DEVICE_REPO" "$DEVICE_COMMIT" "$WORK/device-ref"
[[ $(git -C "$WORK/device-ref" config core.sparseCheckout || true) != true ]] || git -C "$WORK/device-ref" sparse-checkout disable
say "Image tools (checksums pinned upstream)"
cd "$WORK/aosp"
grep '^b64' "$WORK/device-ref/tools/toolchain.lock" | while read -r _ path sum url; do
  if ! echo "$sum  $path" | sha256sum -c --quiet 2>/dev/null; then
    mkdir -p "$(dirname "$path")"; curl -fsSL "$url" | base64 -d > "$path"; echo "$sum  $path" | sha256sum -c
  fi
done
t=alpine-minirootfs-$ALPINE-aarch64.tar.gz
echo "$ALPINE_SHA  $t" | sha256sum -c --quiet 2>/dev/null || { curl -fsSLO "https://dl-cdn.alpinelinux.org/alpine/v${ALPINE%.*}/releases/aarch64/$t"; echo "$ALPINE_SHA  $t" | sha256sum -c; }
python3 -I "$WORK/device-ref/tools/alpine-fetch.py" "$ALPINE" "$WORK/aosp/apks" dropbear e2fsprogs e2fsprogs-extra >/dev/null
say "Containers"; image kernel; image image; image screen
echo "sources and tools are ready"
