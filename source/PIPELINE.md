# Afterlight asset pipeline

The game opens directly in Godot 4.7.2. This is an authoring record for replacing or auditing the checked-in art. Work in an empty staging directory for generation. The game does not need the authoring tools on the player's device.

## Tools used

- [WASD Engine, revision 23d8039](https://github.com/WASDEngine/WASD-Engine/tree/23d80391600e65627f4f7eb6123853cdbc3cb7b9). The headless drivers in packages/gamedev run as external tools. Blender 4.3.2, Node 24 and Godot 4.7.2 were used.
- [Asset and license list](../licenses/Credits.txt). Three CC0 MakeHuman packs provide the outfits, helmet and infection textures. The character generator is WASD make-human with MPFB 2.0.18. The MPFB source tag was used in place of the Blender extensions download. Portrait capture is disabled.
- The WASD catalog supplied both Kenney starter kits, Quaternius Universal Animation Library 1 and 2 and the Poly Haven asset selection. The game uses the two stock FPS blasters. Vehicle, tree and tent assets are from the racing kit. The facades, fences, containers and machinery are from Poly Haven. The stock directory includes spare parts.

## Character export

Point WASD_MODEL_LIBRARY at packages/gamedev/blender/py. Set WASD_ADDON_STORE to the MPFB installation containing mpfb and the WASD add-on catalog. Install the WASD mpfb setup module and its portraits helpers from packages/bundle/web-app/wasdengine/addons/mpfb. For Blender 4.3 enable material.use_nodes immediately after material creation in the portraits expressions helper. Set the mpfb catalog entry's module to mpfb, kind to extension, assets to the extracted CC0 root and setup to that setup.py. Use the system assets and add just clothes/mrgreaterthan_m1_helmet from hats02 and skins/naim_abbassi_zombie_skin and skins/sohh_female_zombie_skin from skins03.

```sh
export HUMAN_OUTPUT="$STAGE/people"
python3 tools/people.py
```

The script invokes wasd_blender_worker.py with wasd_make_human.py. It records eight distinct seeds and adult profiles, then verifies the export reports. Use an empty HUMAN_OUTPUT after profile changes. Copy the eight resulting GLBs into art/people, keeping the checked-in Godot import files for the humanoid bone maps. The files are uncompressed GLBs. Reimport in Godot and check all 55 mapped bones. Runtime animation tracks use the humanoid names in game/performer.gd. The first-person copy filters the original triangles by arm joint weights. It shares the character's clothing, fingers and animations. No substitute arm models are needed.

## Environment, equipment and animation

Keep the stock Kenney GLBs and both relative Textures folders together. Preserve both UAL import presets, retarget script and bone maps under addons. The two libraries contain 89 animation clips in total. The gameplay state logic uses a subset of them.

For the Poly Haven glTF downloads the WASD file-tree parser and download planner were used in a standalone Node staging environment. The files were checked against the provider's MD5 values. Keep each glTF with its adjacent buffers and images under POLY_ROOT/<asset-id>. Set STOCK_OUTPUT to a writable directory. Run the stock selector via WASD's worker.

```sh
mkdir -p "$STOCK_OUTPUT"
WASD_BLENDER_SCRIPT="$PWD/tools/catalog_export.py" blender --background --factory-startup --python-exit-code 1 --python "$WASD_MODEL_LIBRARY/wasd_blender_worker.py"
```

The selector exports existing objects with centered ground pivots. Copy the GLBs to art/stock. The Godot map code places kit parts and provides movement collision, bot routing and objective logic. To audit, set WASD_ASSET_TOOLS to the prepared WASD game-assets/src module directory, then run the inventory with Node 24. The resulting catalog records the file hashes, skin joint counts, source mesh counts and animation counts.

```sh
node --experimental-transform-types tools/inventory.mjs .
python3 tools/check_assets.py
godot --headless --editor --import
godot --headless --fixed-fps 60 --script tests/verify.gd
```

The archive workflow uses the committed GLBs directly. It checks the catalog, imports the game, tests local modes, archives the iOS target and rechecks the actual packed game data. The screenshots under source/previews come from the desktop Godot renderer and are excluded from the IPA.
