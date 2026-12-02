"""Offline periodic cobblestone multiplier for stair treads (numpy/Pillow).
R/255*1.4 is scalar albedo, matching the pixel-asset material data convention.
"""
from pathlib import Path
import numpy as np
from PIL import Image
N=128
rng=np.random.default_rng(5549)
y,x=np.mgrid[:N,:N].astype(float)
u=x+1.5*np.sin(y*2*np.pi/32)
v=y+1.0*np.sin(x*2*np.pi/64)
first=np.full((N,N),np.inf); second=first.copy(); owner=np.zeros((N,N),int)
sites=[]
for row in range(16):
 for col in range(16):
  sites.append(((col+(row%2)*.5+rng.uniform(.2,.8))*8,(row+rng.uniform(.25,.75))*8))
for i,(sx,sy) in enumerate(sites):
 dx=(u-sx+N/2)%N-N/2; dy=(v-sy+N/2)%N-N/2
 d=dx*dx+dy*dy; near=d<first
 second=np.where(near,first,np.minimum(second,d)); first=np.where(near,d,first); owner=np.where(near,i,owner)
gap=np.sqrt(second)-np.sqrt(first)
variation=rng.choice([-.06,-.03,0,.03,.06],len(sites))[owner]
value=.98+variation + np.round((np.sin(x*2*np.pi/32)+np.cos(y*2*np.pi/16))*2)*.008
value=np.where(gap<.55,.53,np.where(gap<.95,.77,np.where(gap<1.4,1.10,value)))
p=Path('assets/environment/stairs/cobblestone_detail.png'); p.parent.mkdir(parents=True,exist_ok=True)
Image.fromarray(np.repeat(np.clip(value/1.4*255,0,255).astype('uint8')[:,:,None],3,2)).save(p)
print('Baked reusable 128px stair cobbles, 64 texels per world unit.')
