# runs the real gate function from the init with a fake sysfs, in Alpine's own shell semantics (sh)
F=$(mktemp -d); eval "$(sed -n '/^charge_gate_ok()/,/^}/p' $1)"
CHG=$F/c BAT=$F/b ALLOW=$F/a; mkdir $CHG $BAT; bad=0
t() { want=$1; shift; charge_gate_ok && got=pass || got=hold; [ $got = $want ] && echo "ok   $want: $*" || { echo "FAIL $*: got $got"; bad=1; }; }
t hold no charger driver, no gauge
echo N > $ALLOW; echo 300 > $BAT/temp
t hold driver loaded but no status
for s in Discharging 'Not charging' Full; do echo "$s" > $CHG/status; t pass "$s"; done
for s in Charging Unknown; do echo "$s" > $CHG/status; t hold "$s"; done
echo Discharging > $CHG/status; echo Y > $ALLOW; t hold charging allowed; echo N > $ALLOW
: > $BAT/temp; t hold no temperature
exit $bad
