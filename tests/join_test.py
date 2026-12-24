"""pixel wifi: a network that could not be joined must not stay saved, whichever way it failed."""
import importlib.machinery, importlib.util, sys
sys.dont_write_bytecode = True
l = importlib.machinery.SourceFileLoader('px', sys.argv[1]); m = importlib.util.module_from_spec(importlib.util.spec_from_loader('px', l)); l.exec_module(m)
m.root = lambda: None
m.s.wifi_name = lambda: 'wlan0'
m.s.networks = lambda: [('Mine', [80, {'5'}, True, True]), ('Other', [60, {'5'}, True, False])]
sys.stdin = type('T', (), {'isatty': lambda self: True})()
m.pick = lambda items, header, search=False: items[1]
for how in ('wrong password', 'Ctrl+C', 'joined'):
    saved, deleted = ['old'], []
    m.s.run = lambda *a: ' '.join(saved)
    m.s.addresses = lambda: {}
    def run(a, **k):
        if 'connect' in a:
            saved.append('new')
            if how == 'Ctrl+C':
                raise KeyboardInterrupt
        if 'delete' in a:
            deleted.append(a[-1])
        return type('R', (), {'returncode': int(how == 'wrong password' and 'connect' in a)})()
    m.subprocess.run = run
    try:
        m.wifi()
    except SystemExit:
        pass
    assert deleted == ([] if how == 'joined' else ['new']), (how, deleted)
    print('ok  ', how)
