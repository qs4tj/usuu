"""First-person field gloves. Run python3 tools/gloves.py from the project root.
The grip centre is the origin. Fingers curl towards +X on the support side.
"""
import numpy as np
from taskforce import (group, bake, unit, mesh, loft, tube, pad, wire, roundel,
                       gun, black, rubber, web, edge, tape, dark, rust, uniform, ink)

leather = ('43413d', 1)
suede = ('565347', 1)
stitch = ('928c79', 1)

def finger(points, radii, material=leather):
    """Sweep a continuously tapered, padded finger with smooth joint bends."""
    points = np.array(points, float)
    vertices, faces = [], []
    n = 12
    axis = np.array([0., 1., 0.])
    for i, (p, r) in enumerate(zip(points, radii)):
        tangent = unit(points[min(i+1, len(points)-1)] - points[max(i-1, 0)])
        side = unit(np.cross(tangent, axis))
        axis = np.cross(side, tangent)
        for j in range(n):
            angle = j * 2 * np.pi / n
            vertices.append(p + r * (np.cos(angle)*axis + np.sin(angle)*side))
            if i:
                a, b = i*n+j, i*n+(j+1)%n
                faces.extend([(a-n,b-n,a),(b-n,b,a)])
    mesh(vertices, faces, material)

def glove(trigger):
    group("TriggerGlove" if trigger else "SupportGlove")
    loft(leather, (0,0,0), [
        (-5,1.3,1.65,1.6,-3.6),(-4.3,1.95,3.55,.55,-3.9),
        (-2.4,2.1,4.7,.3,-4.05),(.4,2.2,5.25,.25,-4.15),
        (3.4,2.05,4.85,.2,-4.1),(4.9,1.4,3.1,-.4,-3.9)],.81,24,fold=.3)
    # Back-of-hand shell, stitched reinforcement and rubber knuckle guards.
    pad(suede,(-6,.18,.13),(1.2,8.35,7.83),.35,(0,-5,1),16,.74)
    pad(ink,(-6.48,.5,.5),(.68,6.14,4.8),.25,(0,-5,1),16,.56)
    for i in range(4):
        y = 3.25-i*2.15
        z = -3.1+.2*abs(i-1)
        if i==0 and trigger:
            path = [(-4,y,z),(-3.9,y,-4.4),(-3.6,y+.31,-6.5),(-3,y+.57,-8.25),
                    (-2.6,y+.53,-9.6),(-1.35,y+.43,-10.1),(-.71,y+.32,-10.),(-.36,y+.32,-9.95)]
        else:
            path = [(-4,y,z),(-3.1,y,z-1.11),(-1.5,y-.1,z-1.21),
                    (.35,y-.18,z-1.07),(2.19,y-.21,z-.54),(3.1,y-.12,-1.7),
                    (3.35,y,-.55),(3.29,y,.08)]
        finger(path,[1.26,1.18,1.,1.09,.94,1.,.79,.16])
        roundel(black,(-5.84,y,z+.03),(2.25,2.28,3.55),n=14)
        pad(rubber,(-6.84,y,z-.12),(.42,1.3,1.96),.24,n=12,ex=.61)
        for j in (-.43,.43):
            tube(stitch,(-6.76,y+j*.63,.27),(-6.76,y+j*.63,1.48),.066)
        tube(ink,(-2.2,y-.74,z-2.03),(-2.2,y+.68,z-2.03),.12)
    finger([(-3,1.4,3.6),(-2.2,3.1,4.6),(-.64,4,4.83),(1.08,4.33,4.25),
            (2.76,4.42,3.35),(3.6,4.15,1.78),(3.8,4,1.08)],
           [2.4,1.93,1.68,1.43,1.28,1.18,.16], suede)
    wire(stitch,[(-6.58,-3.6,.6),(-6.51,-3.35,2.3),(-5.91,-2.,3.51),(-5.2,.2,4.86)],.07)
    roundel(leather,(-4.45,-1.23,4.08),(6.6,7.6,7.26),n=16)
    if trigger:
        from taskforce import parts
        for v,n,uv,c,f in parts['TriggerGlove']:
            v[:,0] *= -1
            n[:,0] *= -1
            f[:,[0,1]] = f[:,[1,0]]

def cuffs():
    # +Z follows forearm towards elbow, +Y points up the watch face.
    group("Cuff")
    loft(uniform,(0,0,0),[(i,4.08+.108*i,3.71+.121*i) for i in range(-2,15)],.83,24,(90,0,0),fold=.63)
    for z,col,r in [(0,rubber,4.28),(1,web,4.31),(2.,black,4.42),(3.,web,4.5),(10.,ink,5.44),(11.,web,5.5)]:
        tube(col,(0,0,z-.46),(0,0,z+.46),r,32)
        tube(tape,(0,0,z+.31),(0,0,z+.42),r+.08,32)
    group("Chrono")
    tube(black,(0,0,5),(0,0,9),5.28,32)
    for y,r,h,c in [(4.25,3.3,1.16,dark),(5.4,3.12,.36,edge),(5.76,2.91,.16,black),(5.95,2.51,.1,ink)]:
        tube(c,(0,y,7),(0,y+h,7),r,36)
    for i,t in enumerate(np.arange(36)*np.pi/18):
        x,z = np.cos(t),np.sin(t)
        r = 1.91 if i%3==0 else 2.25
        tube(tape if i%3==0 else gun,(x*r,6.09,7+z*r),(x*2.44,6.09,7+z*2.44),.073 if i%3==0 else .042)
    for x,z,c in [(-1.25,-.76,tape),(.89,-1.66,tape),(.45,2.16,rust)]:
        tube(c,(0,6.16,7),(x,6.16,7+z),.103)
    tube(edge,(0,6.15,7),(0,6.34,7),.24,16)
    for s in (-1,1):
        tube(gun,(s*2.85,4.91,7),(s*3.59,4.91,7),.56,12)

glove(False)
glove(True)
cuffs()
bake("gloves.glb")
