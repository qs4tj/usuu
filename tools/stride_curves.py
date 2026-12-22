"""Blender 4.3. Run with -b -P tools/stride_curves.py -- path/to/output.
Original contact curves in fractions of one stride. X is forward reach in
metres, Y is sole clearance, Z is pitch in radians. No imported mocap data.
"""
from pathlib import Path
import sys
import bpy

out = Path(sys.argv[sys.argv.index('--')+1]).resolve()
out.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.frame_start, scene.frame_end = 1, 60
# Stance is close to linear. Toe-off precedes knee drive and the heel settles
# slightly ahead of the ball. Side steps keep a wider base and less elevation.
clips = {
    'WALK': [(0,.316,0,.14),(6,.208,0,0),(17,.007,0,0),(28,-.21,0,-.02),
        (33,-.303,.016,-.22),(38,-.349,.081,-.56),(43,-.201,.129,-.55),
        (49,.077,.093,-.19),(55,.297,.055,.09),(58,.332,.024,.17),(60,.316,0,.14)],
    'RUN': [(0,.413,.008,.04),(5,.213,0,0),(10,-.004,0,0),(17,-.285,.007,-.21),
        (21,-.428,.043,-.48),(27,-.538,.233,-.94),(32,-.467,.342,-1.14),
        (39,-.114,.32,-.82),(46,.194,.234,-.43),(53,.407,.136,-.1),
        (57,.469,.062,.033),(60,.413,.008,.04)],
    'BACK': [(0,.30,.006,-.18),(5,.214,0,0),(17,0,0,0),(31,-.256,0,.07),
        (36,-.304,.053,.19),(43,-.18,.115,.14),(50,.067,.089,-.087),
        (56,.265,.041,-.205),(60,.30,.006,-.18)],
    'SIDE': [(0,.239,0,0),(10,.092,0,0),(19,-.026,0,0),(34,-.232,0,0),
        (39,-.244,.044,-.04),(46,-.05,.094,-.07),(53,.161,.059,0),(60,.239,0,0)]
}
lines = ['extends RefCounted','# Sampled from editable Blender sole trajectories by tools/stride_curves.py.']
for label,keys in clips.items():
    obj=bpy.data.objects.new(label,None)
    scene.collection.objects.link(obj)
    obj.empty_display_type='ARROWS'
    obj.empty_display_size=.1
    for frame,x,y,z in keys:
        obj.location=(x,y,z)
        obj.keyframe_insert(data_path='location',frame=frame+1)
    curves=obj.animation_data.action.fcurves
    for curve in curves:
        for point in curve.keyframe_points:
            point.handle_left_type=point.handle_right_type='AUTO_CLAMPED'
    lines.append('const '+label+' = [')
    for f in range(60):
        xyz=[fc.evaluate(f+1) for fc in curves]
        lines.append('    Vector3(%.5f,%.5f,%.5f),'%tuple(xyz))
    lines.append(']')
lines.append("""
static func sample(clip,phase:float) -> Vector3:
	var t = fposmod(phase,1.)*60.
	var i = floori(t)
	return clip[i%60].lerp(clip[(i+1)%60],t-i)
""")
(out/'stride_data.gd').write_text('\n'.join(lines))
bpy.ops.wm.save_as_mainfile(filepath=str(out/'SoleCurves.blend'))

