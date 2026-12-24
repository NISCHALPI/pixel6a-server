#!/usr/bin/python3
"""Draws terminal output with its colours as a picture: terminal.py OUT.png < OUTPUT. Needs Pillow."""
import re, sys
from PIL import Image, ImageDraw, ImageFont
F = '/usr/share/fonts/truetype/dejavu/DejaVuSansMono%s.ttf'
size, pad = 26, 44
font = {b: ImageFont.truetype(F % ('-Bold' if b else ''), size) for b in (0, 1)}
cw, ch = font[0].getlength('M'), round(size * 1.42)
lines = sys.stdin.read().replace('\r', '').strip('\n').split('\n')
plain = [re.sub(r'\x1b\[[0-9;?]*[A-Za-z]', '', l) for l in lines]
im = Image.new('RGB', (round(max(map(len, plain)) * cw) + 2 * pad, len(lines) * ch + 2 * pad), (13, 19, 30))
d = ImageDraw.Draw(im)
colour, bold = (230, 237, 246), 0
for y, l in enumerate(lines):
    x = 0
    for part in re.split(r'(\x1b\[[0-9;?]*[A-Za-z])', l):
        m = re.fullmatch(r'\x1b\[([0-9;]*)m', part)
        if m:
            n = [int(v or 0) for v in m[1].split(';')]
            if n == [0]:
                colour, bold = (230, 237, 246), 0
            if n[0] == 1:
                bold, n = 1, n[1:]
            if n[:2] == [38, 2]:
                colour = tuple(n[2:5])
        elif not part.startswith('\x1b'):
            for c in part:
                d.text((pad + x * cw, pad + y * ch), c, colour, font[bold])
                x += 1
im.save(sys.argv[1], optimize=True)
