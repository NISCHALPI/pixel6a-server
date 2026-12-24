"""The pixel command's settings, against a made-up phone in a temporary folder."""
import contextlib, importlib.machinery, importlib.util, io, os, subprocess, sys, tempfile, time
sys.dont_write_bytecode = True
T = tempfile.mkdtemp()
os.environ['SCREEN_CLOCK'] = T + '/clock'
l = importlib.machinery.SourceFileLoader('px', sys.argv[1]); m = importlib.util.module_from_spec(importlib.util.spec_from_loader('px', l)); l.exec_module(m)
m.root = lambda: None
m.KEYS, m.SERVER, m.HISTORY = T + '/keys', T + '/d/server', T + '/history'


def go(f, *a, say=None):
    """What it printed, and its exit status (0 when it just returns)."""
    o, code = io.StringIO(), 0
    m.input = lambda q='': say if say is not None else (_ for _ in ()).throw(EOFError)
    with contextlib.redirect_stdout(o), contextlib.redirect_stderr(o):
        try:
            f(*a)
        except SystemExit as e:
            code = e.code
    return o.getvalue(), code


def ok(name, fine, got=''):
    print('ok   ' + name if fine else f'FAIL {name}: {got}')
    if not fine:
        sys.exit(1)


# keys
pub = []
for n in 'ab':
    subprocess.run(['ssh-keygen', '-q', '-t', 'ed25519', '-N', '', '-C', f'computer {n}', '-f', f'{T}/{n}'], check=True)
    pub.append(open(f'{T}/{n}.pub').read().strip())
open(m.KEYS, 'w').write(pub[0] + '\n'); os.chmod(m.KEYS, 0o600)
have = lambda: open(m.KEYS).read().split('\n')[:-1]
ok('a key is added', go(m.keys, ['add', *pub[1].split()])[1] == 0 and have() == pub and os.stat(m.KEYS).st_mode & 0o777 == 0o600, have())
ok('the same key only once', go(m.keys, ['add', *pub[1].split()])[1] == 0 and have() == pub)
for bad in ('hello', open(T + '/a').read(), 'command="x" ' + pub[0], 'ssh-ed25519 AAAA junk', pub[0].replace(' ', '\n')):
    ok('refused: ' + bad[:24].replace('\n', ' '), go(m.keys, ['add', bad])[1] != 0 and have() == pub, have())
ok('a private key gets its own warning', 'private half' in go(m.keys, ['add', open(T + '/a').read()])[0])
ok('no answer removes nothing', go(m.keys, ['remove', '1'])[1] == 1 and have() == pub)
ok('yes removes that one', go(m.keys, ['remove', '1'], say='y')[1] == 0 and have() == pub[1:], have())
ok('the last one warns', 'only log in over the USB' in go(m.keys, ['remove', '1'], say='n')[0] and have() == pub[1:])
ok('a number that is not there removes nothing', go(m.keys, ['remove', '7'], say='y')[1] == 1 and have() == pub[1:])

# time
calls, state = [], {'NTP': 'yes', 'NTPSynchronized': 'yes', 'Timezone': 'UTC'}
class R: returncode, stdout, stderr = 0, '', ''
m.subprocess = type('S', (), dict(vars(subprocess), run=staticmethod(lambda a, **k: (calls.append(a), R())[1])))
m.s.run = lambda *a: '\n'.join(('America/Chicago', 'America/Indiana/Knox', 'Asia/Kathmandu', 'Europe/London', 'America/Kentucky/London_Fake')) if 'list-timezones' in a else state.get(a[3], '') if a[0] == 'timedatectl' else ''
m.os.geteuid = lambda: 0
for want, zone in (('chicago', 'America/Chicago'), ('Asia/Kathmandu', 'Asia/Kathmandu'), ('kath', 'Asia/Kathmandu'), ('london', 'Europe/London')):
    calls.clear(); go(m.times, ['zone', want]); ok(f'time zone {want}', ['timedatectl', 'set-timezone', zone] in calls, calls)
calls.clear(); m.sys.stdin = io.StringIO(''); o, code = go(m.times, ['zone', 'america']); ok('several match: it asks, and changes nothing', code == 1 and 'America/Chicago' in o and not calls, o)
ok('unknown zone', go(m.times, ['zone', 'atlantis'])[1] == 1 and not calls)
go(m.times, ['format', '12']); t = time.struct_time((2026, 1, 1, 0, 5, 0, 0, 1, 0)); ok('12 hours, midnight', m.s.clock_text(t) == '12:05am', m.s.clock_text(t))
t = time.struct_time((2026, 1, 1, 12, 5, 0, 0, 1, 0)); ok('12 hours, noon, and it fits the screen', m.s.clock_text(t) == '12:05pm' and len(m.s.clock_text(t)) < 8)
go(m.times, ['format', '24']); ok('24 hours', m.s.clock_text(t) == '12:05'); ok('no other format', go(m.times, ['format', '13'])[1] == 2)
go(m.times, ['server', 'time.example.org', '10.0.0.1']); ok('time server', 'NTP=time.example.org 10.0.0.1\n' in open(m.SERVER).read())
ok('a server name cannot add settings', go(m.times, ['server', 'x\nFallbackNTP=evil'])[1] == 1 and 'evil' not in open(m.SERVER).read())
go(m.times, ['server', 'default']); ok('back to the default server', not os.path.exists(m.SERVER))
ok('setting it by hand needs sync off', go(m.times, ['set', '2027-01-31 18:05'])[1] == 1); state['NTP'] = 'no'
calls.clear(); go(m.times, ['set', '2027-01-31', '18:05']); ok('set by hand', ['timedatectl', 'set-time', '2027-01-31 18:05'] in calls, calls)

# name
files = {}
m.write = lambda p, t: files.__setitem__(p, t); real = m.s.read; m.s.read = lambda p, d='': '127.0.0.1 localhost\n127.0.1.1 kintsu\n' if p == '/etc/hosts' else real(p, d)
calls.clear(); go(m.name, ['My-Phone']); ok('name', ['hostnamectl', 'set-hostname', 'my-phone'] in calls and files['/etc/hosts'] == '127.0.0.1 localhost\n127.0.1.1 my-phone\n', files)
for bad in ('-x', 'a b', 'a.b', 'x' * 64, ''):
    calls.clear(); ok(f'not a name: {bad[:9]!r}', go(m.name, [bad])[1] == 2 and not calls)

# history, with a restart, a gap and missing readings
now = int(time.time())
real_history = '\n'.join(f"{now - 3600 + i * 60},{45 + i % 9},{330 + i},{95 - i // 20},{20 if i == 7 else 0},{'' if i == 9 else -60},{i * 60 if i < 30 else i * 60 - 1700},0" for i in range(60) if not 20 < i < 25)
m.s.read = lambda p, d='': real_history + '\nbroken,line\n' if p == m.HISTORY else real(p, d)
o, code = go(m.history, []); ok('history', code == 0 and '56 readings' in o and '1 of 56 minutes' in o and 'Restarts      1' in o, o)
m.s.read = lambda p, d='': ''; ok('no history yet', go(m.history, [])[1] == 1); ok('hours must be a number', go(m.history, ['x'])[1] == 2)
import shutil; shutil.rmtree(T)
