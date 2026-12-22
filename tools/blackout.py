"""Blender 4.3, NumPy and SciPy. From the Godot project root run
blender -b -t 2 -P tools/blackout.py -- ../forge/final
Copy fieldkit.glb from the output directory to art/taskforce after review.
The Blender and Godot meshes share vertex colors, joint origins and UVs.
"""
import sys
from pathlib import Path
from math import sin, cos, pi, radians
import bpy
import numpy as np
from mathutils import Vector, Quaternion, Matrix
sys.dont_write_bytecode=True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import taskforce as kit
from taskforce import group, pad, loft, roundel, wire, tube, band, barrel, bolt

dest = Path(sys.argv[sys.argv.index('--')+1]).resolve()
dest.mkdir(exist_ok=True, parents=True)
kit.out = dest
kit.ink = ink = ('171d24',0)
kit.uniform = cloth = ('272d31',0)
kit.seam = ('566166',0)
kit.black = black = ('14191b',3)
kit.olive = olive = ('554f40',1)
kit.web = web = ('766449',1)
kit.tan = tan = ('827257',1)
kit.shell = shell = ('917351',3)
kit.stock = stock = ('a88962',3)
kit.gun = gun = ('414c53',2)
kit.dark = dark = ('252b30',2)
kit.edge = edge = ('7e898c',2)
kit.lens = lens = ('855221',4)
kit.glass = ('2c686e',4)
kit.rust = orange = ('fa6519',6)
chalk = ('e2d5ae',6)
mark = ('ffa126',5)
skin = ('908778',0)
scar = ('67382f',6)
bone = ('cbb78b',6)
rot = ('33252a',6)
flare = ('ff8e25',7)
sides = (-1,1)


def canister(x,y,z,r):
    for depth, radius, mat in [(0,1.1,black),(.7,1.06,gun),(1.2,1.08,shell),
                               (1.6,1.06,dark),(2.3,.96,edge),(2.55,.86,black)]:
        barrel(mat,z-depth-.31,z-depth+.46,r*radius,y,20,x)
    for i in range(-2,3):
        w = r*(.76-.07*i*i)
        tube(gun,(x-w,y+i*r*.28,z-2.9),(x+w,y+i*r*.28,z-2.9),.12)


def operators():
    kit.operator()
    # Wrap-around ballistic shell and a separate suspended respirator.
    kit.parts.pop('Hood')
    group('Hood')
    loft(ink,(0,0,0),[(-18,6,6),(-12,7,8),(-8,8,10,-1),(-1,9,11),
                       (6,9,11),(12,5,7)],.79,28,fold=.26)
    loft(olive,(0,0,0),[(2.8,10,12),(4,11.1,13.4),(7,11,13.1),
         (10,10.2,12.4),(13,8.2,10.4),(15,5,7),(15.6,2,3)],.83,32)
    band(black,3.8,11.35,13.64,1.35)
    pad(dark,(0,8,-12.7),(6.4,8,2.4),.16,(-16,0,0))
    pad(gun,(0,9,-14),(3.8,4,1.3),.15,(-16,0,0))
    pad(web,(0,8,12),(14,7,3),.21,(20,0,0))
    pad(black,(0,8,13.7),(10,4,1.2),.2,(20,0,0))
    loft(dark,(0,0,-10),[(-12.7,3,2),(-10,6,4),(-6,7.6,5),
         (-3,6,5.6),(.6,2,3)],.65,20)
    for s in sides:
        pad(web,(s*5.4,12.7,-2),(2.1,3.2,15),.19,(-13,0,17*s))
        pad(dark,(s*10.65,6,0),(2,3.9,17),.16,(-9,0,0))
        for i in range(5):
            tube(edge,(s*11.4,6.6-i*.5,-6+i*3),(s*11.9,6.6-i*.5,-6+i*3),.42,8)
        roundel(black,(s*9.6,-1,.3),(6.1,13,10))
        pad(web,(s*11.1,-.8,1),(3.4,10,8.6),.2,(12,0,0),16,.6)
        wire(black,[(s*10,8,-5),(s*13,4,-3),(s*13,-2,-2),(s*12,-4,4)],.42)
        pad(black,(s*5,.25,-10.9),(11.3,7.6,5.2),.3,(0,-s*19,-s*6),20,.6)
        pad(lens,(s*4.9,.14,-12.2),(9.9,5.55,4.2),.35,(0,-s*19,-s*6),20,.53)
        wire(web,[(s*.3,3,-14),(s*5,3,-13.7),(s*9,2,-11),(s*11,1,-4)],.48)
        pad(shell,(s*6,-7.2,-11.6),(4.1,7.6,4),.28,(14,-s*29,s*18),12,.44)
        for j in range(3):
            pad(black,(s*6,-6.3-j*1.1,-13.8),(.46,2,2.5),.14,(0,78,s*12))
        wire(black,[(s*9,-3,-5),(s*8,-9,-8),(s*4,-11,-11)],.54)
    canister(0,-7,-14,3.4)
    group('Filter')
    for s in sides:
        canister(6*s,-7,-14,3.15)
    group('Defender')
    for s in sides:
        pad(shell,(s*8,-3,-10),(3,11,9),.26,(24,-s*23,0),12,.43)
        pad(gun,(s*8,6,-9),(6,3,7),.22,(12,-s*21,0))
    group('Recon')
    loft(web,(0,0,1),[(-12,11,11,5),(-7,13,12,4),(1,14,13,3),
        (7,13,15,2),(12,11,13,2),(16,7,8),(17,1,1)],.85,26,fold=.55)
    for j in range(18):
        t = (j-8.5)*.186
        x,z = sin(t)*13, cos(t)*13+4
        pad((olive,tan,web)[j%3],(x,-7+3*sin(j),z),(3,15+6*cos(4*j),2),
            .19,(18*cos(t),0,-19*sin(t)))
    group('Torso')
    # Stitched squad tabs, rescue loops and power leads.
    for s in sides:
        wire(black,[(s*12,32,-16),(s*15,37,-15),(s*14,47,-7),
                    (s*12,49,1),(s*15,41,11),(s*15,26,15)],.49)
        pad(dark,(s*13,31,-16),(4,7,2.2))
        for j in range(3):
            pad(edge,(s*13,32.9-j,-17.2),(3.2,.27,.25))
        pad(mark,(s*10.8,10,-20),(5.4,1,.48))
        wire(web,[(s*9,36,23),(s*9,42,18),(s*5,45,17),(0,45,17)],.78)
    pad(ink,(0,37.5,-17),(14,5,1))
    for j in range(3):
        pad(mark,(-3+j*3,37.4,-17.61),(1.6,3,.43),.14,(0,0,-26))
    group('Sleeve')
    loft(cloth,(0,0,0),[(-10,8,8),(-5,9,9),(1,9,9),(6,7,7),(8,4,4)],
         .8,18,fold=.24)
    band(ink,-13,7.68,7.72,4)
    band(mark,-13.4,7.82,7.84,1.28)
    pad(ink,(7.3,-4.8,0),(4.5,13,14),.27,(0,0,-12),16,.56)
    pad(web,(9.1,-4.8,0),(2.3,10,12),.23,(0,0,-12),12,.44)
    pad(ink,(10,-4.8,0),(1.2,8,10),.17,(0,0,-12))
    for j in range(3):
        pad(mark,(10.65,-4.8,2-j*2),(.48,4.6,1.04),.13,(26,0,-12))
    group('Holster')
    pad(black,(16,-19,0),(7,23,14),.18,(0,0,0),12,.4)
    pad(olive,(19,-18,0),(3,21,12),.22,n=12,ex=.47)
    pad(dark,(20.2,-17,0),(2,9,13))
    pad(web,(21,-17,0),(1,4,14))
    for j in (-1,1):
        tube(gun,(20,-17,4*j),(22,-17,4*j),.65)
    group('Fore')
    for j in range(3):
        pad(olive,(5.7-j*.25,-5-j*4,0),(2,5.4,9-j),.24,(0,0,-8),12,.45)
    group('Thigh')
    for j in range(3):
        pad(ink,(14.83,-21-j*1.34,-1),(1,1.1,8))
    group('Shin')
    for s in sides:
        wire(black,[(s*4,-13,-5),(s*5,-17,-5),(s*4,-28,-5)],.43)
    band(web,-29,6.8,7.6,2.9)


def arsenal():
    kit.rifle()
    kit.handguns()
    group('Receiver')
    # Milled receiver shroud, serial tabs and machined reveals.
    loft(dark,(0,.6,6.4),[(-16,3,3.5),(-15,3.9,4.6),(14,3.9,4.6),
                        (17,3.6,4.1),(18,3,3)],.38,16,(90,0,0))
    for s in sides:
        pad(gun,(3.94*s,2.1,6),(.54,4.38,29),.23,n=12)
        pad(black,(4.25*s,2,1),(.34,2,16),.15)
        pad(edge,(4.46*s,1.88,-1),(.19,.62,8))
        pad(shell,(4.22*s,-2,2),(.56,5.75,16),.19)
        pad(dark,(4.54*s,-2,2),(.34,3.39,11))
        for j in range(6):
            pad(gun,(s*4.76,-2,5-j*1.44),(.27,2.62,.68),.16,(-26,0,0))
        for z in (-5.1,8.65,20):
            bolt(4.44*s,-2,z,.49)
        for i in range(3):
            pad(orange,(4.31*s,2,17+i*1.2),(.23,2.1,.61),.15,(-27,0,0))
    pad(gun,(0,1.4,24.3),(6.1,7.2,1.6),.25,n=12,ex=.47)
    pad(black,(0,.4,25.25),(4.2,3,1))
    for j in range(4):
        pad(edge,(0,-.55+j*.57,25.84),(3.5,.15,.19))
    for side in sides:
        for j in range(3):
            pad(edge,(side*2.85,3.8,18+j*1.7),(.7,.44,.72),.16,(0,0,-38*side))
        barrel(black,24.6,25.25,.42,2.7,12,side*1.89)
        barrel(edge,25.25,25.47,.26,2.7,8,side*1.89)
        pad(gun,(side*3.47,2.71,21.8),(.55,2.55,3.69),.23,(0,0,side*17))
    pad(gun,(0,4.36,20.23),(5.5,.9,6.6),.2)
    for j in range(7):
        pad(black,(0,4.84,18+j*.72),(4.53,.21,.37))
    group('Reflex')
    for s in sides:
        pad(shell,(4.76*s,12.77,8.64),(.65,6.41,5.4),.22)
        pad(shell,(3.93*s,16.31,8.64),(.85,3.2,5.4),.2,(0,0,39*s))
        barrel(edge,11.12,11.41,.4,12.2,10,s*4.65)
    pad(shell,(0,17.92,8.64),(6.27,.62,5.4))
    pad(black,(0,8.22,15.46),(3.52,1.62,1.4))
    for j in [-1,1]:
        pad(chalk,(j*.72,8.25,16.22),(.64,.15,.13))
    pad(chalk,(.72,8.25,16.22),(.15,.64,.13))
    for k,end in enumerate([32,35,23,41]):
        group('Upper'+str(k))
        color = [shell,dark,web,stock][k]
        for s in sides:
            if k!=1:
                pad(color,(s*3.93,.11,-(end+9)/2),(1,6,end-10),.21)
                for j in range((end-10)//4):
                    z = -12-j*4
                    pad(black,(s*4.43,1.23,z),(.39,1.47,3),.29,n=12,ex=.48)
                    pad(dark,(s*4.44,-1.47,z),(.4,1.27,2.87),.24)
            bolt(4.39*s,0,-end+1.6,.57)
        x = 5.65 if k!=1 else -5.8
        pad(dark,(x,.7,-end+5),(3.6,4.4,9))
        barrel(gun,-end-3.5,-end+10,1.85,.61,16,x)
        barrel(black,-end-4,-end-.7,2.16,.61,18,x)
        barrel(kit.glass,-end-4.1,-end-4,1.63,.61,18,x)
        for j in range(5):
            barrel(edge,-end+j*.73,-end+j*.73+.22,1.89,.61,16,x)
        group('Clip'+str(k))
        y = [-21,-7,-18,-12][k]
        pad(color,(0,y,[-4,.4,-1.2,.1][k]),([6.46,6.82,5.46,7.4][k],2.65,
              [11,9,7.4,13.6][k]),.18,([25,0,12,6][k],0,0))
        group('Backup'+str(k))
        for s in sides:
            pad(color,(s*3.1,1.4,14),(.48,4.1,10),.19,n=12)
            for i in range(6):
                pad(black,(s*3.41,1.34,12+i*1.08),(.24,3.31,.45),.18,(-18,0,0))
            pad(orange,(s*3.42,1.4,10.35),(.21,2.44,.56),.14,(-18,0,0))
        pad(gun,(0,-5.7,.3),(4.3,2.8,7))
        barrel(black,-4.2,2,1.6,-5.5,16)
        barrel(lens,-4.35,-4.2,1.19,-5.5,16)


def infected():
    # A ruptured face beneath the remains of a field suit.
    group("Husk")
    loft(skin,(0,0,0),[(-22,7,8,6),(-12,6,8,2),(-7,6,8,2),
         (-4,8.2,9,1),(1,9,10),(5,9.3,11),(9,8,10,1),(12,5,7,1),
         (12.4,2,4,1)],.92,24,fold=.45)
    loft(rot,(0,0,-8.6),[(-13,2,1),(-11,5,3),(-7,6.6,3),(-4,6,3),(-1,4,1)],.78,19)
    loft(skin,(0,0,-7),[(-14,2.1,2),(-13,4,4),(-11,5.7,4.5),(-10,6,3.8)],.79,18)
    for j in range(8):
        x=sin(j*3)*6
        roundel(rot if j%3 else scar,(x,8+sin(j)*2,-7.8+.08*x*x),(1.8,2.7,1.5))
    for j in range(8):
        x=sin(j*9)*7
        wire(scar,[(x,7,4),(x*.9,2,10),(x*.87,-3,9),(x*.64,-12,8)],.42)
    for j in range(3):
        band(ink,-17+j*1.6,8+j*.66,10+j*.6,2.1)
    roundel(scar,(0,-11.4,-8),(12,4,7),n=14)
    for s in sides:
        roundel(rot,(s*4,.3,-9.6),(8,6,4),(0,-s*17,-s*18))
        roundel(flare,(s*4,.4,-11.4),(2.42,1.22,1.28),(0,-s*17,s*22))
        roundel(skin,(s*4.3,3,-10.1),(10,4.2,4),(0,-s*18,s*22))
        roundel(skin,(s*6,-3.1,-8.7),(5.5,4.3,5),(0,-s*25,s*28))
        roundel(rot,(s*1,-2,-11),(1.6,3,2),(0,0,15*s))
        for j in range(5):
            x = s*(.54+j*1.07)
            z = -12.15+j*j*.14
            h = 4.1 if j==3 else 1.65+.74*cos(j*4+s)
            loft(bone,(x,-4.4,z),[(-h,.08,.095),(-.6,.59,.63),(.7,.61,.62)],.72,7)
            loft(bone,(x*.85,-11.2,z+.39),[(-1,.51,.51),(.4,.62,.56),(h*.77,.1,.1)],.82,7)
        for j in range(3):
            wire(scar,[(s*(4.7+j),-10,-9.8+j),(s*(6+j),-6,-9+j),
                       (s*(6+j),-1,-7+j)],.38)
            wire(rot,[(s*(2+j),3,-11),(s*(4+j),7,-9.2),
                      (s*(3+j),10,-7.2),(s*(6+j),8,-4)],.19)
        roundel(skin,(s*8.6,-1,.3),(3.6,6.6,3.8))
    group("Ruin")
    loft(cloth,(0,0,0),[(-11,13,10),(-5,17,12),(4,16,11),(13,14,10),
        (24,16,11),(32,20,13),(39,22,12),(45,17,10),(51,9,8,-2),
        (57,7,7,-4)],.84,24,fold=.83)
    band(ink,0,17.4,12.4,6)
    pad(dark,(0,0,-13),(8,4,1))
    loft(rot,(0,0,-10),[(10,3,1),(14,7,2),(24,10,3.5),(32,13,4.5),
         (40,10,3),(44,4,2)],.86,22,fold=.71)
    wire(scar,[(1,12,-11),(2,21,-13),(0,24,-13),(-2,33,-14),(0,42,-12)],1.26)
    for j in range(7):
        x=2*sin(j*4)
        wire(scar,[(x,27,-14),(x*2,22,-13),(x*3,11+j,-11)],.53)
    for j in range(4):
        wire(ink,[(0,42+j*1.2,10),(-13,40+j*1.2,4),(-12,39+j*1.2,-9),
            (1,39+j*1.2,-14),(10,41+j*1.2,-10),(12,44,3),(0,42+j*1.2,10)],1.7)
    for j in range(6):
        pad(olive,(-13,16+j*3,-10.4),(5.4,2.1,3),.15,(9,0,12))
    wire(black,[(-16,37,-9),(-14,28,-13),(-11,14,-11),(-3,6,-13),(8,4,-11)],1.1)
    for s in sides:
        kit.pack(web,s*14,3,-8,8,14,9)
        for i in range(6):
            y=37-i*3.34+sin(i*1.7+s)
            x=13-i*.69
            wire(skin if i%3 else scar,[(s*x,y,-9),(s*x*.74,y-.7,-12.3),
                (s*x*.56,y-1,-13.6),(s*(1+i*.36+sin(s+i)),y-3+sin(i),-14.1+i*.16)],
                1.21-i*.079,9)
        wire(web,[(s*14,3,-8),(s*13,19,-10),(s*16,36,-10),
                  (s*11,46,-7),(s*12,43,9),(s*7,3,12)],1.82)
        for j in range(4):
            pad(ink,(s*(10+j*1.6),10+j*6,-9),(6,12,4),.21,(14,0,-s*22))
        wire(web,[(s*14,40,9),(s*10,29,13),(-s*10,8,12),(-s*15,3,6)],2.1)
        for i in range(4):
            pad(web,(s*14,25-i*4,11),(4,7,3),.16,(0,0,18*s))
    for j in range(9):
        roundel(skin,(0,10+j*4.4,11.5),(6,6,6))
    group("Rag")
    loft(cloth,(0,0,0),[(-31,5,5),(-24,5.6,6),(-16,7,7.2),(-8,8,8),
                    (1,8,9),(6,6,7),(8,2,3)],.84,20,fold=.98)
    band(web,-11,8.2,8.2,4)
    for i in range(6):
        pad(ink,(6.4*sin(i),-20,6.4*cos(i)),(3,10+6*cos(i*3),3),.25,(9,0,11*i))
    group('Tendon')
    loft(skin,(0,0,0),[(-28,3.6,4),(-22,4.1,4.1),(-14,5,5.6),(-7,6.6,6.9),
            (0,5.6,6),(4,4,4)],.93,19,fold=.65)
    for j in range(6):
        wire(scar if j%2 else skin,[(6*sin(j),-4,6*cos(j)),(5.4*sin(j+.2),-12,5.4*cos(j+.2)),
            (4.1*sin(j-.2),-23,4*cos(j-.2))],.62)
    for i in range(3):
        band(web,-6-i*2.7,6.99-i*.38,7.15-i*.4,2.25)
    group('Claw')
    roundel(skin,(0,-5,0),(10,14,6.9))
    for i in range(4):
        x=(i-1.5)*2.25
        h=15+2.7*sin(i)
        wire(skin,[(x,-7,0),(x*1.19,-12,1),(x*1.42,-h,-.26)],1.13,9)
        loft(bone,(x*1.42,-h,0),[(-5,.07,.07,-3.2),(-2.2,.72,.72,-1),
            (.4,1.21,1.22)],.9,8)
    wire(skin,[(-3,-2,0),(-6,-5,-1),(-6.3,-9,-3)],1.56,10)
    group('Fist')
    roundel(skin,(0,-5,0),(13,15,12))
    for j in range(4):
        x=j*2.77-4.1
        pad(rot,(x,-8,-3),(3.22,8,9),.29,(18,0,0),12,.62)
        pad(skin,(x,-8.7,-3.6),(3.25,7.63,9.45),.28,(18,0,0),12,.64)
        loft(bone,(x,-12,-4),[(-2,.1,.1),(1,1.51,1.4)],.8,7)
    wire(skin,[(-5,-1,0),(-6,-6,-5),(-1,-6,-8)],1.9)
    group('TornLeg')
    kit.sleeve([(-44,6,7,0),(-39,7,7.8,0),(-30,8.7,8.8,0),
                (-19,9.3,9.6,0),(-9,9.2,11,0),(3,9.3,11.5,0)],8)
    for j in range(5):
        band(web if j==2 else ink,-18-j*1.97,9.6,10.4,1.74)
    for j in range(5):
        x=sin(j*3.7)*3
        pad(scar if j%2 else skin,(x,-12-j*1.42,-10),(6,1.4,1.52),.28,(0,0,25),12,.51)
    pad(ink,(8.8,-13,1),(4.9,14,16),.2,(12,0,0),12,.41)
    group('TornBoot')
    for v,n,uv,c,f in kit.parts['Shin']:
        if v[:,1].max() < -26:
            kit.parts['TornBoot'].append([v,n,uv,c,f])
    loft(skin,(0,0,0),[(-37,5,5),(-26,5.1,5.1),(-18,6.5,7,1),(-12,6.3,6.6,1),
          (-6,5.5,5.6),(0,6.7,7),(4,6,6)],.91,17,fold=.42)
    roundel(skin,(0,0,-4),(11,12,8))
    for j in range(3):
        wire(scar,[(j-3,-3,-5),(2*j-4,-11,-5.7),(j-2,-18,-6),(0,-26,-5)],.35)
    for j in range(5):
        band(web if j%2 else olive,-20-j*2.1,7-j*.25,7.1-j*.26,2.34)
    for j in range(8):
        pad(cloth,(sin(j*.8)*6.7,1,cos(j*.8)*7),(5,9+4*sin(j*4),4),.24,(9,0,7*j-26))
    for k in range(4):
        group('Crown'+str(k))
        if k==0:
            for j in range(7):
                loft(rot,(-1,10,6-j*1.9),[(-3,1.9,1.4),(4,1.43,1.3,1),
                     (6+3*sin(j*.64),.13,.1,4)],.92,8,(12,0,-10))
        if k==1:
            loft(dark,(0,0,0),[(2,10,12),(5,11,13),(10,9,11),(14,5,6),(15,1,2)],.8,22)
            band(web,4,11.4,13.4,2.4)
            for s in sides:
                pad(gun,(s*8,-3,-7),(4,11,8),.19,(16,0,17*s))
            pad(dark,(0,-10,-11),(14,7,5),.23,(0,0,0),16,.48)
            for j in range(-4,5):
                pad(black,(j*1.12,-10,-13.65),(.62,4,.5))
        if k==2:
            for s in sides:
                for j in range(3):
                    roundel(scar,(s*(7+j),5-j*4,-1),(7,8,9))
                    roundel(flare,(s*(7+j),5-j*4,-5.1),(2.6,2.7,2))
            canister(0,-8,-11.5,4.5)
        if k==3:
            for j in range(6):
                pad(ink,(0,-12+j*1.28,-10.65),(15-j*.3,3,6.6),.27,(0,0,11-j*3),16,.5)
        group('Mutation'+str(k))
        for s in sides:
            for j in range(5):
                x = (13+j*2)*s
                if k==2:
                    roundel(scar,(x,40-j,-6),(9,14,11))
                    for b in range(3):
                        roundel(flare,(x,43-j-b*3,-11),(1.9,2.3,1.6))
                elif k==1:
                    pad(olive,(x,44-j*2,-1),(10,13,21),.34,(12,0,-s*26),16,.61)
                    pad(gun,(x,46-j*2,-3),(11,11,20),.31,(12,0,-s*26),16,.52)
                elif k==0:
                    loft(bone,(x,44-j*.96,1),[(-3,3,4),(4,2.4,3,2),
                        (17-j*1.25,.1,.1,6)],.9,10,(0,0,-s*(14+7*j)))
        if k==3:
            for i in range(21):
                t=(i-10)*.18
                pad(('413846',0),(19*sin(t),22,14*cos(t)+2),(6,51+14*sin(i),4),
                    .21,(-18*cos(t),0,11*sin(t)))
            loft(ink,(0,44,-2),[(-2,17,13),(5,16,12),(11,11,10)],.81,24,fold=.5)


bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
meshes = {}
materials = []
for i,name in enumerate(['Ripstop','Canvas','Parkerized steel','Polymer','Visor',
                         'Unit tape','Enamel','Infection']):
    mat=bpy.data.materials.new(name)
    mat.use_nodes=True
    nodes=mat.node_tree.nodes
    shader=nodes.get('Principled BSDF')
    color=nodes.new('ShaderNodeVertexColor')
    color.layer_name='Swatch'
    links=mat.node_tree.links
    links.new(color.outputs[0],shader.inputs['Base Color'])
    shader.inputs['Roughness'].default_value=[.84,.77,.41,.58,.21,.65,.56,.52][i]
    shader.inputs['Metallic'].default_value=[0,0,.62,.07,.65,0,0,0][i]
    if i==7:
        links.new(color.outputs[0],shader.inputs['Emission Color'])
        shader.inputs['Emission Strength'].default_value=4
    if i<4:
        noise=nodes.new('ShaderNodeTexNoise')
        noise.inputs['Scale'].default_value=92
        noise.inputs['Detail'].default_value=2
        bump=nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value=.28 if i<2 else .12
        bump.inputs['Distance'].default_value=.001
        links.new(noise.outputs[0],bump.inputs['Height'])
        links.new(bump.outputs[0],shader.inputs['Normal'])
    materials.append(mat)


def build_mesh(key,v,n,uv,c,f):
    # Bake small variations of dye and localized scratches into both exports.
    x,y,z=v.T
    channel=(8*c[:,3]).astype(int)
    wear=np.sin(.73*x+.42*y)*np.cos(.46*z+.56*y)+.55*np.sin(2*x+y-z)
    tint=np.where(channel<=1,1+.17*wear,1+.055*wear)
    c[:,:3]*=tint[:,None]
    data=bpy.data.meshes.new(key)
    data.from_pydata((v*.01).tolist(),[],f.tolist())
    data.update()
    shade=data.color_attributes.new(name='Swatch',type='FLOAT_COLOR',domain='POINT')
    rgba=c.copy()
    rgba[:,3]=1
    shade.data.foreach_set('color',rgba.astype('f').ravel())
    layer=data.uv_layers.new(name='Fabric')
    layer.data.foreach_set('uv',uv[f].astype('f').ravel())
    for mat in materials:
        data.materials.append(mat)
    data.polygons.foreach_set('material_index',(c[f[:,0],3]*8).astype('i'))
    data.polygons.foreach_set('use_smooth',np.ones(len(f),bool))
    data.normals_split_custom_set_from_vertices(n.tolist())
    meshes[key]=data


operators()
arsenal()
infected()
kit.bake(build_mesh=build_mesh)


def node(name, parent=None, pos=(0,0,0), angles=(0,0,0), mirror=1):
    obj=bpy.data.objects.new(name,meshes.get(name))
    sc.collection.objects.link(obj)
    obj.parent=parent
    obj.location=pos
    obj.rotation_euler=tuple(map(radians,angles))
    obj.scale.x=mirror
    if not obj.data: obj.empty_display_size=.05
    return obj


def weapon(k, parent, pos, sidearm=False):
    gun=node('Sidearm' if sidearm else 'Primary',parent,pos)
    names = ['Backup'+str(k),'SmallClip'] if sidearm else [
        'Upper'+str(k),'Receiver','Stock'+str(k) if k else 'Buttstock',
        'Scope' if k==3 else 'Reflex','Clip'+str(k)]
    for key in names:
        node(key,gun)
    return gun


def reach(arm, fore, delta, s):
    d=min(delta.length,.638)
    aim=delta.normalized()
    pole=Vector((s*.52,-1,.17))
    bend=(pole-aim*pole.dot(aim)).normalized()
    split=(.293**2-.348**2+d*d)/(2*d)
    elbow=aim*split+bend*max(.293**2-split**2,0)**.5
    down=Vector((0,-1,0))
    arm.rotation_mode=fore.rotation_mode='QUATERNION'
    arm.rotation_quaternion=down.rotation_difference(elbow.normalized())
    fore.rotation_quaternion=arm.rotation_quaternion.inverted() @ down.rotation_difference((aim*d-elbow).normalized())


def pair(k):
    for dead in [False,True]:
        name=['Falcon','Bastion','Spark','Ghost','Fang','Crag','Wailer','Wraith'][k+4*dead]
        root=node(name,None,((-.47 if dead else .47)+k*4,0,0),(90,0,-23 if dead else 29))
        spine=node('Spine',root,(0,1,0),(13 if dead else 0,0,0))
        head=node('HeadSocket',spine,(0,.65,-.096) if dead else (0,.624,-.025),(-6 if dead else 0,9 if dead else -13,0))
        if dead:
            head.rotation_euler.z = radians(9)
            node('Husk',head)
            node('Crown'+str(k),head)
            node('Ruin',spine)
            node('Mutation'+str(k),spine)
            if k==3: node('Recon',head)
        else:
            node('Hood',head)
            node('Torso',spine)
            node(['Night','Defender','Filter','Recon'][k],head)
            if k!=3: node(['Radio','Shells','Medic'][k],spine)
            gun=weapon(k,spine,(.033,.265,-.351))
            gun.scale=(.77,)*3
            gun.rotation_euler=(radians(-21),radians(59),0)

        for s in sides:
            leg=node('Hip',root,(.096*s,.926,0),(5*s,0,6*s))
            node('TornLeg' if dead else 'Thigh',leg,mirror=s)
            if not dead and s==1:
                node('Holster',leg)
                backup=weapon(k,leg,(.163,-.193,-.018),True)
                backup.scale=(.72,)*3
                backup.rotation_euler.x=radians(-90)
            node('TornBoot' if dead else 'Shin',leg,(0,-.417,0),(-6,0,0),s)
            arm=node('Shoulder',spine,(.214*s,.408 if dead else .421,0),(2+s*7,0,s*19))
            node('Rag' if dead else 'Sleeve',arm,mirror=s)
            fore=node('Elbow',arm,(0,-.293,0),(24+s*10,0,0))
            node('Tendon' if dead else 'Fore',fore,mirror=s)
            hand=node(('Fist' if k==1 else 'Claw') if dead else 'Glove',fore,(0,-.263,0),mirror=s)
            if dead and k==2: hand.scale.y=1.2
            if not dead:
                target=Vector((0,-.105,.192) if s>0 else (-.027,-.046 if k in (1,3) else -.103,-.168))
                reach(arm,fore,gun.location+gun.rotation_euler.to_matrix() @ (target*.77)-arm.location,s)
        if k==1: spine.scale=(1.15,1,1.11)


for k in range(4): pair(k)
sc.world=bpy.data.worlds.new("Slate")
sc.world.color=(.033,.048,.066)
bpy.ops.mesh.primitive_plane_add(size=200, location=(0,0,-.012))
floor=bpy.data.materials.new('Studio slate')
floor.diffuse_color=(.038,.052,.065,1)
bpy.context.object.data.materials.append(floor)
# Continuous curved studio backdrop, invisible seam at the floor.
loft_rows=[(-.014,2.3),(.04,2.65),(.25,2.98),(.6,3.18),(1,3.24),(6,3.24)]
rings=80
cove=bpy.data.meshes.new('Cyclorama')
cove.from_pydata([((r+1.6)*cos(i*2*pi/rings),(r+1.6)*sin(i*2*pi/rings),z)
                  for z,r in loft_rows for i in range(rings)],[],
                 [(a+i,a+rings+i,a+rings+(i+1)%rings,a+(i+1)%rings)
                  for a in range(0,(len(loft_rows)-1)*rings,rings) for i in range(rings)])
cove.materials.append(floor)
for face in cove.polygons: face.use_smooth=True
sc.collection.objects.link(bpy.data.objects.new('Backdrop',cove))


def point(obj, target):
    obj.rotation_euler=(Vector(target)-obj.location).to_track_quat('-Z','Y').to_euler()


def softbox(pos,power,size,color):
    bpy.ops.object.light_add(type='AREA',location=pos)
    lamp=bpy.context.object
    lamp.data.energy=power
    lamp.data.shape='DISK'
    lamp.data.size=size
    lamp.data.color=color
    point(lamp,(0,0,1.2))


softbox((2.3,3,3.8),245,2.1,(1,.86,.69))
softbox((-2,2,2.2),122,2.4,(.68,.8,1))
softbox((1,-1.7,2.9),360,1.8,(.56,.75,1))
softbox((-2,-.8,1.8),165,1.3,(1,.48,.21))
bpy.ops.object.camera_add()
cam=sc.camera=bpy.context.object
sc.render.engine='CYCLES'
sc.cycles.samples=40
sc.cycles.sample_clamp_indirect=1.5
sc.cycles.max_bounces=1
sc.cycles.use_denoising=False
sc.render.resolution_x=sc.render.resolution_y=512
sc.render.resolution_percentage=100
sc.render.image_settings.file_format='PNG'
sc.view_settings.look='AgX - Medium High Contrast'
bpy.context.preferences.filepaths.save_version=0
for index,(angle,height,focus,width) in enumerate([(0,1.49,1.0,2.26),(34,1.68,1.29,1.92),(164,1.88,1.0,2.32)]):
    cam.location=(sin(radians(angle))*4,cos(radians(angle))*4,height)
    cam.data.lens=36*4/width
    cam.data.clip_start=1.0
    point(cam,(0,0,focus))
    sc.render.filepath=str(dest/f'angle{index}.png')
    if index==0:
        sc.render.filepath="//angle0.png"
        for area in bpy.context.screen.areas:
            if area.type=='VIEW_3D':
                space=area.spaces.active
                space.overlay.show_overlays=False
                space.shading.color_type='VERTEX'
                space.region_3d.view_perspective='CAMERA'
        bpy.ops.wm.save_as_mainfile(filepath=str(dest/'Blackout.blend'),compress=True)
    sc.render.filepath=str(dest/f'angle{index}.png')
    bpy.ops.render.render(write_still=True)

