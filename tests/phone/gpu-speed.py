#!/usr/bin/python3
"""Steps the graphics chip through its speeds under load, checking the pictures and the heat.
Stops at 75 C on the chip or 42 C on the battery, and always goes back to the speed it had."""
import glob, os, re, subprocess, sys, time
G = '/sys/class/devfreq/1c500000.gpu/'
SECS = float(sys.argv[1]) if len(sys.argv) > 1 else 5
SPEEDS = [int(x) for x in sys.argv[2:]] or [151, 302, 471, 572, 701, 762]
CHIP, BATTERY = 75, 42
rd = lambda p: open(p).read().strip()
zones = {rd(z + '/type'): z + '/temp' for z in glob.glob('/sys/class/thermal/thermal_zone*')}
def temps():
    t = {k: int(rd(p)) / 1000 for k, p in zones.items() if k.endswith('-thermal')}
    return t['gpu-thermal'], max(t.values()), int(rd('/sys/class/power_supply/max170xx_battery/temp')) / 10
def limit(lo, hi):
    for f, v in (('min_freq', 151), ('max_freq', hi), ('min_freq', lo)):
        open(G + f, 'w').write(f'{v}000000')
faults = lambda: len(re.findall(r'panfrost.*(?:fault|timeout|error)', subprocess.run(['dmesg'], capture_output=True, text=True).stdout, re.I))
before, was, good = faults(), int(rd(G + 'max_freq')) // 1000000, None
env = dict(os.environ, LD_LIBRARY_PATH='/opt/mesa/lib')
bad = 0
try:
    print('idle: gpu %.0f C, hottest %.0f C, battery %.1f C' % temps(), flush=True)
    for mhz in SPEEDS:
        limit(151, 151)
        cool = time.monotonic() + 15
        while temps()[0] > 58 and time.monotonic() < cool:   # a fair start for each speed
            time.sleep(.5)
        limit(mhz, mhz)
        p = subprocess.Popen(['/opt/mesa/bin/gpu-load', str(SECS)], env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
        top, seen, stop, end = (0, 0, 0), set(), '', time.monotonic() + SECS + 12
        while p.poll() is None:
            t = temps(); top = tuple(map(max, top, t)); seen.add(int(rd(G + 'cur_freq')) // 1000000)
            if t[1] >= CHIP or t[2] >= BATTERY or time.monotonic() > end:
                stop = 'too hot' if time.monotonic() <= end else 'stuck'; limit(151, 151); p.kill(); break
            time.sleep(.2)
        out = p.communicate()[0].strip(); sum_ = out.split()[-1] if out else ''
        good = good or sum_
        fine = not stop and p.returncode == 0 and sum_ == good and faults() == before
        print(f"{mhz} MHz: {'ok  ' if fine else 'FAIL'} {out.split(',')[0]}, ran at {sorted(seen)}, gpu {top[0]:.0f} C, hottest {top[1]:.0f} C, battery {top[2]:.1f} C {stop}", flush=True)
        if not fine:
            bad = 1; print(out); break
finally:
    limit(151, was)
time.sleep(3)
print('after 3 s: gpu %.0f C, hottest %.0f C, battery %.1f C, faults %d' % (*temps(), faults() - before))
sys.exit(bad)
