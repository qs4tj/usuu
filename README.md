# Soldiers vs Zombies | Outbreak

A Godot 4 local shooter prototype for one to four human players. The opening leads to Multiplayer, Zombies, Settings and Trophies. All menus are in English.

## Sunny and night matches

Choose **Multiplayer → Local → Time of Day** or **Zombies → Arena → Time of Day**. Left and Right switch between Sunny and Night. The saved choice applies to the entire party. In the multiplayer lobby, highlight Arena to inspect the current map at the selected time. Move off Arena to bring back the operator.

Daytime uses the measured sun direction from the two Poly Haven panoramas. Night uses a directional moon, a star and nebula field, and local light from fixtures. The moon uses the NASA SVS CGI Moon Kit color map credited in [Assets](licenses/Assets.txt). The original star and gas density data can be regenerated with `python3 tools/celestial_field.py` using NumPy, SciPy and Pillow.

To reproduce the captures, import with Godot 4.7.2, create a new output directory and run `godot --resolution 1280x720 --audio-driver Dummy --script tools/sky_stills.gd -- /absolute/output/directory`. Use a test profile since the script changes graphics and time settings. Review the eight sunny and night stills before copying them to `art/previews/sky`. Add `menu only` or `gameplay` after the output directory for UI and split-screen captures. Run `godot --headless --fixed-fps 60 --script tools/skylight_test.gd` to verify menu focus, persistence, the packaged textures, the moon and sun, and shared lighting.

## Multiplayer

Select Multiplayer, then Local. Online is a locked preview with no network services. Choose one to four players, set each team's size up to eight, then use Left or Right on each player row to select a squad and operator. Bots fill unused positions on each team. For example, four players in an 8 vs 8 match receive twelve bots. A squad cannot be made smaller than its human roster. Set two opposing players and 1 vs 1 for a private duel with no bots.

Frost and Ember compete on Operation: Outpost 7, Relay Rooftop, Snow Village or Urban District. Outpost 7 is the default local multiplayer arena. See the [art and map audit](MAP_AUDIT.md) for tools, renders, native terrain libraries and tests. The first squad to 40 eliminations wins. The higher score wins after six minutes, with a draw on equal scores. Players respawn after 2.8 seconds. Protection lasts up to 1.35 seconds and ends when firing. Radar shows teammates, gunfire and enemies detected by Recon. Friendly fire is disabled. This mode has no bunker, tapes, revives or faction trophies. Use Zombies for the original 4 vs 4 game.

Relay Rooftop has three office exits per side, two outer service paths and a crossfire lane around the radio mast. src/world/relay.gd authors the geometry, collision and cover points. src/systems/deathmatch.gd owns seat allocation, bot decisions, respawns, team score and the clock. See licenses/Assets.txt for the 17 prop sources, four new surface sets, five legacy weapon files and four movement clips.

## Run

Use Godot 4.7.2 Standard. Extract the source archive and import project.godot in the Godot Project Manager. Wait for the first import, then press F5. The live scene is assembled at runtime.

For a desktop data pack built using the export command below, use the same Godot version.

```sh
godot --main-pack Soldiers-vs-Zombies-Outbreak.pck
```

The pack requires the desktop version of Godot. The media generators are optional and Python is unnecessary for gameplay.

## Opening

Two seconds of black fade into the 39-second user-supplied film over 0.8 seconds. Its separate PCM audio plays alongside the silent video. A timer based on the audio length also advances to the menu if the decoder misses its end signal. Press Cross (the X face button), Enter, Space, X or Escape to skip, or click the on-screen prompt. Both routes fade through black and the menu becomes interactive after the reveal. The title menu has no Quit row. On desktop use the system window controls to close the game. The video contains archival imagery, flickering/static and text embedded in the supplied clip. It has not been cleared for publication. See licenses/Assets.txt.

## Trophies and recordings

See [TROPHIES.md](TROPHIES.md) for all 14 local trophies and the publisher handoff. Walk up to the glowing tapes from either team and replay them in Main Menu → Trophies. Progress is shared on this device and saved immediately in user://trophies.cfg.

## Local play

Select Zombies, then Solo Game, or press Triangle for Local Split Screen. Select two, three or four seats and choose a distinct operator for each. The first four operators are soldiers and the last four are infected. Select Start Match when every row has a device. Connect controllers before the match starts. Restart after a controller changes.

With enough connected pads the game assigns them in Godot device order. Otherwise it assigns the first keyboard seat, then any pads, then a second keyboard seat. Two players can share a keyboard, with possible key rollover limits. Three or four players require at least one or two pads respectively on desktop. The party list shows the bindings. The third view in a three-player match is centered on the second row.

| Action | PlayStation layout | Keyboard 1 | Keyboard 2 |
|---|---|---|---|
| Move | Left stick | WASD | Arrow keys |
| Look | Right stick | Mouse | IJKL |
| Sprint while moving | Press L3 | Shift | U |
| Fast sprint while moving forward | Double-click L3 | Double-tap Shift | Double-tap U |
| Previous or next operator | D-pad left or right | Z or X | [ or ] |
| Attack | R2 | Left mouse | H |
| Aim | L2 | Right mouse | N |
| Reload | Tap Square | R | Tap Enter |
| Switch weapon | Triangle | F | O |
| Interact | Hold Square | E | Enter |
| Ability | L1 | Q | P |
| Jump or vault low cover | Cross | Space | Y |
| Crouch or slide from a sprint | Circle | Ctrl | M |
| Revive a nearby teammate | Hold Square | Hold E | Hold Enter |
| Skip a match cinematic | Hold Options | Hold Escape | Hold Escape |
| Pause | Options | Escape | Escape |

Use the D-pad, left stick, arrows or mouse in menus. Cross selects, Circle returns, Square opens the daily challenge and Triangle opens the party menu. On desktop Enter selects, Escape returns, C opens the challenge and Tab opens the party menu. Settings are stored in user://profile.cfg along with the local daily headshot count.

The objective is at Shelter 09. Hold Interact for 0.34 seconds near the door to start the timing test. Release and tap when the white cursor crosses the amber region. Complete three stages. The progress bar is drawn only while the timing test is active. Hold Interact for three seconds on the core after the door opens. Soldiers trigger a strike and infected disable the core. Eliminating all opponents also wins.

## Operator panel and transitions

Highlight Operator and change it with Left or Right. The upper-right panel identifies the selected soldier or zombie, their primary weapon or melee attack and playstyle. In Local Party, move between player rows to inspect each seat.

The loading bar uses a timer. It takes 2.55 seconds to deploy or restart, and 1.75 seconds to return to the lobby. Actual scene creation can add time on slower devices. The match simulation waits for the transition. Four pixel-art illustrations cover the attacking sides in Snow Village and Urban District. A mixed party sees the two sides of its arena together. The return screen uses the departing players' roles.

## Match presentation and controls

After loading, the camera sweeps over the arena and cuts to each player. Color returns over the five-second countdown. Combat, the round clock and bots wait for the countdown to finish. Cycle operators within your faction. A selection made during deployment takes effect immediately. In combat, each seat queues its own choice. Cycle back to the current operator to cancel. A queued choice applies on respawn in Team Deathmatch or on revival in Zombies. If no revival is possible, Play Again uses the selected operator. The change keeps your team and match statistics.

Fast sprint lasts up to 2.4 seconds. Double-tap within 0.36 seconds while moving forward. The recovery indicator clears 5.4 seconds after activation. Aiming, firing, losing forward movement or starting an interaction interrupts the burst. The movement system ties footfalls, arm sway, stance and camera motion to the player's stride. Under Settings → Controller, Aim Assist defaults to 60%. Lower it to 0% to disable it. For controllers, a moving stick slows near a visible opponent and aiming down sights adds a small correction. Shooting still uses the normal collision ray.

During revival the rescuer kneels and stows their weapon. The patient sees their teammate and progress, then rises. Releasing Interact, taking a hit or breaking line of sight can interrupt the rescue.

At match end, play freezes, the image loses color and fades to black. Final Kill plays the last combat elimination before the results. The replay captures up to 1.65 seconds of movement and joint transforms in memory. It uses separate visual models, an animated impact and a new camera. It never simulates another damaging shot. A round with no combat eliminations proceeds to results after the fade.

## Strike sequence

When a soldier completes the three-second core interaction, all players share a single 13.6-second cinematic. Living soldiers run through the entrance and the vault seals. The camera follows a living infected character's gaze, then cuts above the falling bomb. Damage is resolved at impact, 9.25 seconds into the movie. A short bright flash, shock front and rolling cloud follow. Camera Shake in Settings also controls the impact shake. Hold Options or Esc for 0.75 seconds to skip to the same result. A zombie holding the core instead activates Overrun, a 7.8-second sequence. The panel goes offline, the living infected rush in, and each remaining soldier falls to an assigned attacker. The sequence can be skipped using the same hold.

The sequence stages surviving actors on marked paths in the current arena. It uses the active character models and real shelter gate. The sequence is scripted and never respawns defeated units. The last close-up favors a surviving human-controlled zombie when available.

## Equipment and combat

Cross on Operator in Zombies opens the 3D armory. With a soldier selected, Triangle, Tab or the inspection prompt cycles through the primary weapon, secondary weapon and full operator. The reference-inspired black uniform and sand equipment are Falcon's Issue outfit and Steel finish. In Multiplayer, choose the player row to view the new character holding the selected rifle. Use the Rotate row to turn the model. Uniform and Weapon Finish changes are saved immediately and shared across local seats for that operator. Equip returns to the lobby. A zombie selection changes the color scheme and the lobby pose. The green vision filter and melee HUD are isolated per seat.

| Soldier | Primary | Secondary | Ability |
|---|---|---|---|
| Falcon | AR-41 | P-12 pistol | Focus |
| Bastion | K-12 | R-6 heavy revolver | Bulwark |
| Spark | VX-9 | MP-20 machine pistol | First aid |
| Ghost | M-77 | S-9 suppressed pistol | Recon |

Fang rushes in a straight line. Crag trades speed for armor. Wailer staggers visible opponents up to 11 m away. Wraith vanishes, moves faster and gains bonus melee damage on a successful ambush. Recon can reveal Wraith to bots. Strength, reload, cadence and spread are tuned independently. Travel, handling and poses use procedural animation with an analytic two-bone grip. The meshes, equipment and accessories are original sculpted and assembled game models. Production character scans, mocap and a fully skinned wardrobe are still outstanding.

A fallen teammate remains revivable for 12 seconds if their team still has a living member. Hold Interact within 2.35 m with line of sight for 2.35 seconds or 1.4 seconds as Spark. A teammate can be revived once. A revive restores 45 percent health and grants 1.1 seconds of protection. The last active teammate falling ends the match. Bots share sightings for two seconds, assign rescuers, seek cover, use attack routes and flank. Their navigation uses a ground grid. Advanced traversal of elevated routes is designed for human players.

## Arenas and rewards

Cross on Arena shows actual engine captures for both authored layouts. The north lane leads to the bunker, mid to the crossing, and the south route to the tower or market. The two lodges or triage buildings have four linked entrances each. Approach the lookout ramp from the north in the village. City ramps on the outer edges of the triage stations lead to their roofs. Background buildings remain scenery. Snow drifts with gusts and a pool of 80 footprints records recent movement.

The Zombies scoreboard ranks all eight actors by damage, eliminations, revives and objective points. The local profile receives Player 1 XP and completed-match bonuses. All local seats contribute to Dead Center. Second Wind and The Hunt use Player 1 revives and infected eliminations. Rewards are claimed automatically on round completion. Every 300 XP adds one level. Levels 2 through 4 add a finish and uniform each. Two choices are available at level 1. Progress is local to user://profile.cfg.

## Display, audio and input

- Settings includes Performance and Quality, FOV, volume, sensitivity, camera shake, subtitles, radio and music levels, high contrast reticle, HUD size, reduced strike flash, deadzone, ADS speed and rumble. Reduced flash affects the strike. The opening is supplied video and can be skipped.
- The Compatibility renderer uses ACES, distance fog, HDR skies, material maps, moving lights and shadows. Split screens reduce 3D scale and shadow cost. Optional Forward+ with a Vulkan-capable GPU enables SDFGI and volumetric fog on Quality in solo and menu depth of field.
- Gameplay uses the supplied music loop, two cuts of the supplied growl and nine Dutch speech clips, paired with English subtitles. These are parts of a historical broadcast. Short system calls use synthesized English speech. The voice clips are shared, with no voice cloning.
- Standard gamepad rumble uses Godot Input. Optional experimental desktop resistance needs one player, one compatible DualSense, Python and a separate user-installed pydualsense 0.7.5 with working HID support. Enable Adaptive Bridge and run `python3 tools/dualsense.py` from the source project. An optional path argument accepts the full location of user://triggers.txt. The companion reads only local weapon and aim state. It releases resistance on stale data or normal shutdown with Ctrl+C. Disable the bridge if the device driver conflicts with rumble. No hardware verification was possible.
- This is a desktop Godot project. Native PlayStation export, console UI integration, certification, rating, DualSense hardware testing and 60 FPS verification require an authorized platform build and target devices. The software OpenGL test environment cannot establish target performance.

## Code and art integration

| Path | Purpose |
|---|---|
| scenes/ui/Opening.tscn | First-launch film, Cross prompt, black transition |
| src/systems | Mobility, squad behavior, controller feedback, local career |
| scenes/cinematics/Overrun.tscn | Alternate infected ending |
| main.tscn and src/game.gd | WorldEnvironment, scene lifecycle, existing combat sandbox, local player seats |
| scenes/ui/MainMenu.tscn and src/ui/main_menu.gd | Menu screens, controls, settings and daily challenge |
| scenes/ui/Deployment.tscn and src/ui/deployment.gd | Faction and map art, seat list, snow, embers and timed progress |
| scenes/cinematics/Strike.tscn and src/cinematics/strike.gd | AnimationPlayer timeline and six camera shots |
| src/cinematics/strike_props.gd | Console press, mechanical doors, falling prop and smoke |
| src/cinematics/fireball.gd and plume.gdshader | Expanding shockwave, displaced cloud meshes and sparks |
| scenes/ui/HUD.tscn and src/ui/hud.gd | Per-view interface and CrackedSkull TextureRect |
| src/combat/hitbox.gd | Distinct head_hitbox and body_hitbox Area3D nodes bound per unit |
| src/combat/damage_system.gd | Damage, headshot_triggered(attacker, victim, fatal) and elimination signals |
| src/players/local_view.gd | Per-seat controls, layer filtering, camera and viewmodel |
| src/players/first_person_arms.gd | Grip constraints, moving magazine, charging handle and wrist alignment |
| src/players/aim_assist.gd | Controller target visibility, friction and ADS assistance |
| src/cinematics/round_director.gd and final_kill.gd | Deployment, countdown, freeze, fade and replay |
| src/players/player_anim_controller.gd | State transitions, spring motion, ADS and FOV effects |
| src/world/standoff.gd | Menu camera, lighting, environment and characters |
| src/audio/audio_manager.gd | AudioManager autoload with UI, ambience and spatial sound routing |

The headshot multiplier is exported on DamageSystem in main.tscn and defaults to 2.5. On an actual headshot the shooter gets a 65 ms local simulation hold, micro shake and a skull tween. Other players keep moving. Replace the texture on HUD/CrackedSkull to change the art.

The four soldiers and four infected use the 42-bone skeleton and weighted meshes in `art/taskforce/personnel.glb`. The firearm assemblies and first-person parts are in `art/taskforce/fieldkit.glb`. Godot applies the active skin, camouflage and cloth and metal maps in `src/rig.gd` and `src/players/fieldkit.gdshader`. The Blender studio uses procedural materials and separate lighting.

To rebuild from the project root, run `blender -b -t 2 --python-exit-code 1 -P tools/sentinel.py -- ../Sentinel` with Blender 4.3.2, NumPy and SciPy in Blender's Python. Keep `tools/surface.py` and `tools/cranial.npz` beside the script. The output includes Sentinel.blend, three studio images and two GLBs. Copy both GLBs to `art/taskforce/` and let Godot reimport. Normal play needs only the shipped assets. Use Pose Mode on an individual armature to adjust the studio poses. Enable viewport overlays to see bones. The hidden First person parts collection contains the standalone viewmodel pieces in their local coordinates. The right wrist holds the primary socket and the right thigh carries the backup. In Godot the weapon drives the arm targets through the existing grip solver.

The existing character adapter also accepts a skinned replacement. Use scenes/units/Character.tscn to assign an optional imported GLB or glTF PackedScene. Use meter units and a forward direction of -Z. Assign grip_bone and head_bone to the imported Skeleton3D's actual bone names and calibrate the two offsets. The adapter uses BoneAttachment3D and searches for an AnimationPlayer with clips named idle, walk, sprint, ads, fire, reload, swap, hack, flinch, down and ability. Supply compatible, retargeted clips for the new skeleton. The fallback rig remains available if the required bones are absent.

Use scenes/weapons/Weapon.tscn for a replacement model and its Muzzle, Grip, Support and Magazine sockets. Separate the magazine under its marker if it needs to travel during reload. Imported models retain their materials unless the optional StandardMaterial3D override is assigned. The default surfaces provide albedo, roughness and normal input. Some generated surfaces reuse the red albedo channel for roughness.

Use scenes/maps/Arena.tscn to replace the art shell. The adapter preserves the previous collision layout and gate. Align visual geometry to those colliders or update the level controller explicitly. The source and license inventory is in licenses/Assets.txt. Verify each replacement asset's terms before redistribution.

## Verification

Run the following from the source project using a separate test profile. The tests simulate inputs and update test profiles. Use a graphical display for the unskipped movie and screenshots.

```sh
godot --headless --editor --import
godot --headless --fixed-fps 60 -s tools/movement_test.gd
godot --headless --fixed-fps 60 -s tools/taskforce_test.gd
godot --headless --fixed-fps 60 -s tools/multiplayer_test.gd
godot --headless --fixed-fps 60 -s tools/local_input_test.gd
godot --headless --fixed-fps 60 -s tools/phase1_test.gd
godot --headless --fixed-fps 60 -s tools/strike_test.gd
godot --headless --fixed-fps 60 -s tools/field_test.gd
godot --headless --fixed-fps 60 -s tools/outbreak_test.gd
godot --headless --fixed-fps 60 -s tools/boot_test.gd
godot --headless --fixed-fps 60 -s tools/matches.gd
godot --max-fps 30 -s tools/boot_test.gd -- full
godot --headless --export-pack "Desktop data" ../Soldiers-vs-Zombies-Outbreak.pck
```

tools/outbreak_film.gd stages a walkthrough for Godot Movie Maker. It triggers the real opening skip, operator swap and alternate ending. It places the player at the core with the interaction completed to preview the sequence. tools/infected_stills.gd captures selected shots. tools/user_media.py rebuilds media from the original supplied ZIP using FFmpeg. The ZIP itself is not needed to play.


## Kinetic movement

The body controller drives the eight playable roles at runtime. The two-bone hand solver follows the weapon after the shoulders move. The first-person camera and sleeves share the same footfall timing. The rescuer and the downed character share the in-game rescue clock. Movement changes are visual. Damage values, the rescue duration, movement speed and slide distance use the existing rules.

Run `godot --headless --fixed-fps 60 -s tools/kinetic_test.gd` and `godot --headless --fixed-fps 60 -s tools/movement_test.gd` after a first editor import. The motion test measures the upper-arm pivot relative to the ribcage at 30, 60 and 120 Hz.

The Blender file is an editable demonstration of the same joint poses on Falcon, Fang and Spark. Play frames 1 through 245 at 20 fps. The game calculates motion from the live inputs. Changes to Blender keys do not automatically change the Godot controller. To re-record, use `godot --resolution 512x512 --audio-driver Dummy --script tools/record_motion.gd -- /absolute/output/folder` with a working graphics display. Append `movie` to save every camera frame instead of the pose trace and stills. To bake a new trace to a clean copy of the Sentinel studio, use `blender -b ../Blender/Sentinel.blend -t 2 --python-exit-code 1 -P tools/bake_motion.py -- /absolute/output/folder/take.json`.

## Stride update

Press Start / Options (Esc on a keyboard) and choose Change Character. Pick a role on the same side. The controller that paused the match owns the selection. Before deployment, confirming takes effect immediately. During play, the new kit is queued for respawn, revival or the next round. Selecting the active role clears the queue.

The default character and weapon libraries are art/taskforce/personnel.glb and fieldkit.glb. The old separate body and weapon meshes are excluded from exports. The environment still uses the wreck prop. Movement blends four Blender-authored paths with a two-link leg solve, upper body follow-through and hand placement. Run `blender -b -P tools/stride_curves.py -- /absolute/output/folder` and copy the generated stride_data.gd into src/players after editing the curves in the Python source. Stride.blend is the recorded pose study and SoleCurves.blend holds the foot paths.

The death camera follows the physical chest and pelvis. An 11-body articulated rig drives the skinned bones. Final Kill retains a short local bone trace for the last elimination. Run `godot --headless --fixed-fps 60 -s tools/stride_test.gd` to check two controller seats, both factions, pause, camera recovery, playback and revival.
