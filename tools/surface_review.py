"""Cycles diagnostics from project root. blender -b -t 2 -P tools/surface_review.py -- ../review"""
from pathlib import Path
import bpy, sys
folder=Path(sys.argv[sys.argv.index("--")+1]).resolve()
folder.mkdir(parents=True,exist_ok=True)
bpy.ops.wm.open_mainfile(filepath=str(Path("tools/blender/outpost/Outpost7.blend").resolve()),use_scripts=False)
scene=bpy.context.scene
scene.cycles.samples=16
scene.cycles.max_bounces=3
scene.render.resolution_x=scene.render.resolution_y=512
for obj in scene.objects:
    if obj.type=='LIGHT':
        obj.hide_render=True
world=scene.world.node_tree
sky=world.nodes.new('ShaderNodeTexEnvironment')
sky.image=bpy.data.images.load(str(Path("art/field/kloofendal_48d_partly_cloudy_puresky.hdr").resolve()))
background=world.nodes.get('Background')
world.links.new(sky.outputs[0],background.inputs[0])
background.inputs[1].default_value=.65

def still(name,override=None):
    scene.view_layers[0].material_override=override
    scene.render.filepath=str(folder/(name+'.png'))
    bpy.ops.render.render(write_still=True)

still('sky')
mat=bpy.data.materials.new('Grey card')
mat.use_nodes=True
nodes=mat.node_tree.nodes
link=mat.node_tree.links.new
base=nodes.get('Principled BSDF')
base.inputs['Base Color'].default_value=(.46,.46,.46,1.)
base.inputs['Roughness'].default_value=.78
still('clay',mat)
grid=nodes.new('ShaderNodeTexImage')
grid.image=bpy.data.images.new('Grid',512,512)
grid.image.generated_type='COLOR_GRID'
link(grid.outputs[0],base.inputs[0])
still('uv',mat)
wire=nodes.new("ShaderNodeWireframe")
wire.use_pixel_size=True
wire.inputs[0].default_value=.75
ramp=nodes.new("ShaderNodeValToRGB")
ramp.color_ramp.elements[0].color=(.68,.79,.94,1)
ramp.color_ramp.elements[1].color=(.005,.014,.028,1)
light=nodes.new("ShaderNodeEmission")
link(wire.outputs[0],ramp.inputs[0])
link(ramp.outputs[0],light.inputs[0])
link(light.outputs[0],nodes.get("Material Output").inputs[0])
scene.cycles.samples=5
still('wire',mat)
