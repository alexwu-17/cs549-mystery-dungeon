# Current project state

Source-backed accepted baseline, reviewed 2026-12-02. This page and [AGENTS.md](../AGENTS.md) supersede old checkpoint descriptions. The current game is accepted for the class demo; balance/graphics changes require a new request. The documentation/cleanup pass does not change gameplay.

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

`DungeonData` owns the 2D grid, elevations and traversal. `Main` coordinates rounds, occupancy and lifecycle. Rendering has no gameplay collision/navigation authority. `config/standard_generation.tres` specifies 42x32, 6-9 rooms, two elevations (0/1) and 5 base enemy spawns. Floor-specific selection raises the initial count to 7 on winter floors 3-4. Spread placement favors up to four separated rooms with five enemies and five with seven; remaining enemies are random. Preserve generator, movement, combat and species RNG ownership.

Preferred pursuit move odds with more than two enemies are 100% through path distance 25, 60% at 26-39 and 20% at 40+. With two or fewer known living enemies, movement uses the exact occupancy-aware path without randomized penalties. The finalized 2026-12-03 implementation uses targeted local refresh as the sole standard pursuit path. Moving the player refreshes the old/new 5x5 union (30 positions cardinally, 34 diagonally); BFS may explore beyond it to obtain real distances, but only local values are replaced. Farther values stay cached until the periodic ten-phase or floor/topology rebuild. Strategy/rollback toggles are removed; historical baselines are test-only fixtures. Unknown count (-1) does not trigger the two-enemy override. Historical progressive/finder-friendly policies were not adopted. See [pathfinding](pathfinding.md) for the current algorithm and [the final 30-map comparison](targeted_final_30_comparison.md) for evidence: 89 of 90 controlled map/workload cases tied, one improved and none arrived later. This is an edge-case guidance fix, not a general speedup claim.

Combat uses native species/move resources, PP, timed stat stages and existing sequential turn rules. Starter elemental moves unlock on floor 3. Peaceful recovery, delayed repopulation, wait acceleration, input acknowledgment and floor transitions retain current source values. See the actual resources/scripts for balancing; this page does not prescribe retuning.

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
