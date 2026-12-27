"""Batch runner for WASD's make-human driver. All characters have full outfits."""
import os, json, subprocess
from pathlib import Path

worker=Path(os.environ["WASD_MODEL_LIBRARY"])/"wasd_blender_worker.py"
driver=worker.with_name("wasd_make_human.py")
root=Path(os.environ["HUMAN_OUTPUT"]).resolve()
shared=dict(engine="godot",cc0=True,quality="game",capture=False)
profiles={
 "ranger":dict(preset="mechanic",age=34,seed=101,outfit="work",hair="short02"),
 "scout":dict(preset="runner",age=29,seed=132,hair="ponytail01",outfit=["female_casualsuit02","shoes05"]),
 "marksman":dict(preset="detective",age=47,seed=167,hair="short01",hair_color="gray",outfit=["male_casualsuit06","shoes04"]),
 "breacher":dict(preset="mechanic",age=38,seed=194,ethnicity="african",hair="afro01",build={"muscle":.83,"weight":.69},outfit="work"),
 "ravager":dict(preset="mechanic",age=42,seed=805,hair=False,ethnicity="caucasian",outfit=["male_casualsuit04","shoes03"],build={"weight":.33,"muscle":.76}),
 "stalker":dict(preset="detective",age=31,seed=854,hair="short04",ethnicity="african",outfit=["male_casualsuit02","shoes02"],build={"weight":.29,"height":.66}),
 "siren":dict(preset="director",age=39,seed=878,hair="bob01",outfit="casual",hair_color="white"),
 "bulwark":dict(preset="mentor",age=58,seed=890,hair=False,build={"weight":.84,"muscle":.9},outfit="formal")
}
for name,recipe in profiles.items():
    if name in ["ranger","scout","marksman","breacher"]:
        clothes=recipe["outfit"]
        if clothes=="work":clothes=["male_worksuit01","shoes02"]
        recipe["outfit"]=clothes+["mrgreaterthan_m1_helmet"]
        recipe["hair"]=False
    else:
        recipe["skin"]="sohh_female_zombie_skin" if name=="siren" else "naim_abbassi_zombie_skin"
    dest=root/name
    dest.mkdir(parents=True,exist_ok=True)
    file=dest/(name+".glb")
    if not file.is_file():
        subprocess.run(["blender","--background","--factory-startup","--threads","3","--python-exit-code","1","--python",str(worker),"--",str(file),json.dumps(dict(shared,**recipe))],env={**os.environ,"WASD_BLENDER_SCRIPT":str(driver)},check=True)
    report=json.loads((dest/'report.json').read_text())
    assert report['bones']>=50 and report['expressions']>=15 and report['bytes']==file.stat().st_size
    print("MPFB",name,report['triangles'],report['bytes'],flush=True)
