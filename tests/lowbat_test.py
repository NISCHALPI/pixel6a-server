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
# the whole loop: low, recovered, Docker started again, low again. Docker must be stopped both times
seq=[(3400,'1')]*4+[(3900,'1')]*3+[(3400,'1')]*4; i=[0]; stops=[]
class End(Exception): pass
def sleep(n):
    i[0]+=1
    if i[0]>=len(seq): raise End
m.read=lambda p: str(seq[i[0]][0]*1000) if 'voltage' in p else seq[i[0]][1]
m.subprocess.run=lambda a,**k: (stops.append(i[0]) if 'stop' in a else None, type('R',(),dict(returncode=0)))[1]
m.time.sleep=sleep; m.note=lambda t: None; m.open=lambda *a: __import__('io').StringIO()
try: m.main()
except End: pass
assert stops==[2,9],stops; print('ok   a second low battery stops Docker again')
