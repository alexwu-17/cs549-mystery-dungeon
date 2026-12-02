"""Bake periodic, clustered limestone detail. Offline only; no runtime noise/bake.
Requires numpy and Pillow. Run from the repository root.
"""
from pathlib import Path
import numpy as np
from PIL import Image

SIZE = 512
rng = np.random.default_rng(549)
y, x = np.mgrid[:SIZE, :SIZE].astype(float)
# Smooth periodic distortion softens the polygon boundaries into worn stone.
u = x + 3.0*np.sin(y*2*np.pi/64) + 1.4*np.sin((x+y)*2*np.pi/128)
v = y + 2.8*np.sin(x*2*np.pi/128) + 1.2*np.sin((y-x)*2*np.pi/64)
# Jittered cells, plus sparse extra sites, create varied slab sizes.
sites = []
for j in range(18):
    for i in range(18):
        sites.append(((i+rng.uniform(.16,.84))*SIZE/18,
                      (j+rng.uniform(.16,.84))*SIZE/18))
for _ in range(45):
    sites.append(tuple(rng.uniform(0,SIZE,2)))
first = np.full((SIZE,SIZE),np.inf)
second = first.copy()
owner = np.zeros((SIZE,SIZE),int)
for index,(sx,sy) in enumerate(sites):
    dx = (u-sx+SIZE/2)%SIZE-SIZE/2
    dy = (v-sy+SIZE/2)%SIZE-SIZE/2
    d = dx*dx+dy*dy
    nearer = d < first
    second = np.where(nearer,first,np.minimum(second,d))
    first = np.where(nearer,d,first)
    owner = np.where(nearer,index,owner)
# Distance difference approximates a soft, narrow joint in pixel space.
gap = np.sqrt(second)-np.sqrt(first)
slab = rng.uniform(-.03,.03,len(sites))[owner]
# Coherent mineral clouds; quantized, contiguous patches, never per-pixel RNG.
cloud = (np.sin(x*2*np.pi/64 + .9*np.sin(y*2*np.pi/128))
         + .55*np.sin((x+y)*2*np.pi/32)
         + .3*np.cos((x-2*y)*2*np.pi/16))
pigment = np.round(cloud*2)/2 * .026
value = .985 + slab + pigment
value = np.where(gap < .65, .76 + slab*.3,
        np.where(gap < 1.45,.90 + slab, value))
# A few larger, connected weathering pockets within each slab (not speckles).
pockets = (np.sin(x*2*np.pi/32)*np.sin(y*2*np.pi/64) > .78) & (gap>2.5)
value -= pockets*.035
# Sparse connected mineral ribbons and their light shoulders; coherent clusters.
ribbon = np.sin((y + 2.0*np.sin(x*2*np.pi/32))*2*np.pi/16)
mask = (cloud > .1) & (gap > 2.5)
value -= ((ribbon > .86) & mask)*.035
value += ((ribbon < -.88) & mask)*.015
warm = rng.uniform(-.012,.012,len(sites))[owner]
# Source tint is still the game's beige. Texture is a near-white multiplier.
rgb = np.stack([value+warm,value,value-warm],axis=-1)
# Keep multiplication <= 1; normalize mean of main stone close to original tint.
rgb = np.clip(rgb*.98,0,1)
height = np.clip(gap/2.2,0,1)*.65 + cloud*.015
# One-texel derivative; encode a modest tangent slope for natural lighting.
dx = (np.roll(height,-1,1)-np.roll(height,1,1))*.23
dz = (np.roll(height,-1,0)-np.roll(height,1,0))*.23
normal = np.stack([-dx,-dz,np.ones_like(dx)],axis=-1)
normal /= np.linalg.norm(normal,axis=-1,keepdims=True)
out = Path('assets/environment/floors')
out.mkdir(parents=True,exist_ok=True)
Image.fromarray(np.round(rgb*255).astype('uint8')).save(out/'limestone_color.png')
Image.fromarray(np.round((normal*.5+.5)*255).astype('uint8')).save(out/'limestone_normal.png')
print('Baked 512px periodic limestone: 64 texels/tile, 8-tile repeat; no runtime generation.')
