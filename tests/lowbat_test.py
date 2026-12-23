import importlib.util,importlib.machinery,sys
sys.dont_write_bytecode=True
l=importlib.machinery.SourceFileLoader('lb',sys.argv[1]); m=importlib.util.module_from_spec(importlib.util.spec_from_loader('lb',l)); l.exec_module(m)
def go(seq): g=m.Guard(); return [g.step(*x) for x in seq]
def t(n,seq,want): got=go(seq); assert got==want,(n,got); print('ok  ',n)
t('healthy',[(3900,False)]*5,['ok']*5)
t('low, unplugged: off on third reading',[(3450,False)]*3,['warn','warn','off'])
t('brief dip under load is ignored',[(3450,False),(3450,False),(3700,False),(3450,False)],['warn','warn','ok','warn'])
t('low, plugged in: saves, never powers off',[(3400,True)]*4,['warn','warn','save','save'])
t('sensor missing: never shuts down',[(0,False)]*9,['ok']*9)
t('unplugged after saving',[(3400,True)]*3+[(3400,False)],['warn','warn','save','off'])
