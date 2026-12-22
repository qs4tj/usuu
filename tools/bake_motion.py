"""blender -b Sentinel.blend -P tools/bake_motion.py -- path/to/take.json
Bake the in-engine skeleton trace at 20 Hz into an editable studio scene.
"""
import bpy
from pathlib import Path
import sys, json
from mathutils import Quaternion, Vector

source = Path(sys.argv[sys.argv.index('--')+1]).resolve()
samples = json.loads(source.read_text())
scene = bpy.context.scene
scene.render.fps = 20
scene.frame_start = 1
scene.frame_end = len(samples)
scene.cycles.samples = 32
scene.render.resolution_x = scene.render.resolution_y = 512
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = 'PNG'
scene.cycles.use_denoising = False
cast = ['Falcon','Fang','Spark']

def key(obj, prop, value, f):
    if prop == 'rotation_quaternion' and obj.rotation_quaternion.dot(value)<0:
        value.negate()
    setattr(obj,prop,value)
    obj.keyframe_insert(data_path=prop, frame=f)

def show(obj, visible, f):
    for child in [obj]+list(obj.children_recursive):
        for prop in ['hide_viewport','hide_render']:
            key(child,prop,not visible,f)

# Park the unused roster off the stage so the high camera cannot see them.
for ob in list(scene.objects):
    if ob.type=='ARMATURE' and ob.name not in cast:
        for child in [ob]+list(ob.children_recursive):
            child.hide_render=child.hide_viewport=True

for index,name in enumerate(cast):
    actor = bpy.data.objects[name]
    actor.rotation_mode = 'QUATERNION'
    bases = {bone.name:bone.bone.matrix_local.to_quaternion() for bone in actor.pose.bones}
    gun = next((ob for ob in actor.children if ob.parent_bone=='Wrist_R'), None)
    if gun:
        gun.parent_type='OBJECT'
        gun.matrix_parent_inverse.identity()
        gun.rotation_mode='QUATERNION'
        clip=next(ob for ob in gun.children if ob.name.startswith("Clip"))
    last = None
    for n,entry in enumerate(samples):
        f=n+1
        pos,rotation,bones,bob,gun_pos,gun_rot,weapon_visible,mag = entry[index]
        visible = index==0 or (index==1 and 36<=n<64) or (index==2 and 140<=n<190)
        if visible!=last:
            show(actor,visible,f)
            last = visible
        if not visible: continue
        key(actor,'location',Vector(pos),f)
        key(actor,'rotation_quaternion',Quaternion(rotation),f)
        for joint, q in bones.items():
            bone=actor.pose.bones[joint]
            axis=bases[joint]
            key(bone,'rotation_quaternion',axis.inverted()@Quaternion(q)@axis,f)
        key(actor.pose.bones['Lumbar'],'location',bases['Lumbar'].inverted()@Vector((0,0,bob)),f)
        if gun:
            key(gun,'location',Vector(gun_pos),f)
            key(gun,'rotation_quaternion',Quaternion(gun_rot),f)
            key(clip,'location',Vector(mag),f)
            show(gun,weapon_visible,f)

camera=scene.camera
camera.rotation_mode='QUATERNION'
for n,loc,target,width in [(1,(2.88,4.9,1.87),(0,0,.93),2.28),
                             (36,(-2.48,4.9,1.68),(0,0,.91),2.33),
                             (37,(-2.29,4.9,1.58),(0,0,.91),2.78),
                             (64,(2.84,4.9,1.7),(0,0,.91),2.78),
                             (65,(5.28,2.8,1.19),(0,0,.92),2.41),
                             (73,(5.28,2.8,.88),(0,.28,.55),1.75),
                             (81,(5.28,2.8,1.19),(0,0,.92),2.41),
                             (140,(2.29,4.9,1.68),(0,0,.91),2.28),
                             (141,(-4.86,2.18,3.26),(0,.42,.8),2.6),
                             (166,(-4.76,2.32,3.11),(0,.42,.63),2.08),
                             (190,(-4.86,2.18,3.26),(0,.42,.8),2.6),
                             (191,(1.8,4.9,1.4),(0,0,.93),2.34),
                             (245,(3.82,4.8,1.29),(0,0,.92),2.34)]:
    loc=Vector(target).lerp(Vector(loc),.72)
    direction=Vector(target)-Vector(loc)
    key(camera,'location',Vector(loc),n)
    key(camera,'rotation_quaternion',direction.to_track_quat('-Z','Y'),n)
    key(camera.data,'lens',34*direction.length/width,n)
for f,title in [(1,"Ready"),(9,"Walk"),(37,"Sprint"),(53,"Rush"),(65,"Slide"),(85,"Crouch"),
                (97,"Vault"),(108,"Fire"),(111,"Reload"),(141,"Down"),(153,"Revive"),(181,"Stand"),(224,"Aim")]:
    scene.timeline_markers.new(title,frame=f)
scene.frame_set(26)
scene.render.filepath="//Animation-"
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(source.parent/'Stride.blend'),compress=True)
camera.animation_data_clear()
camera.data.animation_data_clear()
for f,label,position,width in [(26,'walk',(3.05,2.,1.46),2.2),(48,'run',(-1.46,3.55,1.52),2.83),(14,'rear',(-1.95,-3.26,1.33),2.2)]:
    scene.frame_set(f)
    camera.location=Vector(position)
    direction=Vector((0,0,.94))-camera.location
    camera.rotation_quaternion=direction.to_track_quat('-Z','Y')
    camera.data.lens=34*direction.length/width
    scene.render.filepath=str(source.parent/(label+'.png'))
    bpy.ops.render.render(write_still=True)

