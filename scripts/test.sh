#!/usr/bin/env bash
# Fast checks, no phone needed.
source "$(dirname "$0")/lib.sh"
s=$ROOT/rootfs/overlay/usr/local/sbin
for f in "$s"/* "$s"/../bin/*; do case $(head -1 "$f") in *python3*) python3 -I -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' "$f";; *) sh -n "$f";; esac; done
for t in buttons:status-screen wifi:status-screen lowbat:low-battery usblink:usb-link join:../bin/pixel cli:../bin/pixel; do python3 -I "$ROOT/tests/${t%%:*}_test.py" "$s/${t##*:}" >/dev/null || die "${t%%:*} test"; echo "ok   ${t%%:*}"; done
python3 -I "$ROOT/tests/flow_test.py" "$s/status-screen" > /tmp/flow.$$ 2>&1 || { cat /tmp/flow.$$; rm /tmp/flow.$$; die "button presses test"; }; echo "ok   button presses ($(grep -c ^ok /tmp/flow.$$))"; rm /tmp/flow.$$
sh "$ROOT/tests/guard_test.sh" "$s" >/dev/null || die "battery guards test"; echo "ok   battery guards"
sh "$ROOT/tests/gate_test.sh" "$ROOT/initramfs/init" >/dev/null || die "charge gate test"; echo "ok   charge gate"
if [[ -d $WORK/linux ]]; then docker run --rm --network none -v "$ROOT:/repo:ro" -v "$WORK/linux:/l:ro" pixel6a-kernel python3 -I /repo/tests/charger_test.py /l/drivers/power/supply/max77759_charger.c >/dev/null || die "charger test"; echo "ok   charger limits"; fi
"$ROOT/scripts/build-screen.sh" >/dev/null 2>&1 || die "the screen program does not build: run scripts/build-screen.sh"
docker run --rm --network none -v "$ROOT:/repo:ro" pixel6a-screen sh /repo/tests/screen_test.sh > /tmp/screen.$$ 2>&1 & a=$!
docker run --rm --network none -v "$ROOT:/repo:ro" pixel6a-screen sh /repo/tests/pages_test.sh > /tmp/pages.$$ 2>&1 & b=$!
fine=1; wait $a || fine=; wait $b || fine=; tail -n 14 /tmp/screen.$$ /tmp/pages.$$ | grep -v '^$'; [[ $(grep -c '^ok' /tmp/pages.$$) == 8 ]] || fine=; rm -f /tmp/screen.$$ /tmp/pages.$$
[[ $fine ]] || die "screen test"
