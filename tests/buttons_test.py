import importlib.util,importlib.machinery,sys
l=importlib.machinery.SourceFileLoader('ss',sys.argv[1]); m=importlib.util.module_from_spec(importlib.util.spec_from_loader('ss',l)); sys.dont_write_bytecode=True; l.exec_module(m)
P,V,U=116,114,115
def go(evs,until):
    b=m.Buttons(); out=[]; t=0; evs=list(evs)
    while t<=until:
        while evs and evs[0][0]<=t:
            _,c,v=evs.pop(0); a=b.key(c,v,t); a and out.append(a)
        a=b.tick(t); a and out.append(a); t=round(t+.25,2)
    return out
for name,evs,until,want in [
 ('short press',[(0,P,1),(.25,P,0)],15,['down','tap']),
 ('hold, confirm',[(0,P,1),(3,P,0),(4,V,1)],20,['down','menu','off']),
 ('hold, charge',[(0,P,1),(3,P,0),(4,U,1)],20,['down','menu','charge']),
 ('hold, no answer',[(0,P,1),(3,P,0)],20,['down','menu','cancel']),
 ('hold, Power says no, and letting go does nothing more',[(0,P,1),(3,P,0),(4,P,1),(4.25,P,0)],20,['down','menu','cancel']),
 ('release event lost: only the menu, which closes',[(0,P,1)],20,['down','menu','cancel']),
 ('Volume alone',[(0,V,1),(1,V,0),(2,U,1)],20,['next','prev']),
 ('late Volume Down',[(0,P,1),(3,P,0),(14,V,1)],20,['down','menu','cancel','next'])]:
    got=go(evs,until); assert got==want,(name,got); print('ok  ',name)
