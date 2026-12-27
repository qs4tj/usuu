"""Generate seamless cast metal, ice and grain micro-detail maps."""
import numpy as np
from scipy.ndimage import zoom
from PIL import Image
rng=np.random.default_rng(413)
def band(n):
    return zoom(rng.normal(size=(n,n)),512/n,order=2,mode='grid-wrap',grid_mode=True)
def save(a,path):
    Image.fromarray(np.uint8(np.clip(a,0,255))).save('art/'+path+'.png',optimize=True)
h=band(8)*.47+band(22)*.35+band(46)*.26+band(128)*.17+band(512)*.21
save(201+32*h-49*(h<-.84),'patina')
normal=np.stack([(np.roll(h,1,i)-h)*.59 for i in [1,0]]+[np.ones_like(h)],axis=-1)
save((1+normal/np.linalg.norm(normal,axis=-1,keepdims=True))*127.5,'cast')
