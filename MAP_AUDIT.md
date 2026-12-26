# Soldiers vs Zombies 1.2 | Art and arena review

This pass starts at Git commit `96d1a23`. The inventory counts files, including the Outpost working file and its runtime export separately. See [per-file triangle and UV report](tools/blender/inventory.csv), [Blender renders](tools/blender/outpost), [Relay prop studies](tools/blender/props) and [game captures and renderer log](tools/blender/arena).

## Geometry and materials

| Location | Term | Severity | Finding and action |
|---|---|---|---|
| Outpost 7 | Degenerates, critical n-gons | High | Triangulated 1,508 source n-gons. Removed zero-area triangles before export and checked again after pivot translation. The 142,382 triangle GLB reimports cleanly. Layout matches the old collision table byte for byte. |
| Radar | UV density and normals | Medium | Used 4 m per repeating tile on dominant-axis projections. The UV grid stays consistent on the floor and wall. The dish is double-sided with a single skin. The reverse remains readable in the neutral sky test. |
| Radar and Fuel | Figure-ground separation | Medium | Kept the light dish, blue corrugated A panels, orange tank bands and yellow ramp edges. Neutral sky, clay and wire passes show silhouettes independently of markings. Dark undersides and thin railings remain harder to read at distance. |
| Outpost materials | Dynamic PBR | Medium | Principled sRGB albedo or flat tint, non-color roughness and tangent normals, scalar metallic, lamp strength 1.3. No directional lighting in albedo. The source GL normal maps already use +Y. Invert green exactly once for a future DirectX −Y source. |
| Relay | AO and UVs | Medium | Restored red-channel AO at 0.7 on 24 materials with verified ARM images. Left other maps alone. Installed corrected buffers for the cabinet, pipes, compressor, transceiver and wall clock while retaining texture references. |
| Legacy OBJ parts | Seams and pivots | Medium | Exported 36 parts under [parts](tools/blender/parts) for reuse. Kept original OBJ assembly origins and source files. These are offline alternatives to the active rig. |
| Personnel, gloves, field kit | Deformation | High | Preserved weights, color masks, socket pivots and armatures. Inspected without a destructive round trip. |

58 files comprise 36 OBJ, 17 glTF, 4 GLB and 1 Blend. No FBX was present. 25 fixed, 2 regenerated, 28 checked, 3 preserved, 0 failed. The 53 staged static GLBs round-tripped through Blender. The game uses the original glTF containers with corrected geometry for Relay and a new GLB for Outpost. All 209 output meshes have UV layers. The final scan counted zero collapsed UV faces, zero degenerate faces, zero inconsistent manifold edges, zero edges with more than two adjacent faces and zero n-gons above four vertices. Open boundaries include garment edges, sheets, hard splits and UV seams. These are reported separately. No watertightness or global UV overlap claim is made.

## Four-map sample

Godot 4.7.2, local 8v8, frozen gameplay, one 800×450 view. Route estimates follow the existing AStar grid from first spawn via the nearest traversable lane waypoint to the opposing start at 5.7 m/s. A route can use a connector. Rotation goes between outer lane waypoints. These are estimates without sprint, acceleration or fights.

| Map | North / middle / south (s) | Rotate (s) | Longest sampled line (m) | Cover points | Nav polygons | One-way / sampled pairs | Low-cover flags |
|---|---|---|---|---|---|---|---|
| Snow Village | 12.6 / 10.8 / 15.0 | 5.8 | 56.6 | 30 | 533 | 0 / 3,570 | 13 |
| Urban District | 13.0 / 11.2 / 14.2 | 5.9 | 56.6 | 36 | 465 | 0 / 3,240 | 66 |
| Relay Rooftop | 13.3 / 10.9 / 12.1 | 5.2 | 56.0 | 68 | 517 | 0 / 6,903 | 296 |
| Outpost 7 | 15.5 / 20.6 / 18.7 | 6.1 | 48.0 | 42 | 573 | 0 / 3,403 | 20 |

| Location | Term | Severity | Finding and action |
|---|---|---|---|
| All starts | Spawn protection and clipping | High | Moved exposed primary and reserve slots in Snow, Urban and Relay. Zero opposing spawn pairs with direct eye-height LOS. All 16 player capsules clear per map. Respawn protection remains 1.35 s or until firing. |
| Relay partitions | One-way angles | High | Matched divider collision to end trim. Four asymmetric grazing rays in the first run now agree in both directions. |
| Relay office and deck | Head glitches / off-angles | Medium | A flag means clear eyes with a blocked ray 36 cm lower in either direction. Many pairs can cross one desk or barrier. These flags need human playtesting before further cover edits. They do not establish an exploit. |
| All lanes | Hard and soft cover | Medium | Solid structures use collision. Tree crowns and decorative pieces stay visual. The playable trees use trunk colliders. Transparent dividers still stop shots. |
| North and south | Flanks, elevation, objectives | Medium | Checked paths from both ends to Radar A and Fuel B including retake approaches. Character tests climb three 2.5 m approaches and the 1.78 m nest. A/B are landmarks in team deathmatch. Bunker play remains on Snow and Urban. |
| Middle | Chokepoints and rotations | Medium | Outpost's center waypoint produces the longest detour in this sample. Preserve the vent and alternate approaches. Review timings with players before moving generators. |
| All arenas | Navigation | High | NavigationRegion3D bakes from box collision arrays at 0.25 m cells, radius 0.5 m, height 2 m, 0.25 m climb and 36° slope. Refresh on bunker opening. Bots retain their AStar routes and tactical cover logic. |
| All arenas | Peeker's advantage | Open | Local play has no network latency compensation to profile. Reciprocal geometry rays test only line of sight. |
| All arenas | Lighting and culling | Medium | Inset occluders only on opaque walls, per-viewport culling. Retained solo high Forward+ SDFGI. Mobile and Compatibility use sky, ambient and direct light. No baked lightmaps for the runtime-built maps. |

## Rendering cost

These are 12-frame samples on Mesa llvmpipe software OpenGL after five warm-up frames per setting. They are neither a frame-rate target nor a device benchmark. Relay remains the largest draw-call risk.

| Spawn | Occluders | Calls off → on | FPS off → on | Primitives on |
|---|---|---|---|---|
| Snow | 17 | 472 → 427 | 5.0 → 5.2 | 476,502 |
| Urban | 18 | 399 → 334 | 4.3 → 4.6 | 665,858 |
| Relay | 21 | 1,694 → 1,241 | 3.5 → 4.5 | 718,463 |
| Outpost | 30 | 323 → 323 | 6.5 → 8.5 | 326,150 |

## Terrain and reproduction

Snow Village uses Terrain3D 1.1.0 with four 64×64 regions, 1 m spacing, mesh size 32 and three clipmap levels anchored to the map for split screen. Gameplay stays flat inside ±34 m by ±24 m. Smooth banks rise outside the walls. One existing floor shape handles physics. Manual two-layer splat weights mix snow and forest soil. Slope projection, macro variation, limited detiling and packed normal/roughness maps are enabled. Perimeter pine MultiMeshes use 24 m sectors and switch to reduced geometry at 44 m, ending at 88 m. The three hard-surface arenas use their authored geometry. A missing native library falls back to the original flat snow mesh.

[Terrain3D release](https://github.com/TokisanGames/Terrain3D/releases/tag/v1.1.0-stable) · [MIT license](licenses/Terrain3D.txt). Upstream ZIP SHA-256 `51b78bc758f5759cbc8eaaab14e5cf4e8661717e265fdd760f5abf945f15b243`. Included runtime libraries cover x64 Linux and Windows, macOS and iOS. The terrain editor UI is optional.

Run from a backed-up checkout with Blender 4.3.2 and Godot 4.7.2. Use a fresh sibling folder to preserve older passes. The installer only updates glTFs flagged as fixed by the current scan. Compare the generated layout and review images before copying a rebuilt Outpost over shipped art.

```sh
mkdir -p ../review
python3 tools/relay_pbr.py
bash tools/terrain_maps.sh
blender -b -t 2 --python-exit-code 1 -P tools/outpost.py -- ../review/yard
cmp ../review/yard/outpost_layout.gd src/world/outpost_layout.gd
blender -b -t 2 --python-exit-code 1 -P tools/model_pass.py -- ../review --export
python3 tools/install_meshes.py ../review
blender -b -t 2 --python-exit-code 1 -P tools/surface_review.py -- ../review/surfaces
blender -b -t 2 --python-exit-code 1 -P tools/prop_review.py -- ../review/props
godot --headless --editor --import
godot --headless --fixed-fps 60 --script tools/map_audit.gd
godot --headless --fixed-fps 60 --script tools/outpost_test.gd
godot --audio-driver Dummy --disable-vsync --resolution 800x450 --script tools/map_audit.gd -- "$PWD/../review"
```
