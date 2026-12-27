"""Offline completeness and consistency check before each Xcode build."""
import hashlib
import json
from pathlib import Path

root = Path(__file__).resolve().parents[1]
entries = json.loads((root / 'source/catalog.json').read_text())
def verify(condition, context):
    if not condition:
        raise SystemExit('Asset check failed for ' + str(context))

paths = {item['path'] for item in entries}
found = {file.relative_to(root).as_posix() for category in ('art', 'addons')
         for file in (root / category).rglob('*.glb')}
verify(paths == found and len(paths) == len(entries), sorted(paths ^ found))
for item in entries:
    path = root / item['path']
    verify(path.stat().st_size == item['bytes'], path)
    verify(hashlib.sha256(path.read_bytes()).hexdigest() == item['sha256'], path)
    verify(Path(str(path) + '.import').is_file(), str(path) + '.import')
roster = [item for item in entries if item['path'].startswith('art/people/')]
verify(len(roster) == 8 and all(i['bones'] == 55 for i in roster), 'MakeHuman roster')
clips = sum(item['clips'] for item in entries)
verify(clips == 89, 'animation libraries')
music = root / 'media/soundtrack.ogg'
verify(hashlib.sha256(music.read_bytes()).hexdigest() ==
       'dba3f18966a3f679328d9e3b5f245aa5ad80436f8922fd6ea7ca11f83c22a778', music)
print(f'Checked {len(paths)} GLBs, {len(roster)} MPFB rigs, {clips} animation clips and original score')
