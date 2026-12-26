"""Blender 4.3. Compare installed, repaired Relay props under the same HDRI.
Run from the game root with -- followed by an empty review directory.
Only the inspection scene normalizes sizes. The game retains source dimensions.
"""
import bpy, sys, math
from pathlib import Path
from mathutils import Vector
folder=Path(sys.argv[sys.argv.index("--")+1]).resolve()
folder.mkdir(exist_ok=True,parents=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
scene.render.engine="CYCLES"
scene.render.resolution_x=scene.render.resolution_y=512
scene.render.resolution_percentage=100
scene.cycles.samples=10
scene.cycles.max_bounces=3
scene.cycles.use_denoising=False
scene.world=bpy.data.worlds.new('Sky')
scene.world.use_nodes=True
w=scene.world.node_tree
sky=w.nodes.new('ShaderNodeTexEnvironment')
sky.image=bpy.data.images.load(str(Path("art/field/kloofendal_48d_partly_cloudy_puresky.hdr").resolve()))
w.links.new(sky.outputs[0],w.nodes.get("Background").inputs[0])
w.nodes.get("Background").inputs[1].default_value=.58
for key,x,y in [('drawer_cabinet',-1.4,1.0),('old_military_compressor',.91,1.05),
                ('wall_clock',-1.65,-1.15),('vintage_radio_transceiver',0,-1.15),
                ('modular_industrial_pipes_01',1.66,-1.15)]:
    previous=set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(Path('art/relay',key,key+'.gltf').resolve()))
    objects=set(scene.objects)-previous
    coords=[obj.matrix_world@Vector(c) for obj in objects if obj.type=='MESH' for c in obj.bound_box]
    lo,hi=[Vector(op(v[k] for v in coords) for k in range(3)) for op in [min,max]]
    group=bpy.data.objects.new(key,None)
    scene.collection.objects.link(group)
    for obj in objects:
        if obj.parent is None: obj.parent=group
    factor=(1.88 if y>0 else 1.39)/max(hi-lo)
    group.scale=Vector((factor,)*3)
    group.location=Vector((x,y,.005))-Vector(((lo.x+hi.x)/2,(lo.y+hi.y)/2,lo.z))*factor
bpy.ops.mesh.primitive_plane_add(size=200)
floor=bpy.context.object
mat=bpy.data.materials.new('Matte')
mat.diffuse_color=(.17,.21,.23,1)
floor.data.materials.append(mat)
bpy.ops.object.camera_add()
scene.camera=cam=bpy.context.object
cam.data.type='ORTHO'
cam.data.ortho_scale=6.1
for suffix,p in [('front',(1,-9,6)),('side',(8,-6,6)),('back',(-5,9,7))]:
    cam.location=Vector(p)
    cam.rotation_euler=(Vector((0,0,.59))-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath=str(folder/(suffix+'.png'))
    bpy.ops.render.render(write_still=True)
