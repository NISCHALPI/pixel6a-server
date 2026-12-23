# Shared settings and helpers; sourced by the other scripts.
set -euo pipefail
ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORK=$ROOT/work PRIVATE=$ROOT/private KEY=$ROOT/private/pixel6a_ed25519
# shellcheck disable=SC1091
source "$ROOT/config.example.env"
# shellcheck disable=SC1091
[[ ! -f $ROOT/config.env ]] || source "$ROOT/config.env"
KERNEL_REPO=https://github.com/latentoperator/linux-omarchy-mobile.git
KERNEL_COMMIT=720a495233734e4328a09c33c095d72a8291e1c4   # the commit tested on a 6a
DEVICE_REPO=https://github.com/omamobile/omamobile.git
DEVICE_COMMIT=0abae365dc980cf8b0531dbd43cb5b54ff49a92e
ALPINE=3.24.2 ALPINE_SHA=9bf70a7f18ea44094cbb5f70c58f9af129c8214745743db0e68e5502cc2ce773
VOLUME=pixel6a-root   # Docker volume for the root file system, whose files belong to root
export OS_VERSION SECURITY_PATCH ROLLBACK_INDEX TIMEZONE

say() { printf '\n== %s\n' "$*"; }
die() { echo "error: $*" >&2; exit 1; }
image() { docker build -q -t "pixel6a-$1" -f "$ROOT/docker/$1.Dockerfile" "$ROOT/docker" >/dev/null; }
# kbuild CMD...: in the compiler container, as you; sources at /w/linux, output at /w/build
kbuild() { docker run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp -e KBUILD_BUILD_USER=build -e KBUILD_BUILD_HOST=pixel6a -v "$ROOT:/repo:ro" -v "$WORK:/w" -w /w/linux pixel6a-kernel "$@"; }
fb() { timeout 8 fastboot getvar "$1" 2>&1 | sed -n "s/^$1: //p" | head -1; }
