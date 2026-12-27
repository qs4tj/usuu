"""Run under WASD's Blender worker. Keep the catalog meshes, UVs and materials.
This only selects ready-made pieces, aligns their existing origins and exports GLB.
"""
import bpy
from pathlib import Path
from mathutils import Vector
import os
source=Path(os.environ['POLY_ROOT'])
output=Path(os.environ['STOCK_OUTPUT'])
exports={
'modular_factory_facade':{
 'bay':['wall_window_centered_large_01','window_centered_large_01'],
 'tall':['wall_window_tall_large_01','window_tall_large_01'],
 'solid':['wall_standard_standard_01'],
 'lintel':['cornice02_standard_standard_01'],
 'gate':['wall_door_garage_centered_01','door_garage_centered_01']},
'old_military_crate':{'fieldcase':['_a']},
'wooden_military_crate':{'chest':[]},
'old_military_compressor':{'compressor':[]},
'propane_tank':{'tank':[]},
'modular_chainlink_fence':{'wire':['modular_chainlink_fence_double']},
'concrete_road_barrier':{'barrier':[]},
'industrial_pastic_container':{'stow':[]},
'rollershutter_door':{'shutter':[]},
}
for pack,subsets in exports.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    path=next((source/pack).glob('*.gltf'))
    bpy.ops.import_scene.gltf(filepath=str(path))
    models=[o for o in bpy.context.scene.objects if o.type=='MESH']
    for name,entries in subsets.items():
        selected=[o for o in models if not entries or o.name in entries or (entries==['_a'] and o.name.endswith('_a'))]
        if not selected:raise RuntimeError((pack,name))
        bpy.ops.object.select_all(action='DESELECT')
        for o in selected:o.select_set(True)
        bounds=[o.matrix_world@Vector(v) for o in selected for v in o.bound_box]
        lo=Vector([min(p[j] for p in bounds) for j in range(3)])
        hi=Vector([max(p[j] for p in bounds) for j in range(3)])
        anchor=Vector(((lo.x+hi.x)*.5,(lo.y+hi.y)*.5,lo.z))
        keep={o:o.matrix_world.copy() for o in selected}
        for o in selected:
            if o.parent not in selected:o.matrix_world.translation-=anchor
        bpy.context.view_layer.update()
        print("PACK",name,len(selected),[round(x,3) for x in hi-lo],flush=True)
        assert 'FINISHED' in bpy.ops.export_scene.gltf(filepath=str(output/(name+'.glb')),export_format='GLB',use_selection=True,export_animations=False)
        for o,m in keep.items():o.matrix_world=m
        bpy.context.view_layer.update()
