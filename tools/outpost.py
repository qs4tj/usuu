"""From the Godot root: blender -b -t 2 -P tools/outpost.py -- ../outpost/v1
Plan coordinates are metres east, south, up. Export collision with the art.
"""
import bpy, bmesh, sys, math
from math import pi, sin, cos, sqrt
from mathutils import Vector
from pathlib import Path
from collections import defaultdict

dest = Path(sys.argv[sys.argv.index('--')+1]).resolve()
dest.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.samples = 14
scene.cycles.use_denoising = False
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.view_settings.look = 'AgX - Medium High Contrast'
world = bpy.data.worlds.new('Maritime haze')
scene.world = world
world.use_nodes = True
bg = world.node_tree.nodes.get('Background')
bg.inputs[0].default_value = (.54,.73,.98,1)
bg.inputs[1].default_value = .67
sun = bpy.data.lights.new('Late shift','SUN')
sun.energy = 5.2
sun.color = (1,.83,.61)
sun.angle = .09
light = bpy.data.objects.new('Sun',sun)
scene.collection.objects.link(light)
light.rotation_euler = Vector((.49,.57,-1.12)).to_track_quat('-Z','Y').to_euler()

palette = dict(ink='202c36', steel='536271', silver='a4b3b8', ivory='e6e5d7',
               amber='ffb623', red='d54a25', blue='0d7082', navy='20445b',
               jade='479096', lamp='ffdf9b', rubber='141d24', glass='203e50',
               paint='ded8bd', concrete='a2a6a3', deck='6e716f', stripe='f4531c')
textures = {'concrete':'concrete_wall_004', 'deck':'worn_asphalt', 'steel':'metal_plate',
            'blue':'box_profile_metal_sheet','navy':'box_profile_metal_sheet','red':'box_profile_metal_sheet'}
materials = {}
for name,hexcode in palette.items():
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    shader = mat.node_tree.nodes.get('Principled BSDF')
    color = tuple((c/255)**2.2 for c in bytes.fromhex(hexcode))+(1,)
    shader.inputs['Base Color'].default_value = color
    shader.inputs['Roughness'].default_value = .31 if name=='glass' else .64
    if name in ('steel','silver','ink'): shader.inputs['Metallic'].default_value = .45
    if name=='lamp':
        shader.inputs['Emission Color'].default_value = color
        shader.inputs['Emission Strength'].default_value = 1.3
    if name in textures:
        for suffix,channel in [('', 'Base Color'),('_n','Normal'),('_r','Roughness')]:
            if not suffix and name not in ('deck','concrete'):
                continue
            path = Path('art/field',textures[name]+suffix+'.jpg').resolve()
            node = mat.node_tree.nodes.new('ShaderNodeTexImage')
            node.image = bpy.data.images.load(str(path),check_existing=True)
            feed = node.outputs['Color']
            if suffix:
                node.image.colorspace_settings.name = 'Non-Color'
            if channel=='Normal':
                normal = mat.node_tree.nodes.new('ShaderNodeNormalMap')
                normal.inputs['Strength'].default_value = .48 if name in ('deck','concrete') else .27
                mat.node_tree.links.new(feed,normal.inputs['Color'])
                feed = normal.outputs['Normal']
            mat.node_tree.links.new(feed,shader.inputs[channel])
    materials[name] = mat

# Build material batches per district for frustum culling on mobile.
parts = defaultdict(lambda: ([],[],[]))
colliders = []
zone = 'Perimeter'
def point(x,z,h):
    return Vector((x,-z,h))

def mesh(mat, verts, faces):
    vertices, polygons, slots = parts[zone]
    offset = len(vertices)
    vertices.extend(verts)
    polygons.extend(tuple(i+offset for i in face) for face in faces)
    slots.extend([mat]*len(faces))

def bounds(x,z,y,w,d,h,roll=0):
    colliders.append([round(n,5) for n in (x,y,z,w,h,d,roll)])

def box(x,z,y,w,d,h,mat,solid=False,roll=0):
    if solid: bounds(x,z,y,w,d,h,roll)
    v = [point(x+i*w*cos(roll)/2-k*h*sin(roll)/2,z-j*d/2,y+i*w*sin(roll)/2+k*h*cos(roll)/2)
         for k in (-1,1) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
    mesh(mat,v,[(3,2,1,0),(4,5,6,7),(0,1,5,4),(1,2,6,5),(2,3,7,6),(3,0,4,7)])

def tube(a,b,r,mat,n=10,r2=None):
    a,b = point(*a),point(*b)
    axis = (b-a).normalized()
    basis = axis.orthogonal().normalized()
    other = axis.cross(basis)
    v = [origin+rad*(basis*cos(i*2*pi/n)+other*sin(i*2*pi/n))
         for origin,rad in [(a,r),(b,r if r2 is None else r2)] for i in range(n)]
    faces = [tuple(reversed(range(n))),tuple(range(n,2*n))]
    faces += [(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    mesh(mat,v,faces)

def post(x,z,y,h,r,mat,n=14,r2=None):
    tube((x,z,y),(x,z,y+h),r,mat,n,r2)

font = bpy.data.fonts.load(str(Path('art/Rajdhani-Bold.ttf').resolve()))
def label(x,z,y,words,size,mat='ivory',face=0):
    data = bpy.data.curves.new(words,'FONT')
    data.body, data.font, data.size = words,font,size
    data.align_x, data.align_y = 'CENTER','CENTER'
    obj = bpy.data.objects.new(words,data)
    scene.collection.objects.link(obj)
    obj.rotation_euler = (pi/2 if face!=9 else 0,0,face*pi/2 if face!=9 else 0)
    obj.location = point(x,z,y)
    bpy.context.view_layer.update()
    model = obj.to_mesh()
    mesh(mat,[obj.matrix_world@v.co for v in model.vertices],[tuple(p.vertices) for p in model.polygons])
    obj.to_mesh_clear()
    bpy.data.objects.remove(obj,do_unlink=True)

def hvac(x,z,h):
    box(x,z,h+.45,2.5,1.73,.9,'steel')
    box(x,z,h+.94,2.58,1.78,.09,'silver')
    for j in range(8): box(x,z+.87,h+.13+j*.09,2.1,.05,.053,'ink')
    for i in [-.6,.6]:
        post(x+i,z,h+.97,.05,.53,'ink',20)
        for j in range(-4,5): box(x+i+j*.1,z,h+1.04,.025,.87,.025,'silver')

def block(x,z,w,d,h,mat='blue',sign=''):
    # Precast plinth, folded metal rain screen, recessed ribbon windows.
    box(x,z,h/2,w,d,h,'concrete',True)
    box(x,z,h-.09,w+.27,d+.27,.22,'ink')
    box(x,z,h+.05,w+.08,d+.08,.1,'steel')
    for s in [-1,1]:
        for axis in [0,1]:
            width = d if axis else w
            def panel(u,y,b,t,color,lift=.04,depth=.08):
                if axis: box(x+s*(w/2+lift),z+u,y,depth,b,t,color)
                else: box(x+u,z+s*(d/2+lift),y,b,depth,t,color)
            panel(0,h*.64,width,h*.61,mat)
            panel(0,h*.34,width,.14,'ivory',.09)
            panel(0,.34,width,.68,'steel')
            for i in range(int(width/1.35)+1):
                panel((i-int(width/1.35)/2)*1.35,h*.64,.062,h*.62,'ink',.101)
            if width>=5 and h>=4.2:
                panel(0,h-.99,width-.86,1.06,'ink',.13)
                panel(0,h-.98,width-1.02,.76,'glass',.18)
                panel(0,h-1.54,width-.66,.12,'silver',.19,.25)
                for i in range(1,int(width)):
                    panel(i-width/2,h-.98,.058,.84,'steel',.239)
            for side in [-1,1]:
                panel(side*(width/2-.19),h*.5,.19,h,'steel',.13,.21)
            if width>4:
                panel(0,2.88,1.46,.24,'ink',.18)
                panel(0,2.86,1.23,.098,'lamp',.23)
    if sign:
        box(x,z+d/2+.29,2.,min(w-.3,7.4),.12,1.35,'ink')
        label(x,z+d/2+.37,2.,sign,min(.96,w/len(sign)*1.48))
    if min(w,d)>4:
        if x*z>0 or w>10:
            hvac(x-.14*w,z,h+.12)
            for k in [-.32,.32]:
                tube((x+.5,z+k,h+.31),(x+w*.48,z+k,h+.31),.116,'silver')
                post(x+w*.48,z+k,h,.31,.116,'silver')
        else:
            for j in [-.18,.18]:
                box(x,z+j*d,h+.21,w*.7,.9,.28,'ink')
                box(x,z+j*d,h+.36,w*.68,.8,.04,'glass')
                for k in [-.23,0,.23]: box(x+k*w,z+j*d,h+.39,.08,.83,.04,'silver')
        for j in [-1,1]: box(x,z+j*(d/2-.12),h+.23,w,.18,.31,'silver')

def gate(x,z,y,side,title):
    box(x,z,y+1.97,.23,6.,3.94,'ink')
    for i in range(17):
        box(x+.13*side,z,y+.13+i*.207,.055,5.44,.177,'steel')
    box(x+.19*side,z,y+2.29,.1,5.15,1.38,'navy')
    label(x+.25*side,z,y+2.29,title,.67,'ivory',side)
    for i in [-1,1]:
        box(x+.27*side,z+i*2.9,y+1,.21,.24,2,'amber')
        for j in range(4): box(x+.28*side,z+i*2.9,y+.3+j*.44,.23,.26,.17,'ink')

def container(x,z,mat,level=0):
    box(x,z,level+1.27,5.94,2.38,2.54,mat,True)
    for s in [-1,1]:
        for j in range(23):
            box(x-2.75+j*.25,z+1.2*s,level+1.29,.11,.085,2.25,mat)
        for y in [.1,2.47]:
            box(x,z+1.2*s,level+y,6,.12,.14,'ink')
        for v in [-.91,-.23,.23,.91]:
            box(x+3*s,z+v,level+1.29,.068,.05,2.32,'silver')
        box(x,z+s*1.26,level+1.39,2.81,.045,.79,'ivory')
        label(x,z+s*1.3,level+1.39,'OP  /  07',.81,'navy',0 if s>0 else 2)
    for i in range(13): box(x-2.7+i*.45,z,level+2.56,.12,2.34,.045,mat)

def cover(x,z,w=2.8,h=1.18,y=0):
    box(x,z,y+h*.5,w,.84,h,'concrete',True)
    box(x,z,y+.14,w+.1,1.04,.28,'steel')
    box(x,z,y+h-.23,w+.025,.87,.3,'amber')
    for i in range(int(w/.52)):
        box(x-w/2+.26+.52*i,z,y+h-.23,.19,.89,.31,'ink',roll=-.39)
    for s in [-1,1]: box(x+.34*w*s,z,y+h,.25,.24,.06,'ink')

def ramp(x,z,run,width,rise,side):
    a = side*math.atan2(rise,run)
    length = math.hypot(rise,run)
    box(x+.1*sin(a),z,rise/2-.1*cos(a),length,width,.2,'steel',True,a)
    for s in [-1,1]:
        box(x,z+s*(width/2-.14),rise/2+.012,length,.17,.024,'amber',roll=a)
        for t in [-.47,-.23,0,.23,.47]:
            post(x+run*t,z+s*width/2,rise*(.5+t*side),1.03,.052,'ink')
        box(x,z+s*width/2,rise/2+1.03,length,.085,.085,'amber',roll=a)
    for i in range(24):
        t = (i-11.5)/24
        box(x+run*t,z,rise*(.5+t*side)+.014,.056,width-.6,.028,'silver',roll=a)

def ring(x,z,y,r,mat,thickness=.045,n=32):
    for i in range(n):
        def coord(j):
            return (x+r*cos(j*2*pi/n),z+r*sin(j*2*pi/n),y)
        tube(coord(i),coord(i+1),thickness,mat,6)

def tower(x,z,h):
    def leg(i,y):
        return (x+cos(i*pi/2+.785)*(1.55-y/h),z+sin(i*pi/2+.785)*(1.55-y/h),y)
    for i in range(4):
        for j in range(8):
            a,b = h*j/8,h*(j+1)/8
            m = 'red' if j%4<2 else 'ivory'
            tube(leg(i,a),leg(i,b),.098,m)
            tube(leg(i,a),leg(i+1,b),.045,m)
            tube(leg(i,b),leg(i+1,a),.045,m)
            tube(leg(i,a),leg(i+1,a),.07,m)
    post(x,z,h,3,.08,'ink')
    post(x,z,h+3,.24,.14,'lamp')
    for j in range(3): box(x+.62,z,h-.5-j*1.22,.29,.65,.95,'ivory')

def dish(x,z):
    post(x,z,2.5,.35,1.79,'ink',32)
    post(x,z,2.85,2.3,1.19,'ivory',24,.68)
    post(x,z,4.77,.52,.9,'red',24)
    post(x,z,5.27,1.85,.51,'steel')
    bounds(x,z,4.3,2.36,2.36,3.6)
    normal = Vector((-.39,-.7,.6)).normalized()
    u = normal.cross(Vector((0,0,1))).normalized()
    v = normal.cross(u)
    origin = point(x,z,6.82)
    def polar(i,r):
        angle = i*2*pi/48
        return origin + normal*(r*r*.084)+(u*cos(angle)+v*sin(angle))*r
    def xyz(p): return (p.x,-p.y,p.z)
    feed = origin+normal*3.1
    for i in range(48):
        for j in range(6):
            a,b = .02+j*.64,.66+j*.64
            mesh('ivory' if i%4 else 'silver',
                 [polar(i,a),polar(i,b),polar(i+1,b),polar(i+1,a)],[(0,1,2,3)])
            if i%3==0:
                tube(xyz(polar(i,a)),xyz(polar(i,b)),.036,'steel',6)
        tube(xyz(polar(i,3.86)),xyz(polar(i+1,3.86)),.082,'ivory')
        if i%12==0: tube(xyz(polar(i,3.51)),xyz(feed),.047,'ink')
    tube(xyz(feed),xyz(feed+normal*.45),.28,'red',18)
    tube(xyz(feed+normal*.45),xyz(feed+normal*.54),.33,'ink',18)

# Outer footprint and closed yards. High cheeks funnel traffic into three lanes.
box(0,0,-.23,75,60,.46,'deck',True)
for s in [-1,1]:
    box(0,29.8*s,2.2,75,.4,4.4,'concrete',True)
    box(37.3*s,0,2.2,.4,60,4.4,'concrete',True)
    for i in range(-12,13):
        box(i*3,29.65*s,2.3,.23,.45,4.6,'steel')
    for i in range(-9,10):
        box(37.16*s,i*3,2.3,.45,.25,4.6,'steel')
    for j in [-1,1]:
        block(34*s,18.5*j,6.4,22,6,'navy')
        block(27*s,24.8*j,7.6,9.5,4.9,'steel')
        block(25*s,8.55*j,4,10.6,5.9,'navy')
        block(15*s,8.55*j,9,6.3,5.2,'blue' if j<0 else 'red')
        block(5.72*s,8.15*j,5.64,6.1,4.3,'steel')
        # Offset blast baffles at each inner gate.
        cover(21.45*s,4.1*j,2.14)
    block(35.8*s,0,2.4,15,6.8,'red' if s>0 else 'blue')
    gate(34.54*s,0,0,-s,'COMMAND' if s>0 else 'CARGO 07')
    for j in [-1,1]: cover(30.6*s,j*6.28,3.8,1.27)
    box(26*s,0,1.27,.92,3.7,2.54,'concrete',True)
    for j in [-1,1]:
        box(26*s+.47*j,0,1.4,.04,3.52,.89,'red' if s==1 else 'blue')
        label(26*s+.51*j,0,1.39,'OUTPOST 7',.56,'ivory',j)
    for j in range(12):
        box(29*s,-14+2.5*j,.014,.11,1.15,.017,'paint')
    # Door lintels keep the gate legible at player height.
    box(25*s,0,4.28,3.8,6.6,1.31,'steel',True)
    for j in [-1,1]:
        label(25*s+1.92*j,0,4.28,'COMMAND POST' if s>0 else 'CARGO DEPOT',.76,'ivory',j)

zone = 'Central Hub'
container(-16.2,-3.13,'blue')
container(-14.9,3.51,'red')
cover(-9.6,-1.34,1.95,1.32)
for x,z in [(-3,1.46),(3,-1.46)]:
    box(x,z,1.08,3.68,2.1,2.16,'ink',True)
    box(x,z,1.18,3.57,2.19,1.65,'amber')
    for s in [-1,1]:
        box(x,z+s*1.116,1.2,1.51,.12,1.39,'steel')
        for i in range(9): box(x,z+s*1.19,.64+.14*i,1.3,.1,.058,'ink')
        for j in [-1,1]: box(x+j*1.52,z+s*1.1,1.25,.113,.136,1.81,'ink')
        box(x+s*1.85,z,1.05,.03,1.83,1.44,'blue')
        label(x+s*1.88,z,1.09,'G 0'+('1' if x<0 else '2'),.69,'ivory',s)
    hvac(x,z,2.16)
    box(x,z-1.58,.015,4.8,.09,.022,'amber')
    box(x,z+1.58,.015,4.8,.09,.022,'amber')
for j in [-1,1]:
    box(-8,j*4,2.72,.64,.62,5.44,'ink',True)
    box(-8,j*4,1.32,.68,.64,2.64,'amber')
    box(-8+j*.45,0,5.04,.12,8.3,1.36,'navy')
    label(-8+j*.53,0,5.05,'CENTRAL   /   GENERATORS',.69,'ivory',j)
box(-8,0,5.05,.9,8.35,1.48,'steel',True)
# Enclosed mid vent with a cross-connector on both ends.
for s in [-1,1]:
    box(15.9,2.1*s,1.74,7.4,.38,3.48,'concrete',True)
    for i in range(5):
        box(12.6+i*1.64,1.88*s,1.47,.14,.17,2.94,'steel')
    box(15.9,s*1.74,2.37,7.44,.086,.08,'lamp')
box(15.9,0,3.17,7.45,4.6,.52,'steel',True)
for i in range(9): box(12.55+i*.83,0,3.48,.106,4.53,.12,'silver')
for s in [-1,1]:
    label(15.9+s*3.75,0,3.15,'VENT  /  07',.52,'ivory',s)
cover(9.34,1.6,2.43,1.02)
cover(20.9,-1.39,1.78,1.17)

zone = 'Radar Alley'
block(-12.8,-26.66,20.4,5.68,5.24,'blue','NORTH   /   RADAR')
block(9.85,-27.82,25.1,3.72,6.1,'navy','OUTPOST  07')
container(-22.5,-20.11,'jade')
container(-12.21,-13.91,'blue')
cover(-16,-17.91,2.61,1.09)
# Sniper platform with access on its west end.
box(-9,-21.76,.89,6,3.65,1.78,'concrete',True)
ramp(-14.5,-21.76,5,3.6,1.78,1)
cover(-10.2,-20.31,2.52,.94,1.78)
box(-9,-22.09,4.65,6.5,3.91,.23,'navy',True)
for x in [-11.72,-6.28]:
    for z in [-23.25,-20.28]: box(x,z,3.21,.18,.18,2.84,'ink',True)
label(-9,-20.1,4.62,'N E S T',.34,'ivory')
box(5,-18.6,1.25,14,11.4,2.5,'concrete',True)
box(5,-18.6,2.37,14.16,11.51,.2,'silver')
for s in [-1,1]:
    ramp(5+s*10.5,-17,7,4.28,2.5,-s)
    box(5+s*6.46,-17,2.515,.14,4.2,.02,'amber')
    cover(2.96 if s<0 else 9.83,-13.42,1.64 if s<0 else 3.1,.98,2.5)
    box(5+6.84*s,-22.15,3.03,.23,4.1,1.06,'steel',True)
for z in [-14.56,-20.06]: box(5,z,2.51,8,.115,.018,'amber')
for x in [1,9]: box(x,-17.31,2.51,.115,5.5,.018,'amber')
label(5,-16,2.533,'A',4.2,'ivory',9)
box(5,-12.83,1.24,6,.2,1.98,'blue')
label(5,-12.71,1.24,'A    /    RADAR',1.11)
dish(5,-21.11)
tower(15.5,-27.3,15)
container(21,-21.64,'blue')
cover(19.89,-14.16)
# Southern approach climbs directly from the mid choke.
pitch = math.atan2(2.5,7.4)
rise_length = math.hypot(7.4,2.5)
def stair_strip(x,w,offset,mat):
    vertices = [point(x+i*w/2,z,top+offset+j) for j in [-.12,0]
                for i,z,top in [(-1,-5.5,0),(1,-5.5,0),(1,-12.9,2.5),(-1,-12.9,2.5)]]
    mesh(mat,vertices,[(0,1,5,4),(4,5,6,7),(1,2,6,5),(2,3,7,6),(3,0,4,7)])
stair_strip(0,3.84,0,'steel')
for s in [-1,1]:
    stair_strip(s*1.8,.16,.015,'amber')
    tube((s*1.93,-5.5,1),(s*1.93,-12.9,3.5),.05,'amber')
    for j in range(5): post(s*1.93,-5.5-1.85*j,.625*j,1,.05,'steel')
for j in range(23):
    box(0,-5.66-j*.3217,.056+j*.1087,3.29,.046,.03,'silver')
cover(4.8,-11.77,3.24)


zone = 'Fuel Depot'
block(-15.24,26.31,15.48,6.3,6.2,'red')
# Loading dock behind an open-sided steel shed.
box(-15.5,19.38,5.35,15,8.42,.35,'steel',True)
box(-15.5,15.15,4.93,15,.24,1.33,'red',True)
label(-15.5,15,4.98,'WAREHOUSE   B',1.28,'ivory',2)
for x in [-22.7,-17.88,-12.94,-8.31]:
    box(x,15.44,2.58,.36,.41,5.16,'steel',True)
    box(x,15.44,.96,.43,.5,1.91,'amber')
    box(x,19.46,5.57,.18,8.25,.15,'silver')
    box(x,19.46,5.11,.21,5.34,.09,'lamp')
    tube((x,15.4,3.19),(x,17.47,5.18),.128,'ink',6)
container(-18.91,21.42,'blue')
cover(-12.33,18,3.23)
cover(-21.73,13.78,2.76)
container(-26.3,16.98,'red')
# Walkable south loop, overhead transfer pipes, east retake path.
for x,w in [(2.75,12.5),(17.67,10.94)]:
    block(x,23.68,w,2.75,3.94,'navy')
block(18.06,27.34,10.3,4.48,4.7,'steel')
box(2.72,27.3,3.6,12.45,4.6,.42,'steel',True)
for s in [-1,1]:
    tube((-6,27+s*.91,3.05),(12.5,27+s*.91,3.05),.195,'red')
    box(2.72,27+s*.91,2.83,12.5,.12,.1,'lamp')
label(2.7,22.25,1.91,'SOUTH  /  FLANK',1.05,'ivory',2)
for x in [6.65,10.55]:
    z = 15.58
    bounds(x,z,3.06,3.37,3.37,6.12)
    post(x,z,0,.48,1.91,'steel',32)
    post(x,z,.48,5.72,1.76,'ivory',40)
    post(x,z,6.2,.61,1.78,'silver',40,.48)
    post(x,z,6.81,.19,.49,'ink',20)
    for y in [.74,1.94,3.67,5.99]: post(x,z,y,.092,1.8,'steel',40)
    post(x,z,3.96,1.2,1.775,'red',40)
    for side in [-1,1]:
        box(x+side*1.765,z,4.55,.124,1.66,1.12,'red')
        label(x+side*1.85,z,4.58,'B  /  0'+str(1 if x<8 else 2),.52,'ivory',side)
        box(x+side*1.766,z,2.86,.12,1.3,.64,'ink')
        label(x+side*1.84,z,2.86,'DIESEL',.37,'amber',side)
    for j in range(8):
        t = j*pi/4
        post(x+1.72*cos(t),z+1.72*sin(t),6.22,.97,.035,'ink',8)
    ring(x,z,7.16,1.72,'amber')
    for s in [-1,1]:
        box(x,z+s*1.77,4.53,1.26,.13,1.11,'red')
        label(x,z+s*1.852,4.53,'B',1.34,'ivory',0 if s>0 else 2)
    tube((x,17,1.1),(x,18.28,1.1),.19,'steel')
    post(x,18.28,0,1.1,.19,'steel')
    post(x,18.28,.72,.17,.28,'red')
for i in range(2):
    tube((10,14+i*.64,4.89),(17,14+i*.64,4.89),.21,'red')
    post(17,14+i*.64,0,4.89,.21,'red')
cover(16.99,14.73,3.19,1.35)
cover(20.83,18.04,3.41)
container(23.88,15.58,'jade')
cover(-1.62,14.48,3.83,1.11)
cover(3.64,20.64,3.03,1.36)
label(1.57,17.7,.026,'B',5,'ivory',9)
for z in [13.1,21.35]: box(2.22,z,.013,10,.18,.02,'amber')
for x in [-2.78,7.22]: box(x,17.22,.013,.18,8.25,.02,'amber')
for s in [-1,1]:
    for i in range(7):
        box(-5.95,14+i*1.25,.012,2.45,.48,.019,'paint')
    for i in range(23):
        box(i*2.48-27,12.27*s,.013,1.88,.12,.02,'amber')
    for x in [-15,15]:
        box(x,s*5.31,2.01,4.5,.21,1.41,'blue' if s<0 else 'red')
        label(x,s*5.18,2.01,'A   RADAR' if s<0 else 'B   FUEL',.9,'ivory',0 if s<0 else 2)
tower(-29,24.56,12)
for s in [-1,1]:
    for i in range(3):
        x = s*(12.25+1.15*i)
        post(x,9.2,5.28,.77,.45,'steel')
        post(x,9.2,6.05,2+i*.55,.33,'silver')
        post(x,9.2,7.49+i*.55,.28,.354,'red')
        post(x,9.2,8.05+i*.55,.2,.41,'ink')
    for i in range(3):
        x = s*(32+i*1.53)
        post(x,-24.3,6.15,2.22+i*1.31,.46,'steel')
        post(x,-24.3,8.37+i*1.31,.7,.49,'red')
    for x in [-28.5,28.5]:
        post(x,18.6*s,0,9.1,.117,'steel')
        box(x,18.6*s,9,2.8,.27,1.46,'ink')
        for i in range(4):
            for j in range(2):
                box(x-1+i*.67,18.6*s,8.68+j*.65,.54,.32,.54,'lamp')
for x in [-18,18]:
    for z in [-4.6,4.6]:
        for j in range(3):
            post(x+j*.68,z,0,1.05,.093,'amber')
            post(x+j*.68,z,.71,.115,.1,'ink')
# Continuous visual link across the retake alley.
for i in range(2):
    tube((14+i*.66,-7,4.35),(14+i*.66,7,4.35),.18,'silver')
    for j in range(-3,4):
        tube((14+i*.66,2*j-.075,4.35),(14+i*.66,2*j+.075,4.35),.226,'red')

# Vertical ladder, valve manifold and a smaller illuminated approach sign.
for x in [6.34,6.96]:
    post(x,17.65,.32,6.94,.041,'amber',8)
for j in range(18):
    tube((6.34,17.65,.46+.38*j),(6.96,17.65,.46+.38*j),.032,'ink',8)
for j in range(3):
    tube((6.65,18.23,.4+j*.19),(10.55,18.23,.4+j*.19),.072,'steel')
    tube((7.34+j*1.2,18.23,.4+j*.19),(7.34+j*1.2,18.58,.4+j*.19),.103,'red')
bounds(8.6,18.15,.48,4.2,.96,.32)
for j in range(2):
    x = -1.19+j*1.4
    post(x,-23.85,2.5,3.22,.095,'ink')
box(-.49,-23.85,4.92,2.75,.17,1.57,'blue')
label(-.49,-23.74,4.92,'A  /  07',1.08)
box(-.49,-23.85,5.76,2.82,.28,.094,'lamp')
for j in range(3):
    post(7.17+j*.68,-23.51,2.5,2.38,.25,'silver')
    post(7.17+j*.68,-23.51,4.42,.33,.265,'red')
bounds(7.85,-23.51,3.69,1.94,.54,2.38)

# Project planar metre-scaled UVs onto the concrete and tarmac faces.
for name,(vertices,faces,slots) in parts.items():
    data = bpy.data.meshes.new(name)
    data.from_pydata(vertices,[],faces)
    data.update()
    obj = bpy.data.objects.new(name,data)
    scene.collection.objects.link(obj)
    names = sorted(set(slots))
    for key in names: data.materials.append(materials[key])
    # Atlas-independent UVs repeat at 4 metres per tile. Keep the authored
    # global scale at the boundaries of adjacent districts.
    uv = data.uv_layers.new()
    for poly,key in zip(data.polygons,slots):
        poly.material_index = names.index(key)
        if poly.area>0:
            n = poly.normal
            drop = max(range(3), key=lambda i:abs(n[i]))
            for idx in poly.loop_indices:
                p = data.vertices[data.loops[idx].vertex_index].co
                uv.data[idx].uv = (p[(drop+1)%3]/4,p[(drop+2)%3]/4)


    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.triangulate(bm,faces=[f for f in bm.faces if len(f.verts)>4])
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.calc_area()<1.e-12],context='FACES_ONLY')
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
    bm.to_mesh(data)
    bm.free()
    data.update()
    # District pivots are at the centre of each footprint on its base plane.
    corners = [Vector(c) for c in obj.bound_box]
    pivot = sum(corners,Vector()) / 8.
    pivot.z = min(c.z for c in corners)
    for vertex in data.vertices:
        vertex.co -= pivot
    obj.location = pivot
    data.update()
    # Moving to district space can collapse tiny triangles at single precision.
    bm = bmesh.new()
    bm.from_mesh(data)
    bmesh.ops.delete(bm,geom=[f for f in bm.faces if f.calc_area()<1.e-10],context='FACES_ONLY')
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
    bm.to_mesh(data)
    bm.free()
    data.update()

bpy.ops.file.pack_all()
bpy.ops.export_scene.gltf(filepath=str(dest/'outpost.glb'),export_format='GLB',
                          export_apply=True,export_cameras=False,export_lights=False)
with (dest/'outpost_layout.gd').open('w') as f:
    f.write('extends RefCounted\n## Generated by tools/outpost.py. Position, size, rotation around Z.\nconst BOXES = [\n')
    for row in colliders: f.write('    '+str(row)+',\n')
    f.write(']\n')
camera = bpy.data.objects.new('Scout',bpy.data.cameras.new('Lens'))
scene.collection.objects.link(camera)
scene.camera = camera
for label_name,eye,focus,lens in [
    ('plan',(0,12,92),(0,0,0),40),
    ('radar',(-6.8,-12.24,5.91),(4.5,-19.1,5.12),26),
    ('fuel',(-2.16,22.04,4.14),(7.81,15.57,3.4),24)]:
    camera.location = point(*eye)
    camera.rotation_euler = (point(*focus)-camera.location).to_track_quat('-Z','Y').to_euler()
    camera.data.lens = lens
    scene.render.resolution_x = scene.render.resolution_y = 512
    scene.render.filepath = str(dest/(label_name+'.png'))
    if label_name=='radar':
        bpy.ops.wm.save_as_mainfile(filepath=str(dest/'Outpost7.blend'),compress=True)
    bpy.ops.render.render(write_still=True)

# Wide lobby still in the same lighting as the review.
camera.location = point(-14,12,29)
camera.rotation_euler = (point(3,-9,2.3)-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.lens = 26
scene.render.resolution_x,scene.render.resolution_y = 1024,576
scene.cycles.samples = 10
scene.render.filepath = str(dest/'outpost.png')
bpy.ops.render.render(write_still=True)
