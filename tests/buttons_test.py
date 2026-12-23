import importlib.util,importlib.machinery,sys
l=importlib.machinery.SourceFileLoader('ss',sys.argv[1]); m=importlib.util.module_from_spec(importlib.util.spec_from_loader('ss',l)); sys.dont_write_bytecode=True; l.exec_module(m)
P,V=116,114
def go(evs,until):
    b=m.Buttons(); out=[]; t=0; evs=list(evs)
    while t<=until:
        while evs and evs[0][0]<=t:
            _,c,v=evs.pop(0); a=b.key(c,v,t); a and out.append(a)
        a=b.tick(t); a and out.append(a); t=round(t+.25,2)
    return out
for name,evs,until,want in [
 ('short press',[(0,P,1),(.25,P,0)],15,['toggle']),
 ('hold, confirm',[(0,P,1),(3,P,0),(4,V,1)],20,['toggle','ask','off']),
 ('hold, no answer',[(0,P,1),(3,P,0)],20,['toggle','ask','cancel']),
 ('hold, Power says no',[(0,P,1),(3,P,0),(4,P,1),(4.25,P,0)],20,['toggle','ask','cancel']),
 ('release event lost: must not shut down',[(0,P,1)],20,['toggle','ask','cancel']),
 ('Volume Down alone',[(0,V,1),(1,V,0),(2,115,1)],20,['next','prev']),
 ('late Volume Down',[(0,P,1),(3,P,0),(14,V,1)],20,['toggle','ask','cancel','next'])]:
    got=go(evs,until); assert got==want,(name,got); print('ok  ',name)
