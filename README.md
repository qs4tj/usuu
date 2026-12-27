# Soldiers vs Zombies · AFTERLIGHT

A new Godot 4.7.2 FPS project on the **wasd-rebuild** branch. The previous edition remains on **main**. Only the original soundtrack, setting and visual identity carry forward. The original interface typeface is Rajdhani. Post-fall squads follow Dr. Sami's research to a contested reactor.

## Run
Import project.godot in Godot 4.7.2. The GLBs and all runtime assets are checked in. No model generator or network connection is needed to play.

- Select **DEPLOY** to play. Change rows with the D-pad or arrows. Use left and right to edit values. X or Enter confirms. Triangle or Tab selects which local player to configure. Tap either half of a row on touchscreens.
- The four survivors and four infected use eight MakeHuman characters retargeted to one humanoid bone convention. The four survivors share two visible weapons with different class tuning. The infected use melee attacks and distinct abilities. Choose the faction by cycling the operator. Local play supports 1–4 views, filling the remaining team seats with bots. Team size ranges from 1 to 8 per side and expands to fit your party. Use a controller per additional player. When connected controllers cover the whole party the first one also controls player one.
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

- See [the asset pipeline](source/PIPELINE.md), [model inventory](source/catalog.json), [in-engine captures](source/previews/) and [credits](licenses/Credits.txt). The checked-in GLB files are ready for import.
- Run `godot --headless --editor --import`, then `godot --headless --fixed-fps 60 --script tests/verify.gd`. Run autonomous matches with `godot --headless --fixed-fps 60 --script tests/agents.gd`. Set STILLS to an existing writable folder and run `godot --fixed-fps 60 --script tests/frames.gd` on a display to capture gameplay.
- The Actions job generates Xcode files, archives arm64, unpacks the unsigned IPA, checks the executable and bundle ID, then exercises the enclosed game pack with the matching desktop runtime. It publishes a prerelease and checksum. Manual provisioning and signing are required for iOS. Testing on a phone is a separate step.
- This is a local-play rebuild. Online services, platform trophies, prior cutscenes and recorded dialogue are outside this edition. The stylized weapon models are the Kenney FPS catalog pair. The selectable classes refer to gameplay stats.
