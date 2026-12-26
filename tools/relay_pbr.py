"""Run from project root before model_pass. Restore packed ARM texture red as AO."""
from pathlib import Path
import json, re

count=0
for path in sorted(Path("art/relay").glob("*/*.gltf")):
    asset=json.loads(path.read_text())
    for material in asset["materials"]:
        mr=material["pbrMetallicRoughness"].get("metallicRoughnessTexture")
        if not mr:
            continue
        uri=asset["images"][asset["textures"][mr["index"]]["source"]]["uri"]
        if re.search(r"_arm_\d+k\.",uri,re.I):
            material["occlusionTexture"]={**mr,"strength":0.7}
            count+=1
    new=json.dumps(asset,indent=2,ensure_ascii=False)
    if json.loads(path.read_text())!=asset:
        path.write_text(new+"\n")
print("Verified ARM channels on",count,"materials")
