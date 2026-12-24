#!/usr/bin/python3
"""Checks the processor at a given top speed: right answers, real speed, heat and battery.

  cpu-speed.py A55 A76 X1 [SECONDS] [KIND]    top speeds in MHz, e.g. 1598 1836 1826 20
KIND: one (one core of each kind in turn), all (all eight together) or both.

The kernel slows the processor from 75 C. This stops by itself at 92 C on the chip,
42 C on the battery or 3.6 V, and then holds the lowest speeds.
"""
import glob, hashlib, os, subprocess, sys, time, zlib
CPU = '/sys/devices/system/cpu/cpufreq/'
B = '/sys/class/power_supply/max170xx_battery/'
CHIP, BATTERY, MILLIVOLT = 92, 42, 3600
KINDS = {'policy0': ('A55', 0), 'policy4': ('A76', 4), 'policy6': ('X1', 6)}
rd = lambda p: open(p).read().strip()


def work(core, secs):
    """Hashing, compressing, big whole numbers and decimals, always with the same answers."""
    os.sched_setaffinity(0, {core})
    seed = hashlib.sha256(b'kintsu').digest() * 2048
    first, rounds, end = None, 0, time.monotonic() + secs
    while time.monotonic() < end:
        z = zlib.compress(seed + bytes(range(256)) * 64, 6)
        n = pow(int.from_bytes(seed[:128], 'big') | 1, 65537, (1 << 1279) - 1)
        x = 0.5
        for i in range(3000):
            x = 3.9 * x * (1 - x)
        a = hashlib.sha256(seed + zlib.decompress(z) + str(n).encode() + repr(x).encode()).hexdigest()
        first = first or a
        if a != first:
            print('WRONG', core, rounds); sys.exit(1)
        rounds += 1
    print(first, rounds / secs)


def main():
    caps = dict(zip(KINDS, sys.argv[1:4]))
    secs = float(sys.argv[4]) if len(sys.argv) > 4 else 15
    kind = sys.argv[5] if len(sys.argv) > 5 else 'both'
    zones = [z + '/temp' for z in glob.glob('/sys/class/thermal/thermal_zone*') if rd(z + '/type').endswith('-thermal')]
    chip = lambda: max(int(rd(z)) for z in zones) / 1000
    for p, mhz in caps.items():
        open(CPU + p + '/scaling_max_freq', 'w').write(mhz + '000')
        for _ in range(20):   # the kernel applies it a moment later
            if rd(CPU + p + '/scaling_max_freq') == mhz + '000':
                break
            time.sleep(.1)
        else:
            sys.exit(f'{p}: {mhz} MHz was not accepted (now {rd(CPU + p + "/scaling_max_freq")})')

    def run(name, cores, secs):
        ps = [subprocess.Popen([sys.executable, __file__, '--work', str(c), str(secs)], stdout=subprocess.PIPE, text=True) for c in cores]
        hot, volt, amps, seen, stop, end = 0, 9999, 0, {p: [] for p in KINDS}, '', time.monotonic() + secs + 10
        t0 = time.monotonic(); curve = []
        while any(p.poll() is None for p in ps):
            t, bt, mv, ma = chip(), int(rd(B + 'temp')) / 10, int(rd(B + 'voltage_now')) // 1000, int(rd(B + 'current_now')) // 1000
            hot, volt, amps = max(hot, t), min(volt, mv), min(amps, ma)
            for p in KINDS:
                seen[p].append(int(rd(CPU + p + '/scaling_cur_freq')) // 1000)
            if len(curve) <= (time.monotonic() - t0) / 5:
                curve.append(f'{t:.0f}C/' + '/'.join(str(seen[p][-1]) for p in KINDS))
            why = 'chip too hot' if t >= CHIP else 'battery too warm' if bt >= BATTERY else 'battery too low' if mv <= MILLIVOLT else 'stuck' if time.monotonic() > end else ''
            if why:
                stop = why
                for p in KINDS:
                    open(CPU + p + '/scaling_max_freq', 'w').write(rd(CPU + p + '/cpuinfo_min_freq'))
                [p.kill() for p in ps]
                break
            time.sleep(.1)
        out = [p.communicate()[0].split() for p in ps]
        good = not stop and all(p.returncode == 0 for p in ps) and len({o[0] for o in out}) == 1
        rate = sum(float(o[1]) for o in out) if good else 0
        shown = [p for p in KINDS if any(c in cores for c in range(KINDS[p][1], KINDS[p][1] + (4 if p == 'policy0' else 2)))]
        print(f"{'ok  ' if good else 'FAIL'} {name}: {rate:.1f} rounds/s, " + ', '.join(f'{KINDS[p][0]} {min(seen[p])}-{max(seen[p])} avg {sum(seen[p]) // len(seen[p])}' for p in shown)
              + f' MHz, chip {hot:.0f} C, battery {bt:.1f} C, lowest {volt} mV, {amps} mA {stop}', flush=True)
        if len(curve) > 2:
            print('     every 5 s: ' + ' '.join(curve), flush=True)
        if not good:
            sys.exit(1)

    print(f'start: chip {chip():.0f} C, {rd(B + "voltage_now")[:4]} mV', flush=True)
    if kind != 'all':
        for p, (n, c) in KINDS.items():
            run('one ' + n, [c], 4)
    if kind != 'one':
        run('all eight', range(8), secs)
    time.sleep(3)
    print(f'after 3 s: chip {chip():.0f} C, idle at ' + '/'.join(str(int(rd(CPU + p + "/scaling_cur_freq")) // 1000) for p in KINDS) + ' MHz')


if sys.argv[1] == '--work':
    work(int(sys.argv[2]), float(sys.argv[3]))
else:
    main()
