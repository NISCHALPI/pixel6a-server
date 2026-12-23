#!/usr/bin/env bash
# Fast checks, no phone needed.
source "$(dirname "$0")/lib.sh"
docker image inspect pixel6a-test >/dev/null 2>&1 || image test
s=$ROOT/rootfs/overlay/usr/local/sbin
for f in "$s"/*; do case $(head -1 "$f") in *python3*) python3 -I -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' "$f";; *) sh -n "$f";; esac; done
for t in buttons:status-screen wifi:status-screen lowbat:low-battery; do python3 -I "$ROOT/tests/${t%%:*}_test.py" "$s/${t##*:}" >/dev/null || die "${t%%:*} test"; echo "ok   ${t%%:*}"; done
sh "$ROOT/tests/gate_test.sh" "$ROOT/initramfs/init" >/dev/null || die "charge gate test"; echo "ok   charge gate"
if [[ -d $WORK/linux ]]; then docker run --rm --network none -v "$ROOT:/repo:ro" -v "$WORK/linux:/l:ro" pixel6a-kernel python3 -I /repo/tests/charger_test.py /l/drivers/power/supply/max77759_charger.c >/dev/null || die "charger test"; echo "ok   charger limits"; fi
docker run --rm --network none -v "$ROOT:/w:ro" pixel6a-test sh /w/tests/pages_test.sh > /tmp/pages.$$ 2>&1 || true
[[ $(grep -c '^ok' /tmp/pages.$$) == 3 ]] || { tail -5 /tmp/pages.$$; rm /tmp/pages.$$; die "screen pages test"; }; rm /tmp/pages.$$; echo "ok   screen pages and QR code"
