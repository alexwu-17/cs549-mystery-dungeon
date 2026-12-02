# Validation workflow

Choose checks using the [Codex Efficiency and Testing Policy](../AGENTS.md#codex-efficiency-and-testing-policy).
Small changes need only relevant syntax/import checks; gameplay features use focused
tests and one headless validation. Major shared-system changes may need broader
regressions. Do not run the full suite automatically after changes or at checkpoints.
When an import is needed, let it finish before running dependent checks.
Set `GODOT_BIN` or pass `--godot` with your installed executable path.

Floor-loading performance: `godot --headless --path . --script tests/profile_floor_loading.gd` isolates CPU construction and foliage passes; `godot --path . --script tests/profile_floor_transitions.gd` measures four real 1920x1080 loads with seeded topology/enemy selection and production loading-screen/input-lock behavior. These write JSON under `.godot/`. The transition profiler loads `floor_loading_profile_main.gd` after autoload initialization. Compare the same engine, renderer and configuration; first-use resources and season changes affect timing. Recorded baseline/results: `docs/floor_loading_profile_results.json`.

Foliage loading: `godot --headless --path . --script tests/validate_foliage_loading_optimization.gd` compares all placements, colors, ponds and streams with exhaustive scans at zero/default/high density on two layouts and both seasons, checks distance interpolation and preserves gameplay RNG. Use with the existing foliage and loading-screen owner checks when changing rejection bounds.

```sh
"$GODOT_BIN" --headless --path . --editor --import --quit --log-file /tmp/dungeon-import.log
python tests/run_validations.py --godot "$GODOT_BIN"
python tests/run_validations.py --godot "$GODOT_BIN" --suite full
```

The default `gameplay` group contains 22 checks. `full` discovers every
`validate_*.gd` script (currently 60). Logs default to `.godot/validation/`;
`--log-dir` selects another folder. The runner requires a zero exit, a `PASS:`
message, and no script/parse/assertion errors. It stops failed scripts promptly
and returns nonzero if any check fails. Engine cleanup/certificate warnings are
still recorded for inspection, rather than automatically treated as assertions.

For a smaller change, run the owning script directly with Godot and inspect its
log for errors as well as its final PASS. Headless checks do not verify particle
appearance, shadows, transparency, GPU readback or frame rates.

| Change | Primary checks |
| --- | --- |
| Final-floor three-wide corridor/camera, textured bounds/upper torches, repeatable recovery, sealed arena/light, Drapion stairs, row4 music and floor-only controls | `validate_final_floor`, `validate_held_movement`; normal-render map/audio review |
| Open elevation+1 projectile air extension, same-height hits and lower-floor immunity | `validate_upper_air_projectiles`, `validate_projectile_impact` |
| Scratch/Tackle/Pound visual hit feedback and unchanged melee damage/PP | `validate_melee_impacts` |
| Enemy hurt recovery timing, held hurt pose and cancellation | `validate_damage_recovery`, `validate_projectile_impact`, `validate_sequential_rounds` |
| Projectile impact timing/particles, delayed damage, cancellation and turn locks | `validate_projectile_impact`, `validate_projectile_moves` |
| Species stats or actor initialization | `validate_battle_state`, `validate_hud` |
| Species types/STAB, Floor 3 move unlock, projectile lane/targeting, O slot | `validate_projectile_moves`, `validate_pokemon_moves`, `validate_battle_state` |
| Demo startup, starter choice or player profiles | `validate_starter_selection`, `validate_pokemon_sprites`, `validate_modes` |
| Damage formula, move data, PP and move input | `validate_pokemon_moves`, `validate_battle_state`, `validate_starter_selection` |
| Five-turn stage expiry/refresh and move/stat/damage messages | `validate_status_duration`, `validate_status_moves`, `validate_dialogue`, `validate_sequential_rounds` |
| Stat stages, status move targeting/PP and stat arrows | `validate_status_moves`, `validate_stat_effect`, `validate_pokemon_moves`, `validate_battle_state`; normal-render inspection |
| Move-specific clips and floating damage | `validate_pokemon_moves`, `validate_pokemon_sprites`, `validate_damage_numbers`; normal-render captures |
| Enemy move selection, per-instance PP and attack-only randomness | `validate_enemy_moves`, `validate_pokemon_moves`, `validate_sequential_rounds` |
| Dungeon Pikachu move odds, Growl and Electro Ball eligibility | `validate_pikachu_enemy`, `validate_enemy_spawn_rates` |
| Temporary Spiritomb starter, screen Ominous Wind, Shadow Ball and cancellation | `validate_spiritomb_moves`, `validate_enemy_variety`, `validate_sequential_rounds`, `validate_effectiveness_dialogue` |
| Four defeats -> Spiritomb reveal/audio/circular arena, HP/PP and cancellation | `validate_spiritomb_reveal`, `validate_final_encounter`, `validate_sequential_rounds`; manual transition/audio review |
| Final arena center trigger, blackout/music timing, four-enemy formation and cancellation | `validate_final_encounter`, `validate_final_floor`, `validate_sequential_rounds` |
| Prepared Budew/Feebas/Riolu/Gible, Splash and Dragon Breath | `validate_encounter_species`, `validate_enemy_variety`, `validate_sequential_rounds`; manual native/Frost Breath presentation |
| Prepared enemy species scenes, action mappings, eligible enemy projectiles and cancellation | `validate_enemy_variety`, `validate_enemy_moves`, `validate_sequential_rounds`; normal-render scale/release review |
| Combat/input/targeting | `validate_combat`, `validate_sequential_rounds`, `validate_pokemon_moves` |
| Floor repopulation, hidden pursuit and spawn safety | `validate_repopulation`, `validate_sequential_rounds`, `validate_visibility_refresh` |
| Floor/player-type weighted enemy selection, initial spawns and respawns | `validate_enemy_spawn_rates`, `validate_repopulation` |
| J waiting, visibility interruption and peaceful healing | `validate_recovery`, `validate_sequential_rounds`, `validate_held_movement` |
| Shared enemy flow map, occupied-route fallback, ramps and topology changes | `validate_enemy_flow_map`, `validate_sequential_rounds` |
| Pursuit comparison for one through five enemies | `compare_enemy_pathfinding.gd`; methodology and sample results in [pathfinding comparison](../docs/pathfinding_comparison.md) |
| Paired pursuit timing on standardized maps | `benchmark_enemy_pathfinding.gd`; methodology and results in [pathfinding comparison](../docs/pathfinding_comparison.md) |
| Paired pursuit timing on a seeded generated floor | `benchmark_generated_pathfinding.gd`; seed and results in [pathfinding comparison](../docs/pathfinding_comparison.md) |
| Ten seeded generated floors, stationary and moving workloads | `benchmark_generated_pathfinding.gd -- --multi`; [report](../docs/pathfinding_ten_seed_report.md) |
| Higher-enemy crossover comparison | `benchmark_pathfinding_crossover.gd`; [report](../docs/pathfinding_ten_seed_report.md) |
| Experimental local flow refresh and five-enemy pursuit | `validate_local_enemy_flow`, `compare_local_pursuit.gd`; [trial report](../docs/local_flow_trial.md) |
| Moving-player combat pursuit comparison | `compare_moving_combat_pursuit.gd`; [report](../docs/moving_combat_pursuit.md) |
| Normal-render local-flow ten-floor exercise | `profile_local_flow_playtest.gd`; [report](../docs/local_flow_render_playtest.md) |
| Held movement | `validate_held_movement` |
| Attack rendering priority, rounded3x3 occlusion, fog and doorway diagonals | `validate_visibility_refresh`, `validate_presentation`, `validate_fog`, `validate_continuous_terrain`; normal-render corridor/doorway/attack captures (headless skips the visual light overlay) |
| Type-effectiveness dialogue after player/enemy/boss move damage | `validate_effectiveness_dialogue` |
| Move display | `validate_move_panel`, `validate_hud` |
| Drapion species, charged move/basic selection, deferred PP and balance | `validate_drapion_moves`, `validate_enemy_moves`, `validate_battle_state`, `validate_boss`, `validate_drapion_swing` |
| Boss/defeat | `validate_boss`, `validate_drapion_swing`, `validate_enemy_defeat` |
| Floors, modes, reset or input locks | `validate_battle_state`, `validate_modes`, `validate_floor_introduction`, full regression for shared lifecycle changes |
| Character animation | `validate_attack_leap`, `validate_character_sprites`, `validate_pokemon_sprites`, relevant ramp tests and normal-render inspection |
| Bridge tiles on straight elevated corridors, broken-bridge ratio, walkway support omission | `validate_bridge_tiles`, `validate_environment_geometry`; normal-render inspection by the user |
| Out-of-bounds stones (placement band, rim height, shared shading, tints, settings) | `validate_out_of_bounds_stones`; normal-render inspection by the user |
| Out-of-bounds foliage (seasons per floor, meadow/snow paint, band, rim height, shade, determinism, settings) | `validate_out_of_bounds_foliage`; normal-render inspection by the user |
| Loading screen (new run and stairs, floor caption, staged load animates, forward-only progress, restart ignored mid-load, minimum time, fades to the floor without a title card, same floor as the one-go render) | `validate_loading_screen`; normal-render inspection by the user |
| Out-of-bounds plateau terrain, rock texture array, border/apron/filler ownership, lighting presets or HD-2D post-processing | `validate_out_of_bounds_scenery`, `validate_lighting_presets`, `validate_cave_scenery`, `validate_sunlight_atmosphere`; normal-render inspection by the user |
| Terrain, generation, atmosphere or rendering | Relevant subsystem checks; full regression when shared data/rendering contracts change |

## Consolidated combat coverage

`validate_combat.gd` replaces the separate `validate_space_attack.gd` and
`validate_turns.gd` entry points. It shares one deterministic dungeon instance
across health, movement/pathfinding and attack-input scenarios. It covers health
boundaries/death-once, successful/blocked turns, no bump damage, occupancy,
BFS detours/no path, stairs cleanup without an outgoing phase, Space mapping,
facing, wall/empty misses, echo/release filtering, hit/kill/healing bookkeeping,
loading/death guards and R restart.

The consolidated test uses live species resources and derives HP expectations
from actor stats. One explicitly two-hit enemy fixture keeps kill checks short;
it does not require production Stunky HP to equal 6. Numerical species values
belong in `validate_battle_state.gd`, not unrelated input tests.

`validate_sequential_rounds.gd` owns shuffled once-per-round order, presentation
serialization, hidden-enemy actions, scheduled-dead-enemy skipping, lethal phase
termination and cancellation. `validate_battle_state.gd` owns production stat
binding, isolated mutable state, cross-floor persistence and fresh reset.
`validate_attack_leap.gd` retains exact transform/timing and cancellation checks;
its repeated lethal/restart scenario was removed because lifecycle tests own it.
Default-profile recovery is native Pokemon. Generic procedural transform tests
use static Pokemon atlas fixtures, without requiring retired artwork.

## Normal-render captures

Sixteen old capture entry points are consolidated into five groups, plus
`capture_support.gd` for shared dispatch, scene setup, PNG writes, frame readback,
and diagnostic statistics. Each group defaults to its first scenario. Use `all`
to run every scenario in that group. Existing image output folders are retained.

```sh
"$GODOT_BIN" --path . --script res://tests/capture_characters.gd -- --scenario=sprites
"$GODOT_BIN" --path . --script res://tests/capture_ramps.gd -- --scenario=all
"$GODOT_BIN" --headless --path . --script res://tests/capture_atmosphere.gd -- --list
```

| Entry point | Scenarios (old script suffix -> new option) |
| --- | --- |
| `capture_characters.gd` | `pokemon_sprites` -> `sprites`; `pokemon_native_motion` -> `motion`; `drapion_swing` -> `boss`; `enemy_defeat` -> `defeat` |
| `capture_ramps.gd` | `ramp_attacks` -> `attacks`; `front_ramp_sprites` -> `poses` |
| `capture_environment.gd` | `environment_geometry` -> `foundations`; `cave_background` -> `backing`; `continuous_terrain` -> `terrain`; `wall_styles` -> `walls`; `upper_floor_variation` -> `rotation` |
| `capture_atmosphere.gd` | `lighting_presets` -> `lighting`; `sunlight_atmosphere` -> `sunlight`; `sunlight_fog` -> `fog`; `ground_mist` -> `mist` |
| `capture_visibility.gd` | `pokemon_visibility` -> `pokemon` |

Existing diagnostic options `--exits`, `--edge`, `--before` and `--preview` remain
available for their relevant scenarios. `--list` parses/discovers scenarios without
a GPU; actual captures reject the headless renderer. Scenario completion is checked before
reporting group success; also inspect logs for script/assertion errors. The backing scenario
explicitly enables the retained batched backing path for real MultiMesh readback;
terrain covers the current continuous mesh. Keep shader/frame statistics separate
from any claim of sustained performance; these screenshot runs are not certified
benchmarks. `profile_pokemon_sprites.gd` remains a separate profiling tool.

## Native role-default fallback

Player/enemy/boss default to Chimchar/Stunky/Drapion when their configured
profile is missing or invalid. `validate_pokemon_sprites` and
`validate_ramp_sprites` cover the defaults. `profile_pokemon_sprites.gd --
--defaults` profiles role defaults; the retired `--placeholder` comparison and
legacy sprite-extraction Python test/tool no longer exist.

Recovery move: `godot --headless --path . --script tests/validate_recovery_move.gd` verifies starter reveal learning, healing/PP/Charge/popups, turn completion, cancellation and reset.

Species editor serialization: `godot --headless --editor --path . --script tests/validate_species_editor_save.gd`. Editor mode is required to exercise non-tool Resource placeholders and catch packed-array default/serialization regressions; normal runtime loading cannot certify this path.

Stairs confirmation/UI priority: `godot --headless --path . --script tests/validate_stairs_prompt.gd`. Real stair entry now requires explicit choice; fixtures intending to advance must call `main.stairs_prompt.choose(true)` before completing introduction. `validate_final_floor.gd` covers the recovery-tile notice and final-floor flow.

Next-floor preparation: `validate_next_floor_preparation.gd` checks hidden renderer reuse, generation/RNG preservation, cache invalidation, disabling, restart and in-flight cancellation. `validate_enemy_defeat_pause.gd` verifies no added defeat wait for replacement moves or empty rooms, with independent sprite retirement. Run both with `godot --headless --path . --script tests/<name>.gd`. `profile_prepared_floor_transitions.gd` is a normal-render sample comparing ordinary/prepared stairs and recording the largest preparation frame gap; results go to `.godot/prepared-floor-transitions.json`. Disable Main's `next_floor_preparation_enabled` to restore ordinary loading without changing combat timing.

Budgeted preparation: the preparation check also verifies combat/held-movement suspension, checkpoint cancellation, priming without geometry and identical incremental/ordinary visuals and foliage placements. Preparation defaults to a 2s startup delay, 1.5ms work target and two process-frame yields between slices; Main exposes these settings. The render profiler records preparation duration and stage labels for large frame gaps. Indivisible engine operations may exceed the target; regular traversal and combat require manual performance review.


Floor material: `godot --headless --path . --script tests/validate_floor_material.gd` checks floor-only assignment, original mesh/UV/transform signatures, summer/winter, bridge/cliff exclusion and fog/fade/RNG preservation. Omit `--headless` for integrated A/B screenshots in `.godot/`. `godot --path . --disable-vsync --script tests/capture_floor_material.gd` captures the representative floor at gameplay FOV/pitch and reports isolated viewport GPU medians/draw calls; this is not a whole-game FPS benchmark.

Pixel environment: `godot --headless --path . --script tests/validate_pixel_environment.gd` checks the single-toggle off/on/off rollback, complete foliage/stone placement hashes, geometry, gameplay RNG, floor preservation, winter shader bindings and bridge vertex colors. Omit `--headless` and add `--disable-vsync` for integrated tree/cliff/bridge A/B captures and static viewport GPU timings at gameplay camera settings. `capture_pixel_environment.gd` renders three isolated representative assets with natural lighting and the approved floor as an inspection ground. Outputs go to `.godot/pixel-*.png`; these timings are not whole-game FPS measurements. Disable DungeonRenderer.pixel_environment_enabled and reload the floor to restore the preceding appearance.

Ground mist coverage: `godot --path . --script tests/validate_ground_mist_coverage.gd` requires normal rendering for the regression. It reproduces tile-shaped holes caused by alpha-terrain sorting, verifies the fixed draw order restores mist, and checks depth-prepass/transparent sprite heads, unchanged discovery data and no idle mask uploads. Writes amplified/frozen inspection frames to `.godot/mist-sort-*.png`. Headless mode checks only normal/pixel fading-material priorities.

Continuous floor atmosphere: `godot --headless --path . --script tests/validate_ground_mist.gd` checks the static two-triangle layer, floor-wide coverage independent of discovery, height/ramp fields and unchanged dungeon/RNG. `validate_ground_mist_coverage.gd` normal-render regression also checks lower/upper floors and sprite compositing; its headless mode covers only material ordering. GroundMist.refresh no longer uploads a discovery mask: only the sunlight/actor visibility masks depend on discovery.

Stair stone finish: `godot --headless --path . --script tests/validate_stair_stone_finish.gd` checks small support-rock envelopes/clearance, exact original sampled tread heights and bounds, cache/rollback/unsealed path, darker cobbles, four-direction binding, fog/fade and unchanged dungeon/RNG. `godot --path . --disable-vsync --script tests/capture_stair_stone_finish.gd` captures isolated four-direction A/B and winter views at gameplay camera settings, reports GPU samples, and draws the fading shader. Toggle DungeonRenderer.stair_stone_finish_enabled and reload to restore original stairs.

Seasonal stairs: `godot --headless --path . --script tests/validate_stair_nature.gd` checks summer moss-only colors/geometry preservation, floor-1/2 activation, flora clearance and original-placement prefix, small irregular winter banks, walkable-ground exclusion, off/on/off rollback and unchanged dungeon/RNG. `stair_nature_enabled` controls this dressing independently of room nature. Private real-dungeon summer/winter captures are `.godot/stair-nature-*.png`.

Loose bridge rail grain: `godot --headless --path . --script tests/validate_loose_bridge_grain.gd` checks the isolated authored fallen-rail surface, unchanged other bindings/source geometry and fading. Omit --headless to compare 0/90/180-degree rendered views and assert every changed pixel lies within the loose fragment's projected bounds; writes `.godot/loose-bridge-grain-*.png`.


Arena material and bridge fog checks (Godot 4.4.1):
- `--path . --script tests/validate_arena_material_scope.gd`: Floor 5 surround mapping, untextured Floor 6 approach surfaces, historical cave-stone Spiritomb surfaces and boss-room-only shaft suppression. Normal runs capture `.godot/arena-material-{5,6}.png`.
- `--path . --script tests/validate_bridge_fog_states.gd`: 850 bridge material bindings across movement/fog/fade transitions, winter lighting and GroundMist. Normal runs capture `.godot/bridge-fog-states.png`.
Both support `--headless` for material assertions; normal Forward+ verifies rendering. These are focused checks, not a full suite.


`validate_mist_loading_context.gd` reproduces old/partial renderer height-field caching during animated floor loads, then checks delayed initialization, adjacent bridge heights, one upload per completed floor and forest-only lowland mist scaling. Supports `--headless`. `validate_loading_screen.gd` additionally checks every walkable baked height after actual animated initial/stair loads.


`validate_loading_pikachu.gd` checks running GIF atlas timing/frame regions and loading caption/nearest filtering. Run normally for GPU assertions that every eye highlight is white, exterior remains transparent and fade modulation is preserved; captures `.godot/loading-running-{0,1,2,3}.png`. Supports headless for basic bindings.


`validate_nature_loading_optimization.gd` compares indexed bank/snow edge queries and early stone probability rejection against the exact pre-optimization work: two seeds, summer/winter, 33,280 terrain samples and full placements/colors/counts at zero/default/high stone densities. Run with Godot 4.4.1 `--headless --path . --script tests/validate_nature_loading_optimization.gd`. CPU profiling evidence is in `docs/floor_loading_reoptimization_results.json`.


Pursuit comparison report (no production rule changes):
1. Godot 4.4.1 `--headless --path . --script tests/simulations/run_pursuit_comparison.gd` runs 5 maps x 2 proposed policies x 5 repetitions using Turtwig and the requested 3x5/2x7 enemy mix. `-- --maps=1 --repeats=1` runs a pilot. Writes `docs/pursuit_simulation_raw.json`.
2. `--headless --path . --script tests/simulations/export_pursuit_maps.gd` exports ground-truth terrain for after-run diagrams only.
3. `python tools/build_pursuit_report.py` (matplotlib + numpy) audits paths/rosters/results and builds PDF, HTML, charts, CSV and summary JSON in `docs/reports/`.
The first trial on each map uses live fog-limited navigation; all ten follow the same verified walking path. Enemy/attack/turn-order seeds are paired across policies. Combat remains production logic; terrain rendering and presentation waits are omitted. See the report for encounter definitions and sampling limits.
