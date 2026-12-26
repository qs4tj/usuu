"""Blender 4.3: blender -b -t 2 -P tools/model_pass.py -- ../pipeline [--export]
Run from the project root. Regenerate Outpost with tools/outpost.py first.
Inputs stay immutable. The output folder contains a CSV and staged GLBs.
"""
import argparse
import csv
from pathlib import Path
import sys
import traceback
import bpy
import bmesh
from mathutils import Vector

parser = argparse.ArgumentParser()
parser.add_argument('directory', type=Path)
parser.add_argument('--export', action='store_true')
args = parser.parse_args(sys.argv[sys.argv.index('--')+1:])
root = args.directory.resolve()
root.mkdir(exist_ok=True, parents=True)
exts = {'.fbx', '.gltf', '.glb', '.obj', '.blend'}
sources = sorted(p for base in ('art','tools/blender') for p in Path(base).rglob('*') if p.suffix.lower() in exts and "parts" not in p.parts)


def load_model(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    filename = str(path.resolve())
    if path.suffix == '.blend':
        bpy.ops.wm.open_mainfile(filepath=filename, load_ui=False, use_scripts=False)
    elif path.suffix == '.obj':
        bpy.ops.wm.obj_import(filepath=filename, forward_axis='NEGATIVE_Z', up_axis='Y')
    elif path.suffix == '.fbx':
        bpy.ops.import_scene.fbx(filepath=filename, use_anim=False)
    else:
        bpy.ops.import_scene.gltf(filepath=filename, merge_vertices=False)
    return [o for o in bpy.context.scene.objects if o.type == 'MESH']


def inspect(objects):
    metrics = dict(tris=0, uv_meshes=0, meshes=len(objects), uv_zero=0, boundaries=0,
                   multi_face_edges=0, winding=0, degenerate=0, ngons=0)
    for obj in objects:
        bm = bmesh.new()
        bm.from_mesh(obj.data)
        uv = bm.loops.layers.uv.active
        metrics['uv_meshes'] += int(uv is not None)
        for f in bm.faces:
            metrics['tris'] += len(f.verts)-2
            metrics['ngons'] += int(len(f.verts)>4)
            metrics['degenerate'] += int(f.calc_area() < 1.e-12)
            if uv:
                a = f.loops[0][uv].uv
                area = sum((loop[uv].uv-a).cross(loop.link_loop_next[uv].uv-a) for loop in f.loops)
                metrics['uv_zero'] += int(abs(area)<1.e-12)
        for edge in bm.edges:
            metrics['boundaries'] += int(edge.is_boundary)
            metrics['multi_face_edges'] += int(len(edge.link_faces)>2)
            metrics['winding'] += int(edge.is_manifold and not edge.is_contiguous)
        bm.free()
    return metrics


def repair(obj, standalone):
    data = obj.data
    if data.users > 1:
        obj.data = data.copy()
        data = obj.data
    bm = bmesh.new()
    bm.from_mesh(data)
    if standalone:
        bm.transform(obj.matrix_world)
        obj.matrix_world.identity()
        # Each OBJ is a part of a compound asset. Keep the shared assembly origin.
    # Welding across authored split normals, deform groups or color layers can
    # destroy hard edges, animation weights and the field-kit material masks.
    before = len(bm.verts)
    if not data.has_custom_normals and not data.color_attributes:
        bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=1.e-7)
    merged = before-len(bm.verts)
    bad = [f for f in bm.faces if f.calc_area()<1.e-12]
    if bad:
        bmesh.ops.delete(bm, geom=bad, context='FACES_ONLY')
    loose = [e for e in bm.edges if not e.link_faces]
    if loose:
        bmesh.ops.delete(bm, geom=loose, context='EDGES')
    if standalone:
        # Split over-subscribed edges without closing fabric and socket openings.
        extra = [e for e in bm.edges if len(e.link_faces)>2]
        if extra:
            bmesh.ops.split_edges(bm, edges=extra)
    if standalone or any(e.is_manifold and not e.is_contiguous for e in bm.edges):
        bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.normal_update()
    ngons = [f for f in bm.faces if len(f.verts)>4]
    if ngons:
        bmesh.ops.triangulate(bm, faces=ngons)
    uv = bm.loops.layers.uv.verify()
    for f in bm.faces:
        a = f.loops[0][uv].uv.copy()
        area = sum((l[uv].uv-a).cross(l.link_loop_next[uv].uv-a) for l in f.loops)
        if abs(area)>1.e-8 and f.calc_area()>1.e-8:
            continue
        if len(f.loops)==3 and f.calc_area()<1.e-7:
            # A submillimetre sliver can round to a line in a GLB UV stream.
            for loop,coord in zip(f.loops,((0,0),(.001,0),(0,.001))):
                loop[uv].uv=coord
            continue
        axis = max(range(3), key=lambda k:abs(f.normal[k]))
        for loop in f.loops:
            p = loop.vert.co
            if f.calc_area()<1.e-7:
                p=(p-f.verts[0].co)*100
            loop[uv].uv = (p[(axis+1)%3]*.25,p[(axis+2)%3]*.25)
    bm.to_mesh(data)
    bm.free()
    data.update()
    if not data.materials:
        mat = bpy.data.materials.new('Coated steel' if 'arsenal' in str(path) else 'Field cloth')
        mat.use_nodes = True
        shader = mat.node_tree.nodes.get('Principled BSDF')
        shader.inputs['Base Color'].default_value=(.15,.18,.19,1.)
        shader.inputs['Metallic'].default_value=.6 if 'arsenal' in str(path) else 0.
        shader.inputs['Roughness'].default_value=.63
        data.materials.append(mat)
    return merged


def process(path):
    objects = load_model(path)
    if not objects:
        raise ValueError('No mesh')
    before = inspect(objects)
    row = dict(path=path.as_posix(), **before, welded=0, status='inspected')
    if args.export:
        if path.stem.lower() in ('outpost','outpost7'):
            row['status']='generator'
        elif any(o.find_armature() or o.data.shape_keys or o.data.color_attributes for o in objects):
            row['status']='preserved'
        else:
            # Keep authored local pivots on multipart objects. Bake a single
            # unparented prop's transform around its base, keeping world bounds.
            if len(objects)==1 and not objects[0].parent and path.suffix!='.obj':
                obj=objects[0]
                corners=[obj.matrix_world @ Vector(p) for p in obj.bound_box]
                pivot=sum(corners,Vector())/8
                pivot.z=min(p.z for p in corners)
                obj.data.transform(obj.matrix_world)
                obj.matrix_world.identity()
                for v in obj.data.vertices:
                    v.co-=pivot
                obj.location=pivot
            row['welded']=sum(repair(obj,path.suffix=='.obj') for obj in objects)
            target=root/'exports'/path.with_suffix('.glb')
            target.parent.mkdir(exist_ok=True, parents=True)
            result=bpy.ops.export_scene.gltf(filepath=str(target), export_format='GLB',
                export_image_format='AUTO',export_animations=False,export_cameras=False,export_lights=False)
            if 'FINISHED' not in result:
                raise ValueError('Export failed')
            after=inspect(load_model(target))
            if after['tris']<before['tris']*.96 or after['uv_meshes']!=after['meshes']:
                raise ValueError(f"Reimport lost faces or UVs: {after}")
            row['status']='fixed' if row['welded'] or any(before[key]>after[key] for key in ('uv_zero','winding','degenerate','ngons','multi_face_edges')) or before['uv_meshes']<after['uv_meshes'] else 'checked'
            return row,after
    return row,before


rows=[]
for path in sources:
    try:
        record,final=process(path)
        rows.append({**record, **{'final_'+k:v for k,v in final.items()}})
    except Exception as error:
        traceback.print_exc()
        rows.append(dict(path=str(path),status='failed',error=str(error)))
with (root/'inventory.csv').open('w') as file:
    writer=csv.DictWriter(file,lineterminator='\n',fieldnames=list(dict.fromkeys(k for row in rows for k in row)))
    writer.writeheader()
    writer.writerows(rows)
print('Scanned',len(rows),'failed',sum(r['status']=='failed' for r in rows))
if any(r['status']=='failed' for r in rows):
    raise RuntimeError('Inspect inventory.csv and Blender log')
