#!/usr/bin/python3
"""Makes the README's pictures with the phone's own drawing program and made-up facts (sample.txt).
Needs Pillow and work/screen/pixel-screen-host (scripts/build-screen.sh)."""
import concurrent.futures, math, pathlib, subprocess, tempfile
from PIL import Image, ImageDraw
here = pathlib.Path(__file__).resolve().parent
root = here.parent.parent
prog, out = root / 'work/screen/pixel-screen-host', root / 'docs/images'
tmp = pathlib.Path(tempfile.mkdtemp())
sample = (here / 'sample.txt').read_text()
load = ''.join(f'cpu={.14 + .1 * abs(math.sin(i * .7)) + .06 * abs(math.sin(i * 2.3)):.3f}\n' for i in range(60)) + 'cpu=.18\n'
hot = 'alarm=1\nbattery_tone=3\nbattery_text=46 °C\ntitle=Unplug the phone now\ndetail=The battery is too hot.\n'

def draw(job):
    name, facts, seconds = job
    (tmp / f'{name}.txt').write_text(sample + load + facts)
    subprocess.run([prog, '--picture', tmp / f'{name}.ppm', tmp / f'{name}.txt', str(seconds)], check=True)
    return Image.open(tmp / f'{name}.ppm').convert('RGB')

def phone(im, w):
    """The picture inside a plain phone outline."""
    h, s = round(w * 2400 / 1080), 4
    b = round(w * .035)
    size = (w + 2 * b, h + 2 * b)
    f = Image.new('RGBA', (size[0] * s, size[1] * s))
    ImageDraw.Draw(f).rounded_rectangle((0, 0, size[0] * s - 1, size[1] * s - 1), round(w * .1) * s, fill=(27, 31, 37, 255))
    m = Image.new('L', (w * s, h * s))
    ImageDraw.Draw(m).rounded_rectangle((0, 0, w * s - 1, h * s - 1), round(w * .075) * s, fill=255)
    f = f.resize(size, Image.LANCZOS)
    f.paste(im.resize((w, h), Image.LANCZOS), (b, b), m.resize((w, h), Image.LANCZOS))
    d, k = ImageDraw.Draw(f), w / 1080
    d.ellipse((b + (540 - 34) * k, b + (62 - 34) * k, b + (540 + 34) * k, b + (62 + 34) * k), fill=(5, 5, 5, 255))
    return f

def row(ims, gap=28):
    o = Image.new('RGBA', (sum(i.width for i in ims) + gap * (len(ims) - 1), ims[0].height))
    x = 0
    for i in ims:
        o.paste(i, (x, 0)); x += i.width + gap
    return o

out.mkdir(parents=True, exist_ok=True)
with concurrent.futures.ThreadPoolExecutor(8) as pool:
    a = list(pool.map(draw, [('boot', 'step=1 Ready\nview=boot\n', 4.0), ('home', 'view=home\n', 2), ('networks', 'view=networks\n', 2.1), ('system', 'view=system\n', 2),
                             ('menu', 'view=menu\n', 2), ('first', 'view=first\n', 2), ('hot', hot + 'view=home\n', 2)]))
    row([phone(i, 400) for i in a[:4]]).save(out / 'screens.png', optimize=True)
    row([phone(i, 300) for i in a[4:]]).save(out / 'more-screens.png', optimize=True)
    # start-up to home, 15 pictures a second
    f = [phone(i, 260) for i in pool.map(draw, [(f'f{k:03}', 'step=1 Ready\nview=boot\nafter=home\n', k / 15) for k in range(105)])]
flat = []
for i in f:
    g = Image.new('RGB', i.size, (27, 31, 37)); g.paste(i, (0, 0), i); flat.append(g)
bw, bh = flat[0].width, round(flat[0].height * .24)
pal = Image.new('RGB', (bw * 3, flat[0].height + bh * 3))
for n, k in enumerate((20, 60, 104)):
    pal.paste(flat[k], (n * bw, 0))
for n in range(9):    # more weight for the bowl, or its gold turns grey
    pal.paste(flat[60].crop((0, round(flat[0].height * .35), bw, round(flat[0].height * .35) + bh)), (n % 3 * bw, flat[0].height + n // 3 * bh))
pal = pal.quantize(255, method=Image.Quantize.MEDIANCUT, kmeans=2)
q = []
for g, i in zip(flat, f):
    g = g.quantize(palette=pal, dither=Image.Dither.NONE)
    g.paste(255, (0, 0), i.getchannel('A').point(lambda v: 255 if v < 128 else 0))    # see-through corners
    q.append(g)
q[0].save(out / 'start-up.gif', save_all=True, append_images=q[1:], duration=[70] * 104 + [2500], loop=0, transparency=255, disposal=2)
print(*(f'{p.name} {p.stat().st_size // 1024} KB' for p in sorted(out.iterdir())))
