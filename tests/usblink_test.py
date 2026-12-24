import importlib.util,importlib.machinery,sys
sys.dont_write_bytecode=True
l=importlib.machinery.SourceFileLoader('u',sys.argv[1]); m=importlib.util.module_from_spec(importlib.util.spec_from_loader('u',l)); l.exec_module(m)
w=m.wants_closing
assert w(0xc,0,0) and not w(0xc,0,None) and not w(0,0,0) and not w(0xc,9,9) and not w(0xc,0,9) and not w(0xc,0x12,0x12); print('ok   usb link')
