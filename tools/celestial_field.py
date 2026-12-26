"""Bake sky density data for Godot. Run from the checkout root with numpy, scipy and Pillow.
The RGB channels are dust, ionized gas and stellar flux. No color correction on import.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates
from PIL import Image

W, H = 4096, 1280
rng = np.random.default_rng(7919)
volume = rng.normal(size=(96,96,96)).astype('f')
data = np.zeros((H,W,3), dtype='uint8')
az = ((np.arange(W, dtype='f')+.5)/W-.5)*(2*np.pi)
for start in range(0,H,64):
    angle = (.875-(np.arange(start,start+64,dtype='f')[:,None]+.5)/H)*(np.pi*2/3)
    ray = np.stack(np.broadcast_arrays(np.cos(az)*np.cos(angle), np.sin(angle), np.sin(az)*np.cos(angle)))
    x,y,z = ray
    def noise(p):
        return map_coordinates(volume,p,order=1,mode="grid-wrap")
    warp = np.stack([noise(ray*3.8+offset) for offset in (4,14,26)])
    q = ray+.035*warp
    lat = -.29*x+.57*y-.77*z
    band = np.exp(-np.square(lat/.185))
    haze = np.exp(-np.square((lat-.07)/.43))
    clouds = sum((.68**i)*noise(q*(5.8*2.09**i)) for i in range(8))
    rift = lat+.046*clouds+.026*warp[1]
    dark = np.exp(-np.square((rift+.018)/.034))
    billows = np.maximum(.0,.9+.65*clouds+.15*noise(q*245))
    gas = np.clip(.37+.39*noise(q*5+27)+.16*clouds,0,1)
    group = .32+.68*np.square(np.cos(az*1.5-.22))
    dust = (band*.52+haze*.17+.024)*billows*group*(1-.9*dark)
    data[start:start+64,:,0] = np.uint8(np.clip(202*dust,0,255))
    data[start:start+64,:,1] = np.uint8(np.clip(235*gas*(haze*.76+.10)*billows,0,255))

# Uniform solid angles with denser, fainter clusters along the dust band.
flux = np.zeros((H,W),dtype='f')
for n,cluster in [(6200,False),(28000,True)]:
    theta = rng.uniform(-np.pi,np.pi,n)
    elev = np.arcsin(rng.uniform(0,1,n))
    px = W*(.5+theta/(2*np.pi))
    py = H*(.875-elev/(np.pi*2/3))
    a,b = np.floor(px).astype(int),np.floor(py).astype(int)
    mag = rng.random(n)**4
    brightness = .12+1.35*mag
    if cluster:
        brightness = (.025+.24*mag)*np.clip(data[b,a,0]/80,0,1)
    sx = np.minimum(.43/np.cos(elev),2.3)*(.95+.43*mag)
    sy = .38+.16*mag
    for dy in range(-3,4):
        for dx in range(-5,6):
            r2 = ((a+dx+.5-px)/sx)**2+((b+dy+.5-py)/sy)**2
            point = np.exp(-.5*r2) + .052*mag*np.exp(-.05*r2)
            np.add.at(flux,(b+dy,(a+dx)%W),brightness*point)
data[:,:,2] = np.uint8(np.clip(255*np.sqrt(flux),0,255))
dest = Path('art/field/celestial.png')
Image.fromarray(data).save(dest,optimize=True)
print(dest,dest.stat().st_size)
