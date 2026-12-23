"""Draws the console font: 20x44, DejaVu Sans Mono Bold, block shapes filling the whole cell."""
import json,sys
from PIL import Image,ImageDraw,ImageFont
W,H=20,44; f=ImageFont.truetype(sys.argv[1],32); asc,desc=f.getmetrics(); base=(H-(asc+desc))//2
chars=[chr(c) for c in range(32,127)]+list('█▀▄░─■·°')
def cell(c):
    im=Image.new('L',(W,H)); d=ImageDraw.Draw(im)
    if c=='█': d.rectangle((0,0,W,H),fill=255)
    elif c=='▀': d.rectangle((0,0,W,H//2-1),fill=255)
    elif c=='▄': d.rectangle((0,H//2,W,H),fill=255)
    elif c=='░':
        for y in range(0,H,4):
            for x in range((y//4%2)*2,W,4): d.rectangle((x,y,x+1,y+1),fill=255)
    elif c=='─': d.rectangle((0,H//2-1,W,H//2+1),fill=255)
    elif c=='■': d.rectangle((3,H//2-7,16,H//2+6),fill=255)
    else: d.text(((W-f.getlength(c))/2,base),c,font=f,fill=255)
    return im.point(lambda v:255 if v>110 else 0).convert('1')
# ASCII sits at its own number: the console erases with glyph 32
pos={c:ord(c) if ord(c)<127 else 128+k for k,c in enumerate(chars)}
g=[b'\0'*(3*H)]*256
for c in chars: g[pos[c]]=cell(c).tobytes()
assert len(set(pos.values()))==len(chars) and max(pos.values())<256 and all(len(x)==3*H for x in g)
open(sys.argv[2],'wb').write(json.dumps(dict(w=W,h=H,glyphs=[[ord(c),pos[c]] for c in chars])).encode()+b'\n'+b''.join(g))
