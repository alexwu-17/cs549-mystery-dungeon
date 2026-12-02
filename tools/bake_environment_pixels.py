"""Offline, deterministic pixel clusters (Pillow). Run from repository root.
Maps are scalar data, not color: R / 255 * 1.4 is the albedo multiplier.
No runtime baking, per-pixel randomness, dithering or photographic sources.
"""
from pathlib import Path
from PIL import Image, ImageDraw
import random, math
N=128
out=Path("assets/environment/pixel_detail")
out.mkdir(parents=True,exist_ok=True)
def tone(v): return round(v/1.4*255)
def make(base):
    im=Image.new('RGB',(N,N),(tone(base),)*3)
    return im,ImageDraw.Draw(im)
def color(v): return (tone(v),)*3
def periodic(draw,points,value):
    for dx in (-N,0,N):
        for dy in (-N,0,N):
            draw.polygon([(x+dx,y+dy) for x,y in points],fill=color(value))
# Interlocking leaf masses with dark interstices and stepped, lit leaf fans.
rng=random.Random(549)
im,d=make(.57)
for row in range(-1,10):
    for col in range(-1,10):
        x=col*17+(row%2)*8+rng.randrange(-3,4)
        y=row*16+rng.randrange(-2,3)
        outline=[(x-9,y),(x-7,y-5),(x-3,y-5),(x-3,y-8),(x+3,y-8),
                 (x+3,y-6),(x+7,y-6),(x+7,y-2),(x+10,y-2),(x+10,y+4),
                 (x+6,y+4),(x+6,y+7),(x-3,y+7),(x-3,y+5),(x-8,y+5)]
        periodic(d,outline,.82)
        periodic(d,[(x-6,y-1),(x-4,y-5),(x+2,y-5),(x+2,y-3),(x+6,y-3),
                    (x+6,y+1),(x+2,y+1),(x+2,y+3),(x-5,y+3)],1.04)
        # Three deliberately connected leaf strokes, not scattered bright dots.
        for k in range(3):
            px=x-5+k*4; py=y-2+(k%2)*2
            periodic(d,[(px,py),(px+2,py-2),(px+4,py-2),(px+4,py),(px+2,py+1),(px,py+1)],1.34 if k<2 else 1.17)
im.save(out/'leaves.png')
# Long bark plates, stepped furrows and occasional knot shoulders.
im,d=make(.96); rng=random.Random(551)
for x in range(-8,N+8,9):
    for y in range(-32,N+32,32):
        shift=rng.randrange(-2,3); h=rng.randrange(23,38)
        periodic(d,[(x,y),(x+2,y),(x+2,y+8),(x+shift+1,y+12),(x+shift+1,y+h),(x+shift-1,y+h),(x+shift-1,y+12),(x,y+8)],.64)
        periodic(d,[(x+3,y+2),(x+6,y+2),(x+6,y+h-3),(x+4,y+h-3),(x+4,y+12),(x+3,y+9)],1.14)
        periodic(d,[(x+7,y+11),(x+8,y+11),(x+8,y+23),(x+7,y+26)],.83)
for x,y in [(26,42),(83,97)]:
    for r,v in [(8,.78),(6,1.10),(4,.72),(2,.55)]:
        periodic(d,[(x,y-r*2),(x+r//2,y-r),(x+r,y),(x+r//2,y+r),(x,y+r*2),(x-r//2,y+r),(x-r,y),(x-r//2,y-r)],v)
im.save(out/'bark.png')
# Wood grain runs horizontally, following bridge boards; long worn bands/knots.
im,d=make(1.0); rng=random.Random(553)
for y in range(-6,N+8,7):
    shift=rng.randrange(-2,3)
    periodic(d,[(-10,y),(20,y),(34,y+shift),(69,y+shift),(82,y),(140,y),(140,y+1),(82,y+1),(69,y+shift+1),(34,y+shift+1),(20,y+1),(-10,y+1)],.72)
    periodic(d,[(-10,y+3),(40,y+3),(57,y+4),(106,y+4),(121,y+3),(140,y+3),(140,y+5),(106,y+6),(57,y+6),(40,y+5),(-10,y+5)],1.12)
for x,y in [(38,24),(101,85)]:
    for rx,ry,v in [(13,5,.82),(10,4,1.12),(7,3,.75),(4,1,.61)]:
        periodic(d,[(x-rx,y),(x-rx//2,y-ry),(x+rx//2,y-ry),(x+rx,y),(x+rx//2,y+ry),(x-rx//2,y+ry)],v)
im.save(out/'wood.png')
# Rock strata and mineral patches: broken connected shapes rather than grit.
im,d=make(1.0); rng=random.Random(557)
for y in range(-20,N+25,19):
    points=[(-12,y),(12,y+2),(27,y-1),(48,y+3),(72,y),(93,y+4),(113,y+1),(140,y+3)]
    periodic(d,points+[(x,py+7) for x,py in reversed(points)],.89)
    periodic(d,[(x,py+7) for x,py in points]+[(x,py+9) for x,py in reversed(points)],1.12)
for _ in range(27):
    x=rng.randrange(N); y=rng.randrange(N); w=rng.randrange(5,15); h=rng.randrange(3,7)
    periodic(d,[(x,y),(x+w-3,y),(x+w,y+2),(x+w-2,y+h),(x+2,y+h),(x+2,y+h-2),(x,y+h-2)],rng.choice([.83,.94,1.10]))
for x,y in [(23,20),(86,70),(117,111)]:
    periodic(d,[(x,y),(x+2,y),(x+2,y+6),(x+6,y+8),(x+6,y+15),(x+5,y+15),(x+5,y+9),(x+1,y+7)],.67)
    periodic(d,[(x+3,y),(x+4,y),(x+4,y+5),(x+8,y+7),(x+8,y+9),(x+7,y+9),(x+3,y+6)],1.15)
im.save(out/'rock.png')
print('Baked four reusable 128px material patterns, data textures, 64 texels/world unit.')
