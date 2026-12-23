import json,re,sys
from PIL import Image,ImageDraw
f=open(sys.argv[1],'rb'); h=json.loads(f.readline()); d=f.read(); W,H=h['w'],h['h']; idx={chr(c):i for c,i in h['glyphs']}
g=lambda c: Image.frombytes('1',(W,H),d[idx.get(c,0)*3*H:(idx.get(c,0)+1)*3*H])
col={'0':(170,170,170),'90':(85,85,85),'1;97':(255,)*3,'1;92':(85,255,85),'1;93':(255,255,85),'1;91':(255,85,85),'1;96':(85,255,255)}
sheet=Image.new('RGB',(1080*len(sys.argv[3:])+40*(len(sys.argv[3:])-1),2400),(60,60,60))
for n,p in enumerate(sys.argv[3:]):
    im=Image.new('RGB',(1080,2400)); y=3
    lines=open(p).read().rstrip('\n').split('\n'); print(p,'rows',len(lines)+3,'of',2400//H)
    for l in lines:
        x=(1080//W-52)//2; c=col['0']
        for m in re.finditer(r'\x1b\[([0-9;]*)m|(.)',l):
            if m[2] is None: c=col[m[1] or '0']
            else: im.paste(c,(x*W,y*H),g(m[2])); x+=1
        if x>54: print('too wide',x,l)
        y+=1
    dr=ImageDraw.Draw(im); dr.ellipse((508,30,572,94),fill=(90,90,90)); sheet.paste(im,(n*1120,0))
sheet.resize((sheet.width//2,1200)).save(sys.argv[2])
