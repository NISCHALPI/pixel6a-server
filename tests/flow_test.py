"""Runs the real main loop of status-screen with a made-up button device and drawing program."""
import importlib.machinery, importlib.util, os, struct, sys, tempfile, threading, time
sys.dont_write_bytecode = True
T = tempfile.mkdtemp()
P, DOWN, UP = 116, 114, 115
sel = sys.argv[2:]; failed = []

class Stop(BaseException): pass

def world(booting=False, first=False):
    l = importlib.machinery.SourceFileLoader('ss', sys.argv[1]); m = importlib.util.module_from_spec(importlib.util.spec_from_loader('ss', l)); l.exec_module(m)
    w = type('W', (), {})(); w.m, w.out, w.ran, w.warn, w.plugged, w.ip, w.boom = m, [], [], '', True, False, False
    w.dev, m.ASK, m.LOW = f'{T}/ev{id(w)}', f'{T}/ask{id(w)}', f'{T}/low{id(w)}'; os.mkfifo(w.dev)
    class D:
        def __init__(s): s.booting = booting
        def send(s, *x):
            if getattr(w, 'over', 0): raise Stop
            w.out.extend(x)
    def snap(*a):
        if w.boom: raise ValueError('a reading nobody expected')
        return ['snapshot=1']
    m.Drawer, m.snapshot, m.power_key, m.unsafe = D, snap, lambda: w.dev, lambda: w.warn
    m.wifi_name, m.addresses, m.first_login, m.charging_allowed = lambda: 'w', lambda: {'w': '1'} if w.ip else {}, lambda: first, lambda: False
    m.CHECK_EVERY = .3
    rd = m.read; m.read = lambda p, d='': ('1' if w.plugged else '0') if p.endswith('charger/online') else rd(p, d)
    class R:
        stdout = 'Charging off\n'; returncode = 0
    m.subprocess = type('S', (), dict(run=staticmethod(lambda a, **k: w.ran.append(' '.join(a)) or R), Popen=staticmethod(lambda *a, **k: None), DEVNULL=0, TimeoutExpired=TimeoutError, SubprocessError=Exception))
    m.run = lambda *a: ''
    ex = os.path.exists; m.os = type('O', (), {})(); m.os.__dict__.update(os.__dict__); m.os.path = type('Q', (), {})(); m.os.path.__dict__.update(os.path.__dict__); m.os.path.exists = lambda p: p == '/dev/dri/card0' or ex(p)
    w.fd = os.open(w.dev, os.O_RDWR | os.O_NONBLOCK); w.died = None
    def go():
        try: m.main()
        except Stop: pass
        except BaseException as e: w.died = repr(e)
    sys.argv[1:] = [sys.argv[1]]; threading.Thread(target=go, daemon=True).start(); time.sleep(.4)
    w.key = lambda c, v: os.write(w.fd, m.EV.pack(0, 0, 1, c, v))
    def press(c, secs=.1): w.key(c, 1); time.sleep(secs); w.key(c, 0); time.sleep(.35)
    w.press = press; w.views = lambda: [x[5:] for x in w.out if x.startswith('view=')]
    return w

def check(name, ok, w):
    print('ok  ' if ok else 'FAIL', name)
    if not ok: failed.append(name); print('     ', w.out[-8:], w.ran, w.died)

def pages():
    w = world(); w.press(DOWN); w.press(DOWN); w.press(DOWN); w.press(UP); check('pages go round both ways', w.views() == ['home', 'networks', 'system', 'home', 'system'], w)
    w.press(P); a = w.views()[-1]; w.press(DOWN); check('Power turns it off, a volume button only wakes it', a == 'off' and w.views()[-1] == 'home', w); w.over = 1
def menu():
    w = world(); w.press(P, 1.2); a = w.views()[-1]; w.press(P); check('hold opens the menu, Power closes it', a == 'menu' and w.views()[-1] == 'home' and not w.ran, w); w.over = 1
def hidden_menu():
    w = world(booting=True); w.press(P, 1.2); w.ip = True; time.sleep(1.4); covered = w.views()[-1:] != ['menu'] or any(x.startswith('after=') for x in w.out[-3:]); check('nothing covers an open menu during start-up', not covered, w); w.over = 1
def off_in_boot():
    w = world(booting=True); w.press(P); w.ip = True; time.sleep(1.4); check('off during start-up stays off', w.views()[-1:] == ['off'] and not any(x.startswith('after=') for x in w.out), w); w.over = 1
def ready():
    w = world(booting=True); a = [x for x in w.out if x.startswith('after=')]; w.ip = True; time.sleep(1.4); check('"Ready" waits for Wi-Fi', not a and 'after=home' in w.out, w); w.over = 1
def alarm():
    w = world(); w.press(DOWN); w.warn = 'hot'; time.sleep(1.8); a = w.views()[-1]; check('an alarm replaces any page', a == 'home' and w.views().count('home') == 2, w); w.over = 1
def alarm_after_error():
    w = world(); w.boom = True; time.sleep(3.6); w.warn = 'hot'; w.press(DOWN); time.sleep(2.5); check('a failed reading does not stop the alarm', w.m and w.views()[-1] == 'home' and w.views().count('home') >= 2, w); w.over = 1
def low_first():
    w = world(first=True); a = w.views()[-1]; open(w.m.LOW, 'w').write('3550 mV'); w.press(P); w.press(P); check('a nearly empty battery shows before the first login', a == 'first' and w.views()[-1] == 'home', w); w.over = 1
def cancel_off():
    w = world(); w.press(P, 1.2); w.press(DOWN); time.sleep(.6); a = 'note=Unplug to shut down' in w.out; w.press(P); time.sleep(1); n = len(w.out); time.sleep(.9)
    w.plugged = False; time.sleep(1); check('Power cancels a shutdown that waits for the cable', a and not any('poweroff' in x for x in w.ran) and w.views()[-1] == 'home', w); w.over = 1
def off():
    w = world(); w.press(P, 1.2); w.press(DOWN); w.plugged = False; time.sleep(1); check('unplugged, it shuts down', 'systemctl poweroff' in w.ran, w); w.over = 1
def stale():
    w = world(); w.press(P, 1.2); w.press(DOWN); w.press(DOWN); w.press(DOWN); w.press(P); time.sleep(1); check('presses while waiting are not replayed', w.views()[-1] == 'home', w); w.over = 1
A = [pages, menu, hidden_menu, off_in_boot, ready, alarm, alarm_after_error, low_first, cancel_off, off, stale]
if sel: [f for f in A if f.__name__ == sel[0]][0]()
else:
    import subprocess
    ps = [subprocess.Popen([sys.executable, '-I', __file__, sys.argv[1], f.__name__], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True) for f in A]
    for p in ps:
        o = p.communicate(timeout=40)[0]; print('\n'.join(l for l in o.splitlines() if not l.startswith('button:'))); failed += [1] * bool(p.returncode)
sys.stdout.flush(); os._exit(bool(failed))
