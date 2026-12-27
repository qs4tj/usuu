# Soldiers vs Zombies · AFTERLIGHT

A new Godot 4.7.2 FPS project on the **wasd-rebuild** branch. The previous edition remains on **main**. Only the original soundtrack, setting and visual identity carry forward. The original interface typeface is Rajdhani. Post-fall squads follow Dr. Sami's research to a contested reactor.

## Run
Import project.godot in Godot 4.7.2. The GLBs and all runtime assets are checked in. No model generator or network connection is needed to play.

- Select **DEPLOY** to play. Change rows with the D-pad or arrows. Use left and right to edit values. X or Enter confirms. Triangle or Tab selects which local player to configure. Tap either half of a row on touchscreens.
- The four survivors and four infected use two articulated body rigs with class-specific weapons, attachments, attributes and abilities. Choose the faction by cycling the operator. Local play supports 1–4 views, filling the remaining team seats with bots. Team size ranges from 1 to 8 per side and expands to fit your party. Use a controller per additional player. When connected controllers cover the whole party the first one also controls player one.
- **Breach** ends on a squad wipe or a two-stage reactor interaction. Hold Square, E, F or USE inside the ring to breach, then arm the core as a survivor or disable it as infected. **Team Deathmatch** awards victory at 20 eliminations. **Control** requires 45 uncontested seconds in the ring. All modes have a four minute limit.
- Each sector contains three luminous research records. Collection and XP persist locally. The separate app identifier starts a new save.
- Change operator with Options / Escape. During the countdown it applies immediately. In play it applies on redeployment. Breach has rescues but no respawn.

|Action|Controller|Keyboard / mouse|
|---|---|---|
|Move / look|Sticks|WASD / mouse|
|Sprint, crouch or slide, jump|L3, Circle, X|Shift, C or Ctrl, Space|
|Fire, aim|R2, L2|Left, right click|
|Reload, interact or revive|Square|R, E or F|
|Switch weapon, ability|Triangle, L1 or R1|Q, G|
|Pause|Options|Escape|

## Build and verification
- Authoring uses WASD Engine's Python library in Blender, not its agent GUI. See tools/foundry.py for part hierarchies, authored stride animation, class loadouts and viewmodels. tools/sectors.py generates the environment kit. game/sector.gd composes the layouts. The build checkout is external and pinned. No WASD plugin is required by the runtime.
- Unpack source/Foundry.tar.gz to edit the 17 Blender scenes directly. Alternatively, with Blender 4.3.2, Git, Python 3, NumPy, SciPy, Pillow and Godot 4.7.2 available, run bash tools/rebuild.sh to regenerate the art, check the scripts with WASD and run the test suite. This overwrites generated source assets. Use a clean checkout.
- Run godot --headless --editor --import then godot --headless --fixed-fps 60 --script tests/verify.gd. tests/agents.gd runs autonomous matches. Set STILLS to a writable directory and run godot --fixed-fps 60 --script tests/frames.gd on a display for the visual checks.
- The Actions job generates Xcode files, archives arm64, unpacks the actual unsigned IPA, checks the executable and bundle ID, then exercises the enclosed game pack with the matching desktop runtime. It publishes a prerelease and checksum. Manual provisioning and signing are required on iOS. The simulator and a physical phone are not part of this test.
- This edition is a local-play rebuild with original stylized models. No online server, platform trophies, imported cutscenes, recorded dialogue or store signing are included. See licenses/Credits.txt.
