# Soldiers vs Zombies | Trophy proposal and integration notes

**14 trophies** · 2 silver · 11 gold · 1 platinum

All objectives can be completed offline against bots. A player needs to play both sides and visit both maps. There are no difficulty, time, online or second-controller requirements. A recording can be collected on a losing run. Unlocks save immediately, even if the player exits the match.

## Trophy list

| Internal ID | Tier | English name | Unlock condition |
| --- | --- | --- | --- |
| soldier_kill | Silver | Hold the Line | Eliminate a zombie as a soldier. |
| zombie_kill | Silver | First Bite | Eliminate a soldier as a zombie. |
| sami_01 | Gold | Ground Zero | Recover recording 01. |
| sami_02 | Gold | Black Snow | Recover recording 02. |
| sami_03 | Gold | Nine Lights | Recover recording 03. |
| sami_04 | Gold | Three Pulses | Recover recording 04. |
| sami_05 | Gold | Lullaby | Recover recording 05. |
| sami_06 | Gold | Red Scarf | Recover recording 06. |
| sami_07 | Gold | Vital Signs | Recover recording 07. |
| sami_08 | Gold | Last Warning | Recover recording 08. |
| sami_09 | Gold | The Cure | Recover recording 09. |
| core_disabled | Gold | Blackout | Complete the core shutdown as a zombie. |
| core_armed | Gold | Launch Authority | Complete the nuclear strike activation as a soldier. |
| full_archive | Platinum | Outbreak Complete | Earn the other 13 trophies. |

## Dr. Sami's archive

After the nuclear disaster, Dr. Sami follows a signal in search of his daughter and a cure. Five audio messages and four videos tell the story in any collection order. Walk within 1.45 m of a spinning tape on the same floor with a clear line of sight. Teal marks audio and amber marks video. A player from either faction can recover any tape. Each numbered recording awards its own gold trophy exactly once. Watching or skipping the opening film does not collect tape 01.

| Tape | Media | Map | Landmark | World X, Z |
| --- | --- | --- | --- | --- |
| 01 | Video | Snow Village | Inside west Frost Lodge | -20, -4 |
| 02 | Audio | Snow Village | West of central truck | -6, 2 |
| 03 | Audio | Snow Village | Behind watchtower | 0, 17 |
| 04 | Video | Snow Village | Outside Shelter 09 doors | 0, -11 |
| 05 | Audio | Snow Village | Inside east Frost Lodge | 20, -4 |
| 06 | Audio | Urban District | West evacuation sign | -19, 5 |
| 07 | Video | Urban District | Inside east triage | 20, -4 |
| 08 | Audio | Urban District | East shelter approach | 9, -11 |
| 09 | Video | Urban District | Market lane west of central cover | -4, 17 |

Open **Main Menu → Trophies**. Browse with up/down and use Cross or Enter to play or stop recovered media. Circle or Escape returns to the menu. Selecting a locked tape reveals a landmark. English transcripts accompany the original new recordings. The opening movie uses its existing embedded text.

## Publisher integration

This desktop prototype uses one local save shared by human split-screen seats. The current IDs are internal strings. Native PlayStation trophies and account integration require the publishing team's platform implementation.

- **src/systems/trophies.gd** defines the catalog, metadata, duplicate protection, save file and local platinum rule. It emits **unlocked(id, actor_id)** after saving to **user://trophies.cfg**. The actor ID identifies an operator, not a platform user.
- **src/combat/damage_system.gd → src/game.gd / on_kill** uses the existing elimination event when HP reaches zero. A later revival preserves the kill. Team kills, assists, nonfatal hits and bot attackers do not count.
- **src/game.gd / objective → start_strike** identifies the operator who completed the three-second core hold. Opening the bunker, being on the winning team or watching the cinematic does not count.
- **src/world/recordings.gd** places uncollected tapes and checks proximity, floor, health and obstruction. **src/ui/trophy_archive.gd** handles playback. **src/ui/trophy_display.gd** queues local notifications.
- For platform integration, map each active seat to its signed-in user before awarding. Scope saved progress, duplicate checks and pickup visibility per eligible user. Reconcile pending unlocks on reconnect and respect the platform's platinum rule. Suppress local notifications when native popups are present. Confirm the final list and tier budget with the publishing team.
- **tools/trophy_test.gd** exercises the full list using an isolated trophy file. Run from the imported source folder with `godot --headless --fixed-fps 30 -s tools/trophy_test.gd`. See **licenses/Assets.txt** for media provenance and outstanding rights checks on the opening film.
