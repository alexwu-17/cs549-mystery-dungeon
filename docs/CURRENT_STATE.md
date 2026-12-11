# Current project state

Source-backed accepted baseline, reviewed 2026-12-02, with later balance and pursuit updates noted below. This page and [AGENTS.md](../AGENTS.md) supersede old checkpoint descriptions. The current game is accepted for the class demo; balance/graphics changes require a new request. Documentation changes do not change gameplay.

## Running the game

Use Godot **4.4.1**, desktop **Forward+**, and `project.godot`. F5 starts `scenes/ui/demo_start.tscn`, with tutorial/starter selection before Demo gameplay. The starters are Chimchar, Piplup and Turtwig. No external runtime packages or AI services are required. Source sprites/meshes/textures and Godot import are required; Python bake/report tools are offline development tools.

| Floor | Content | Presentation | Initial regular enemies |
| --- | --- | --- | --- |
| 1 | Procedural exploration | Summer morning | 5 |
| 2 | Procedural exploration | Summer golden hour | 5 |
| 3 | Procedural exploration | Winter | 7 |
| 4 | Procedural exploration | Winter | 7 |
| 5 | Authored Drapion arena | Cavern stone, Blender-relief outer rock fill | Authored boss |
| 6 | Approach, sealed diamond, four-enemy encounter, Spiritomb square | Final-floor lighting/torches, purple Spiritomb room | Riolu/Budew/Gible/Feebas, then Spiritomb |

`GameModeConfig` defines Demo boundaries. The four-enemy encounter starts on the bright center tile after the room seals and the camera returns to normal. Its existing blackout/music/input-lock sequencing is unchanged. Defeating the formation triggers the existing Spiritomb reveal. Old `Skeleton` and `Minotaur` names remain live regular-enemy/Drapion implementations.

Infinite and Limit Testing remain supported through their inherited entry scenes. `no_enemies_spawn`, winter, T-junction and elevation scenes are explicit developer fixtures. Do not infer their removal from the Demo's current defaults.

## Authoritative gameplay and tuning

Credits foundation (2026-12-06): the Spiritomb victory screen offers Press C to play the credits after its restart hint, opening `scenes/ui/credits.tscn` (also runnable with F6). The opening menu has no Credits button; C is accepted only after the Spiritomb victory presentation completes. Focused route check: `tests/validate_victory_credits.gd`. It starts the music immediately with a one-second black opening, then begins the visual sequence. It plays `assets/credits/liyue_credits.ogg` once with a 0.5-second music fade-in. The song is 121.180 seconds; after the song, a 0.5-second full-screen fade and one-second black hold precede returning to the entry menu; Escape exits early. The scene's root Inspector exposes credits text and audio timing. Text uses a BBCode-enabled RichTextLabel, centered in the middle third and scrolling upward until nine seconds before the song ends with height fitted to its content; the root Credits Text field holds the authored credits. A separate centered Thank You for Playing! label fades in over 0.5 seconds at that point and stays through the song ending. Text timing is independent of all character cues. During the first three slides, the legacy pixel swordsman, pixel skeleton and alien enter from the left in that order, with whole-sprite hopping/bobbing applied to the supplied still images. The first group finishes midway through first_3d_gameplay. At mvp_minotaur, after the first group has exited, the second group (sowrdsman_sprite, skeleton_sprite, minotaur_sprite) enters in that order and uses the same crossing speed and bob cadence as the first group; its finish is determined by that shared pace, independent of later slides. The minotaur and first-era alien are twice their companions' size, with a shared ground baseline. Both groups use one common travel path so all three have identical horizontal speed regardless of size. The slideshow contains 23 images in oldest-modified-first order captured on 2026-12-07, with blender_assets_1/2 immediately before integrating_3d_assets. Each image occupies about 4.834 seconds; all visual cues are delayed one second from song start, and images stop for the final nine seconds. Slide bounds are reduced 30% from the previous 60% screen size, with wide images fitted further to 30% screen width to reserve the entire middle third for text without cropping. Images alternate between left/right columns with very short inward drifts, varied heights and 0.9-second overlapping fades. The root Inspector exposes image scale and fade duration. The `Timeline` AnimationPlayer exposes editable image keys in its `sequence` animation; runtime sets its length from the audio. Focused check: `tests/validate_credits.gd`. Pokemon parades use native right-facing Walk frames and XML durations: dungeon species during assignment_4_MT_demo through assignment_6_demo; Spiritomb, Riolu, Budew, Gible, Feebas, Drapion during assignment_6_dungeon_projectile through assignment_6_preemptive_boss; Turtwig, Piplup, Chimchar enter as final_1 fades out, keep the shared walking speed, and stop in a row centered on the screen, face front, idle facing front until the soundtrack has five seconds remaining, then perform their native Pose clips together (holding the last pose through the ending). Pokemon relative sizes follow their gameplay profiles' pixel_size rather than equal silhouette heights. The dungeon and encounter groups clear within their slide windows. Drapion uses its gameplay profile size (50% of the former double-sized credits rendering) and the same horizontal speed as its companions. Legacy foot bounds ignore faint alpha residue, fixing alien ground alignment. The final nine seconds remain image-free with the starters at center.

`DungeonData` owns the 2D grid, elevations and traversal. `Main` coordinates rounds, occupancy and lifecycle. Rendering has no gameplay collision/navigation authority. `config/standard_generation.tres` specifies 42x32, 6-9 rooms, two elevations (0/1) and 5 base enemy spawns. Floor-specific selection raises the initial count to 7 on winter floors 3-4. Spread placement favors up to four separated rooms with five enemies and five with seven; remaining enemies are random. Preserve generator, movement, combat and species RNG ownership.

Pursuit alternates floor-local enemy phases: odd phases choose the preferred move with odds 100% below distance 25, 80% at 25-39, 70% at 40-49, 60% at 50-59 and 50% at 60+; even phases always use the preferred move. Failed rolls below 40 wait; at 40+ they may wander. The phase counter resets on floor load. With two or fewer known living enemies, movement uses the exact occupancy-aware path without randomized penalties, although Main still requests the shared field while regular enemies exist. The finalized 2026-12-03 implementation uses targeted local refresh as the sole standard pursuit path. Moving the player refreshes the old/new 5x5 union (30 positions cardinally, 34 diagonally); BFS may explore beyond it to obtain real distances, but only local values are replaced. Farther values stay cached until the periodic ten-phase or floor/topology rebuild. Strategy/rollback toggles are removed; historical baselines are test-only fixtures. Unknown count (-1) does not trigger the two-enemy override. Historical progressive/finder-friendly policies were not adopted. See [pathfinding](pathfinding.md) for the current algorithm. In [the final 30-map local-refresh comparison](targeted_final_30_comparison.md), 89 of 90 controlled map/workload cases tied, one improved and none arrived later. The later pursuit changes retain the measured local-refresh and bounded-search mechanisms and add little per-enemy decision work, so that comparison remains relevant to those mechanisms. The alternating policy itself was not measured and can change encounter trajectories and workload; the earlier results support an edge-case guidance fix, not a general speedup claim.

Combat uses native species/move resources, PP, timed stat stages and existing sequential turn rules. Starter elemental moves unlock on floor 3. Current level-20 starter stats after the recent balance update are:

| Starter | HP | Attack | Special Attack | Defense | Special Defense |
| --- | ---: | ---: | ---: | ---: | ---: |
| Chimchar | 90 | 39 | 45 | 38 | 38 |
| Piplup | 105 | 36 | 39 | 44 | 44 |
| Turtwig | 84 | 42 | 32 | 42 | 43 |

Actual damage and survivability also depend on moves, types, opponents and temporary stages. Regular-enemy species are selected independently of placement: Bidoof has a 30% weight on floors 1-2 and 9% on the later exploration-floor table; Pikachu has 0% and 3%, respectively. See `config/enemy_spawn_table.tres` and `scripts/enemies/enemy_spawn_table.gd` for all weights and the starter-type adjustment.

Drapion's X-Scissor covers walkable tiles up to three deep and three wide in front of it. When eligible, Swords Dance has a 75% selection chance, cannot be used on consecutive actions, spends PP and raises Attack by one temporary stage; attacks or movement may occur instead. Peaceful recovery, delayed repopulation, wait acceleration, input acknowledgment and floor transitions retain current source values. See the actual resources/scripts for balancing; this page does not prescribe retuning.

## Accepted graphics and loading

Floors 1-4 use open-field scenery, actual rocky pillars/cliffs, blended rock shoulders, beige pixel-detail stone floors, cohesive stone stairs/darker cobbles, wooden plank bridges and material-appropriate pixel surface detail. Summer adds moss/banks/flora; winter adds base snow banks, mature dead trees/pines, frozen ponds and snowfall. Shape/detail must remain distinct from gameplay geometry. Floor 5 uses the actual Blender relief around the arena; Spiritomb retains the earlier cave-stone detail on authored relief under purple lighting. Do not apply the beige floor material to it.

Atmospheric fog is a screen overlay under the HUD, separate from gameplay fog-of-war and camera occlusion. It uses broad horizontal cloud patches with clear gaps, moving strictly left-to-right at 0.0625 screen heights/second. Scene luminance suppresses clouds over bright surfaces. There is no depth-aware ground fog or height-field bake.

| Situation | Cloud opacity multiplier relative to forest baseline |
| --- | ---: |
| Floors 1-2 | 1.0 |
| Winter floors 3-4 | 1.3 |
| Floor 6 corridor | 3.0 |
| Floor 6 sealed room, normal camera | 7.8 |
| Four-Pokemon encounter | 0.0 |
| Spiritomb arena | 3.9 |

Base shader opacity is 0.102, shaped by cloud coverage, luminance response and the shared 0.75 strength factor. These multipliers are not uniform screen alpha. `SunlightAtmosphere.atmospheric_fog_enabled` is the live user-requested on/off control. FinalFloorSequence restores the captured base on cancellation/teardown.

Default sunlight shafts extend upward beyond the gameplay viewing range and retain only the floor-end fade. They share a cached mesh/material for primary/supporting beams, with no new light or per-beam draw. Room visibility/entry gates and overhang checks remain. Floor 6 disables room shafts while retaining approach torches. The unused volumetric comparison path has been retired; the off/mesh states still support Spiritomb's custom lighting.

Loading shows the packed running Pikachu GIF (four 450x321 frames, 0.035 seconds/frame), with consistent white eye repair, nearest filtering, progress and floor caption. Generation/rendering yields between slices, minimum display is 0.8 seconds, then it fades directly into gameplay. Prepared-floor caching, material/mesh reuse and optimized foliage placement are retained. Headless tests normally use synchronous loads.

Floors 1-4 use `Craggy_Coast_orchestral.ogg`, looping from 92.167 seconds. Current boss/approach/Spiritomb tracks and transition timings remain unchanged. Seasonal pollen/fireflies/snow overlays remain under the HUD.

## Documentation map

- [Pathfinding](pathfinding.md): accepted targeted local refresh, cached distant values, bounded pursuit and final edge-case evidence.
- [README](../README.md): player-facing startup, controls and overview.
- [AGENTS](../AGENTS.md): current agent constraints, source ownership and validation policy.
- [Game modes and exports](game_modes_and_exports.md): entry scenes and export settings.
- [Sunlight and atmospheric clouds](sunlight_atmosphere.md): current rendering ownership and checks.
- [Repository cleanup audit](REPOSITORY_CLEANUP.md): retired code, retained live fallbacks, evidence and limitations.
- [Tests](../tests/README.md): focused check ownership and runner usage; test counts are discovered dynamically.
- [CODEX_HANDOFF](CODEX_HANDOFF.md): implementation history, with a current-state pointer at the top. Earlier timings/stats/test totals are historical.
- [Checkpoint archive](AGENTS_CHECKPOINT_ARCHIVE.md): superseded instructions and roadmap, not active requirements.
- Generation/material/combat/sprite documents describe their respective systems; dated reports and old comparison results remain historical evidence, not current performance or balance certification.

## Verification boundaries

Target remains 60 FPS at 1920x1080. No sustained performance guarantee or fresh exported-build certification is made by the audit. Existing historical full-suite failures are documented in [INFO_FAILING_TESTS](INFO_FAILING_TESTS.md); no full suite was run for this cleanup, and no gameplay was changed to satisfy old tests. Check logs for PASS and actual script/assertion errors; host certificate/cache/shutdown warnings are recorded separately.
