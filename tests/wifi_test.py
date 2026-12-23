import importlib.util,importlib.machinery,sys
sys.dont_write_bytecode=True
l=importlib.machinery.SourceFileLoader('ss',sys.argv[1]); m=importlib.util.module_from_spec(importlib.util.spec_from_loader('ss',l)); l.exec_module(m)
t=' :40:WPA2:2437 MHz:Home\n*:94:WPA2:5660 MHz:Mine\n :70:WPA2:5180 MHz:Home\n :30::2412 MHz:Cafe\\: free\\\\x\n :99:WPA2:5200 MHz:\njunk\n :55:WPA3:6135 MHz:Six\n'
g=m.parse_networks(t); print(g)
assert [n for n,_ in g]==['Mine','Home','Six','Cafe: free\\x']; d=dict(g)
assert d['Home']==[70,{'2.4','5'},True,False] and d['Mine'][3] and d['Cafe: free\\x'][2] is False and d['Six'][1]=={'6'}; print('ok   network list')
