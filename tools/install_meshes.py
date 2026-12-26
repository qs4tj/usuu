"""After model_pass.py, install repaired prop meshes while retaining source textures.
Run in a backed-up project root with the output directory as the sole argument.
"""
from pathlib import Path
import csv, json, struct, sys
folder=Path(sys.argv[1])
with (folder/'inventory.csv').open() as f:
    rows=list(csv.DictReader(f))
for row in rows:
    path=Path(row['path'])
    if row['status']!='fixed' or path.suffix!='.gltf':
        continue
    asset=json.loads(path.read_text())
    packed=(folder/'exports'/path.with_suffix('.glb')).read_bytes()
    magic,version,total,n,chunk=struct.unpack_from('<4sIIII',packed)
    assert magic==b'glTF' and version==2 and total==len(packed)
    model=json.loads(packed[20:20+n])
    binary=packed[28+n:]
    assert len(model["nodes"])==len(asset["nodes"])
    assert [m["name"] for m in model["materials"]]==[m["name"] for m in asset["materials"]]
    assert len(asset["buffers"])==1
    # Drop only embedded image bytes. Reuse the checked-in external ARM,
    # OpenGL normal and base images with the original sampler and alpha modes.
    remap={}
    data=bytearray()
    views=[]
    for acc in model["accessors"]:
        i=acc["bufferView"]
        if i not in remap:
            view=model["bufferViews"][i].copy()
            begin=view.get("byteOffset",0)
            data.extend(bytes(-len(data)%4))
            view["byteOffset"]=len(data)
            data.extend(binary[begin:begin+view["byteLength"]])
            remap[i]=len(views)
            views.append(view)
        acc["bufferView"]=remap[i]
    for key in ["scenes","scene","nodes","meshes","accessors"]:
        asset[key]=model[key]
    asset["asset"]=model["asset"]
    asset["bufferViews"]=views
    asset["buffers"][0]["byteLength"]=len(data)
    target=path.with_suffix(".bin")
    assert asset["buffers"][0]["uri"]==target.name
    target.write_bytes(data)
    path.write_text(json.dumps(asset,indent=2)+"\n")
    print(path,len(data))
