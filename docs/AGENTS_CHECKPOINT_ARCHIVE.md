# Archived AGENTS.md checkpoints and Assignment 5 roadmap

Moved from AGENTS.md on 2026-11-13 for the Assignment 6 transition. This preserves historical checkpoint details and the partially implemented Week 10 plan verbatim. Most implementation evidence is also in [CODEX_HANDOFF.md](CODEX_HANDOFF.md).

These are historical records, not current agent instructions. Later dated corrections supersede older values. Unfinished proposals (including elemental projectiles, Floor 3 move unlocks and roster expansion) remain proposals, not completed features or new Assignment 6 requirements. Current working and testing policy lives in [AGENTS.md](../AGENTS.md).

## Assignment5 checkpoint and unresolved issues (2026-11-09)

- Recent work includes starter status moves and five-turn stage handling, move-specific native clips, status tooltip power-row removal and shorter move descriptions; authored Drapion stats/X-Scissor with independent PP; Stunky level10 with other stats unchanged;100-turn enemy-free respawn grace; native Chimchar/Stunky/Drapion role defaults and removal of retired sprite/source/extraction assets.
- Active dungeon/boss tracks are now Temporal Tower Ogg (loop17.450) and Boss Battle Orchestral Ogg (loop22.540). Both start at0 initially. The old placeholder tracks and retired Mt. Coronet/PMD boss MP3s and import descriptors are deleted from the current source tree. This reduces source/export input size; no fresh export or measured final build-size claim is implied.
- **Occlusion remains unfinished despite passing automated checks.** User still reports visual edge cases and activation lag, especially in corners and on the first encounter with a southern wall. Reproduce these in normal rendering before further changes. Investigate both trigger correctness and activation/frame-time cost; compare first activation against repeated activations, including material/shader initialization and ray work. Do not assume the cause is proven or that existing captures/full tests certify the fix or sustained60FPS.
- Current attempted refinement: current-tile player-only obstruction triggers the circular surrounding fade; nearby blocked tiles alone do not. Ramps/stairs/supports are protected, attacks use temporary sprite visibility priority and freeze new occlusion decisions, nearby light is rounded over3x3 tiles, and room-entrance diagonal actors remain fully visible. Preserve this intended behavior while addressing remaining issues.
- Latest Godot4.4.1 full57/57 checks PASS (`.godot/anchored-regression/`), with normal-render stair/corner/attack checks inspected. These cover fixtures, not every reported gameplay corner or activation hitch. See newest handoff for evidence and limitations.

## Player-triggered occlusion correction (2026-11-09)

- This supersedes neighborhood-trigger descriptions below. Production circle activates only when the union of actual camera-to-player sprite rays on the current tile is more than25% blocked. A blocked neighboring tile alone never triggers it. Main anchors the sample origin and circle center to the authoritative current grid tile and ignores attack lunges (existing attack priority/frozen occlusion remains).
- Once activated, nearby obstruction tests select the surrounding circular fade; partial obstructions contributing to the combined player blockage also fade. Ramp/stair meshes, exit markers, explicit supports and the player's supporting floor are protected. The circle projects surfaces along the camera view onto the player body plane, so foreground blockers can open over the actual sprite. Circular lighting is unchanged. Godot4.4.1 full57/57 PASS; normal-render stair/corner captures inspected. See newest handoff for logs and known environment warnings.

## Rounded nearby visibility and attack priority (2026-11-09)

- User clarified **3x3 tiles (nine total)**, not9x9. Full current-room lighting remains; nearby corridors and room-entrance tiles use a soft circular terrain mask, radius1.30..1.50 world tiles. Diagonal room entrance tiles are now bright for actors as well. Character sprites are never cut by the terrain mask; discovery remains separate.
- Production occlusion samples each eligible bright/walkable tile in that3x3 independently. More than25% blocked in any sample group marks only its obstructing mesh; foreground/rear checks are relative to each target tile. Rounded per-fragment opacity preserves clear portions outside the circle. Fog/shadow restoration and authoritative grid/elevations remain intact. Direct diagnostic calls retain center-only sampling unless `neighborhood=true`.
- Player attack presentations temporarily set Sprite3D no_depth_test and rendering priority127. Restore the exact prior values on finish/cancellation through AttackLeap signals. Main freezes occlusion decisions while player AttackLeap is active, preserving preattack fades; enemies and ordinary poses keep depth testing. Move targeting, damage and turns are unchanged.
- Two shared shaders own the circular light multiplier and fading terrain surface. Reuse floor-lifetime materials and cached opaque samples; no sprite/art changes, per-frame texture readback or geometry rebuilds. Headless dummy rendering skips the light overlay (its removal emits engine errors); GPU captures own mask appearance. Final Godot4.4.1 full57/57 PASS; normal Forward+ corridor/doorway/attack captures inspected. See newest handoff for logs and known environment warnings.

## Stunky level and occlusion threshold (2026-11-09)

- Stunky is now level10; HP42, Attack21, Defense18, Sp. Atk20 and Sp. Def22 remain unchanged. This supersedes level15 descriptions below. Neutral Scratch damage against Chimchar/Piplup/Turtwig is6/5/2; basic damage2/1/1. Selection, PP and scheduling are unchanged.
- Selective occlusion now requires more than25% of opaque sprite sample rays blocked by a candidate mesh (fewer than75% clear). Exactly75% clear and empty samples do not trigger it. Previously one blocked ray sufficed. Preserve oriented bounds, native cached sprite masks, fog, rear-wall protections and shadow restoration. Threshold applies consistently to existing wall/filler/upper-terrain candidates. All57 checks have final PASS results (initial53/57, four corrected fixture reruns); normal-render south-wall/corner captures inspected. See newest handoff.

## Current boss music (2026-11-09)

- Boss floors use `assets/audio/music/Boss_Battle_Orchestral.ogg`, loop enabled with offset22.540 seconds in import settings and MusicManager. Fresh playback starts at0. Dungeon music remains Temporal Tower (loop17.450); menu music and playback ownership are unchanged.
- Retired `mtcoronet_midterm.mp3` and `pmd_bosstheme_midterm.mp3` have no runtime/config/test references; each source and its own `.import` may be deleted. The user has now deleted both retired MP3s and their import descriptors. Historical handoff mentions are not dependencies. Godot4.4.1 full57/57 checks PASS after both track changes; real boss loop-boundary playback also PASS. See newest handoff for logs and known environment warnings.

## Current dungeon music (2026-11-09)

- Ordinary dungeon music is now `assets/audio/music/temporal_tower_dungeon.ogg`, loop enabled, offset17.450 seconds in both Godot import settings and MusicManager. Start fresh runs at0; loop from17.450 after the intro. Preserve ordinary-floor continuity and existing boss/menu tracks/ownership. The retired Mt. Coronet MP3 is no longer referenced by runtime/test configuration; its retired source has now been deleted by the user.
- Shared playback accepts AudioStream; both current dungeon and boss tracks are Ogg. Focused music/selection checks and an actual end-of-stream loop-boundary check pass on Godot4.4.1; see newest handoff for full results.

## Native role defaults and completed legacy cleanup (2026-11-09)

- User-authorized cleanup supersedes historical preservation instructions for the retired skeleton/swordsman/minotaur artwork and original placeholder sheets only. All Pokemon source art and active menu/dungeon/boss music stay. The71 reviewed legacy files (including import descriptors, unused placeholder music and extraction manifest/tool/test) are now absent; see the completed cleanup review for scope.
- Player/enemy/boss scene initial textures and `fallback_profile` now use Chimchar/Stunky/Drapion. Missing/invalid custom profiles resolve to the role default with native XML timing/anchoring; selectable Piplup/Turtwig overrides remain. CharacterVisual no longer loads old sprite directories. Keep reusable gameplay/visual classes and internal actor names; do not restore retired asset paths or extraction commands from historical notes.
- Production tests cover native role defaults. Generic procedural animation tests use static Pokemon atlas fixtures through `use_static_test_visuals`, not runtime fallback art. `profile_pokemon_sprites.gd -- --defaults` profiles default native profiles. All57 checks have final PASS results on Godot4.4.1; native missing/invalid-profile captures inspected. Stunky/Drapion initial Idle sheets disable automatic3D conversion to preserve palettes. See newest handoff for exact results, focused reruns and warnings.

## Current enemy respawn grace period (2026-11-09)

- The respawn delay is now **100 completed enemy-free turns every cycle**, superseding earlier30/10-turn descriptions. Exclude the clearing turn; no-safe-location retries also wait100. Initial counts, single replacements and safe spawn selection are unchanged. Godot4.4.1 focused `validate_repopulation` PASS, verifying no spawn through99 turns and spawn on100 for both cycles.

## Current Drapion combat (2026-11-09)

- Production Drapion now has Poison/Dark, level30, HP92, Attack50, Defense43, Sp. Atk47, Sp. Def43. Shared species/move data and the same effective-stat damage calculator replace the fixed18/HP30 fallback. No EXP or full type chart was added. Bug X-Scissor has no STAB.
- X-Scissor is Physical/power40/PP10, preserving the existing frozen two-cell forward lane, Charge -> Strike -> one-turn recharge sequence. Select95% X-Scissor/5% basic only at the existing Hunting attack decision, not movement/charge/recharge. Commit a move slot; spend PP only at execution, hit or miss; cooldown always follows an executed charge. Basic immediately uses the same hitbox/Strike without charge/markers/cooldown. Zero PP always falls back to basic without a roll. Keep local RNG and independent battle-state PP; do not change scheduling, pursuit or defeat/victory.
- `EnemyAttackPolicy.choose_slot()` supports deferred spending; Stunky still uses `choose_and_spend()`. Legacy tests explicitly select unconfigured boss stats; production tests verify authored values, selection, misses/exhaustion and dodge/victory. Five-turn stages now affect outgoing and incoming boss damage automatically.
- Neutral boss basic19/18/17, X-Scissor61/60/57 against Chimchar/Piplup/Turtwig. Player physical moves22/22/24, taking5/5/4 hits against HP92. No balance coefficients were changed. Type effectiveness remains neutral because chart lookup is not implemented.
- Owning check `validate_drapion_moves`, plus boss/Strike/lifecycle/PP regressions. Default runner21/full57; all57 have final PASS results on Godot4.4.1 (initial56/57, known music restart timing flake passed isolated rerun). See newest handoff for logs and normal-render captures.

## Assignment 5 checkpoint — current behavior (2026-11-09)

This summary supersedes older pending-feature statements and intermediate balance values below. Read the newest handoff sections for implementation details and validation logs.

- Startup offers Chimchar, Piplup and Turtwig before entering the shared Demo dungeon. Mouse/A-D/arrows navigate; Enter/Space confirms. Focused portraits walk in place at a shared visible size. Selection music loops from offset0 and stops before dungeon music. Starter identity, stats, visuals and move set persist through floors/restarts.
- U: Scratch/Pound/Tackle (Normal/Physical/power6; PP28/27/30). I: Leer/Growl/Withdraw (PP27/20/16), respectively adjacent Defense-1, same-room enemies Attack-1, self Defense+1. Withdraw is Water; other initial moves are Normal. O/P remain empty; Space is PP-free basic. Native move clips: Chimchar Scratch=Strike, Leer=Shoot; Piplup Growl=Shoot; Turtwig Withdraw=Withdraw. Other physical/basic attacks retain Attack. Preserve lossless nearest-filtered artwork and XML timing.
- Shared logarithmic Explorers-inspired damage reads effective physical/special stats. Basic power1 uses0.5 multiplier without STAB/type effectiveness. Stages use the supplied offensive/defensive tables, floor base times numerator/256, clamp -10..10, and never mutate base stats. Each actor's whole stage stack expires after five subsequent completed turns; applying another status move stacks and refreshes the timer, even at a cap. Application turns do not decrement it. Floor/new-run/spawn resets are silent.
- Stunky is level15, HP42, Attack21, Defense18, Sp. Atk20, Sp. Def22. Accepted melee attacks choose95% Scratch (power6/PP28) or5% basic while PP remains, then basic only at exhaustion. PP and RNG are independent per enemy. Starter authored stats are unchanged. Drapion now uses its authored level30/HP92 data and X-Scissor; see the current boss section above.
- J waits one stationary turn; holding repeats at5x only while no living enemy/boss is currently bright under authoritative fog. Reveal cancels the hold/restores1x and blocks J. Every living enemy still acts once per accepted player turn, including in fog. Existing movement/turn locks and shuffled scheduling remain authoritative.
- Kill healing defaults0. Walking/waiting restores first1HP after15 peaceful completed turns, then1HP every5; attacks/damage reset the initial delay. Floors/fresh runs reset progress. PP carries across floors with no restoration. Damage/cancellation checks prevent stale healing.
- Standard exploration floors retain their initial three enemies. After a clear, exclude the clearing turn and wait30 completed empty turns, then spawn one fresh Stunky. Repeat after each clear. Choose hidden reachable room floor tiles outside the player's room/corridor; exclude stairs, ramps/reservations and occupancy. No safe tile: report deferral and retry30 turns later. Boss arenas/benchmark/elevation fixtures are exempt.
- Damage floats as a rising/fading negative number. Actual stage changes reuse green-up/red-down arrows. Dialogue names the move, then damage/stat change; expiry says the Pokemon's stats returned to normal. Effects never drive gameplay or block turns. A capped status attempt reports refreshed duration without a false stage-change arrow.
- Validation ownership: `tests/README.md`; default20 checks/full56 on Godot4.4.1. Final checkpoint full56/56 PASS, including the30-turn respawn delay; logs are recorded in the newest handoff. Normal-render menu/move/arrow/dialogue captures were inspected; no sustained60-FPS or export certification.

## Graphics checkpoint and performance contracts

- Checkpoint 2 on `Midterm` includes continuous cave ground, textured rocky slopes, lighting presets, automatic room sunlight and low ground mist. See the handoff's cross-PC checklist before resuming. Desktop Forward+ remains the target; Checkpoint 4 was validated with installed Godot 4.7.2, not a validated 4.4.1 or Web export.
- Keep `CaveGroundSurface`, `CaveRockSlopes` and shared `CaveStoneMaterial` rendering-only. Preserve angular tops, coherent sloping joins, authored stone detail, protected ramps and mandatory foundations; the earlier narrow-bevel experiment was rejected.
- `DungeonLighting` owns reversible A/B/C presets (F4 in debug). `SunlightAtmosphere` owns one reused room-sized beam and floor-lifetime caches; no activation keys/UI remain. `GroundMist` is automatic and independent of beam/corridor visibility. Do not conflate atmospheric mist with logical fog of war.
- Preserve texture-keyed sprite sampling, event-driven terrain fog refresh, static geometry/material reuse and dirty atmosphere-mask uploads. Avoid per-frame image readback, decompression, terrain scans or mesh rebuilds. In-place fog edits at an unchanged player tile require the existing explicit refresh contract.
- Current checks cover 48 validation scripts. Music restart playback timing failed once and passed isolated rerun; report this flake honestly. Headless cleanup warnings and host-specific certificate/shader-cache errors are documented, not blanket permission to ignore errors.
- Target actual 1920x1080 and stable frame times. Short idle GPU checks show headroom, but existing action-frame spikes and variable latest captures mean sustained 60 FPS is not certified. Do not remove detail or alter gameplay on speculative performance grounds.

## Checkpoint 4 — Pokémon presentation and QoL (2026-10-28)

- Branch `Midterm`; checkpoint message: `Checkpoint 4. Most systems complete and replaced sprites with Pokemon. Cleared some bugs remaining from checkpoint 3 such as stairs collision.` Read the newest handoff sections for final behavior; earlier 2×2 boss previews and Swing-sheet descriptions are superseded below.
- Held cardinal movement repeats after 0.24s, then at 0.08s with 3× action presentation speed shared by the acting characters. Release, blocked movement, transitions, death and cancellation restore 1×. Preserve turn consumption, sequential enemy actions and authoritative input locks. Idle and defeat clocks stay independent of this acceleration.
- Pokémon artwork lives only in `assets/sprites/pokemon/{Chimchar,Stunky,Drapion}/`. Preserve original PNG pixels, XML, offsets and shadows; retain `assets/sprites/source/` and placeholder scenes/art as fallback. ZIP downloads stay local/ignored; do not commit duplicate archives or generated `.godot/` artifacts. XML is explicitly included by the export preset; no exports were regenerated.
- Chimchar visually replaces player/swordsman, Stunky replaces skeleton, Drapion replaces minotaur. Internal class names, player HP20/damage3, enemy HP6/damage2, boss HP30/damage18, lifesteal, footprint, pathfinding and dungeon generation remain authoritative. No typing, moves, abilities, evolution, party or selection mechanics were introduced.
- `PokemonSpriteProfile` and `config/pokemon_*.tres` configure directory, display name, scale, anchoring, clip mapping and defeat blink timing. `PokemonSpriteLibrary` caches XML timing, cardinal atlas frames, body markers and opacity metadata once per species/clip set. `pokemon_character_visual.gd` extends CharacterVisual. Add species through profiles/assets rather than species-specific animation code. Missing ordinary clips use existing fallback; optional Faint is discovered automatically.
- Use native rows South0/East2/North4/West6, never mirrored/diagonal frames. Species/clip dimensions and frame durations come from XML. Preserve nearest filtering, aspect ratio, fixed canvas-space ground reference and the larger Drapion scale without changing gameplay occupancy. Body offset markers establish the reference; pinning the body every frame destroys authored hops/lunges. Offset images are metadata, never movement instructions; PMD shadows remain unused in favor of existing shadows.
- Native Idle holds authored timing and bob/jump; consecutive Walk steps retain their animation clock. Attack uses the existing action presentation/completion signal and source duration. Do not add the old procedural leap on flat native attacks or apply damage from animation frames. Surviving Hurt returns to the appropriate rest pose (including boss Charge); damage remains independent of visuals.
- AttackLeap owns native attack world transforms. Ramp-origin attacks follow authoritative source/target heights, rising/descending up to 45 degrees and flattening at exit buffers; retain flat-source behavior exactly. Surface clearance uses cached opaque bounds and cached authored tread envelope, with camera-ray movement and perspective size compensation. Ordinary poses receive this exact correction only on camera-facing stair treads; side/back-facing paths retain their prior behavior. This fixes visual stair intersection, not gameplay collision/topology. Standard generation still excludes uphill DOWN ramps.
- Drapion keeps charge → attack → one-turn Idle recharge. The attack warns **two tiles in a straight line beyond its front edge**, with a frozen direction/lane through charge; horizontal aim chooses the nearer row of the fixed 1×2 footprint. The logical `Swing` animation action maps to **Strike**, not Swing: 72×88, ten frames, 27/60s. Charge is 48×40, ten frames, 20/60s loop. Preserve one 18-damage event, targeting, footprint and native artwork motion; no extra leap or new move mechanics.
- Enemy defeat uses optional Faint (Stunky: 4 frames, 34/60s), or last Hurt frame (Drapion has no Faint), rapidly blinking at 0.075s intervals for at least 0.8s before disappearing. Main removes regular enemies from live occupancy immediately, retains them only in `retiring_enemies` for visuals, and preserves normal healing/remaining turns. Defeat completion/cancellation is separate from action completion; reset must release awaiters without reviving stale work. Blink toggles the sprite child while parent visibility stays fog-owned.
- Boss victory locks gameplay immediately, then waits for blink disappearance and the finishing player presentation before **Demo Complete**. Recheck generation/owner/disposed/completed state after awaits; restart during defeat must never show a stale overlay. Player defeat behavior remains unchanged.
- Dialogue resolves `{character}`, `{enemy}`, `{actor}`, `{target}` and `{amount}` from live actor profiles (Chimchar/Stunky/Drapion now). Each enemy resolves its own name; history stores resolved names at event time. Do not restore hardcoded placeholder names or add selectable/mixed-species spawning mechanics without a separate request. Rename the dungeon in the Demo root Inspector's **Dungeon Name**, or the shared exported default at `scripts/core/main.gd:6`; current name remains Demo Cave by user choice.
- Validation: 48/48 scripts have final PASS results after stair/name fixes; the final Strike-only profile change passed four focused tests (Drapion swing, species frames/anchoring, boss, defeat lifecycle). Normal 1920×1080 captures cover native motion, visibility/shadows, ramp attacks/ordinary front stair poses, four-direction Strike and defeat. Flat player/Stunky attack traces matched 168 samples. Deterministic completion helpers control action/defeat/cancellation; capture helpers may force diagnostic draws to avoid inactive-window waits. Consult handoff for exact runs and initial failures corrected before passing reruns.
- No sustained 60 FPS certification: latest native movement p95 was about 22.87ms on Apple M1 Pro; captures/readback are not benchmarks. Preserve current detail rather than changing gameplay or terrain speculatively. Existing certificate/shutdown resource warnings and historical music flake remain documented.
- Compatibility caveat: local editor/imports used Godot **4.7.2** and `project.godot` currently declares feature version `4.7`; source APIs appear available in 4.4, but 4.4.1 requires a fresh import, full regressions and GPU checks before certification. Do not silently call 4.7-only validation proof of 4.4.1 compatibility. Import descriptors are source settings; `.godot/` caches are machine-local. Preserve `.uid` files for scripts/resources across PCs.

## Boss footprint correction (2026-10-28)

- Current user-authorized Drapion gameplay footprint is **one tile at grid_position**, superseding Checkpoint 4's historical fixed 1x2 and nearer-row rules. Preserve the same large sprite scale, offsets, profile, authored motion and assets.
- Charge/Strike still threatens two cells straight forward from that single tile; no lower-body offset or alternate horizontal row remains. Preserve HP30, damage18, frozen warning/direction, charge/attack/one-turn recharge, greedy movement and defeat lifecycle. Occupancy, melee targeting and traversal use the existing footprint API, not sprite dimensions.

## Condensed presentation Demo (2026-10-28)

- Current Demo is two exploration floors followed by the boss on Floor 3 (`GameModeConfig.DEMO_FINAL_FLOOR=3`). This supersedes historical Floor-5 descriptions for this iteration. Infinite/Limit modes remain unchanged. Tests and capture helpers should use the shared final-floor constant; keep Demo subtitle keys consistent.

## Assignment 5 — Week 10 framework progress (2026-11-05)

This section supersedes undecided roster/input/stat assumptions in the plan below. Only the framework described here has shipped; move execution, typing, damage calculations, stat stages, PP spending, selection and unlocks remain pending.

- **Confirmed starters:** Chimchar, Piplup and Turtwig. Original Piplup/Turtwig artwork is extracted into `assets/sprites/pokemon/{Piplup,Turtwig}/`, 103 source files per species, including XML, animation, offset and shadow sheets. Extracted files were byte-verified against the supplied ZIPs and imported on Godot 4.4.1. ZIPs remain local/ignored. New species have not yet been wired to playable characters or visual profiles; preserve original pixels and XML contracts when integrating them.
- **Reusable stats:** `scripts/combat/pokemon_species_data.gd` defines `PokemonSpeciesData`; `config/species/{chimchar,piplup,turtwig,stunky}.tres` store shared species identity, fixed level and authored final battle stats. These are user-supplied PMD-style battle values, not mainline base stats requiring IV/EV/nature calculations. Changing level alone does not recalculate them. Keep current HP, remaining PP and temporary stat stages per actor, separate from shared Resources. No XP or leveling system is implemented.

| Species | Level | HP | Atk | Sp Atk | Def | Sp Def |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Chimchar | 20 | 76 | 39 | 38 | 35 | 38 |
| Piplup | 20 | 80 | 40 | 42 | 36 | 35 |
| Turtwig | 20 | 67 | 43 | 43 | 41 | 41 |
| Stunky | 1 | 42 | 21 | 20 | 18 | 22 |

- **Integration boundary:** species resources load with the exact configured values but are not bound to live combat. Existing player/enemy HP, fixed damage and placeholder levels remain authoritative until deliberately replaced. Drapion has no new species stats yet. Plan the species/battle-state foundation, then starter selection, then one complete move path before expanding combat.
- **Move HUD:** the shared HUD contains a left-side box with exactly four rows. Each begins with a boxed-letter Unicode key symbol (🆄 🅸 🅾 🅿), then type icon, move name and right-aligned current/max PP. Empty slots retain their key symbol and a dash. Labels derive from Input Map actions `move_slot_1` through `move_slot_4`, bound to physical U/I/O/P; there is no player remapping UI or execution handler. Boxed glyph appearance uses platform font fallback.
- **Hover details:** populated rows show a small box containing move name, type/category icons and labels, supplied damage/power text and a wrapped description of range and affected tiles. Rows are not clickable buttons; the tooltip ignores mouse input and hides on exit/panel hide. Preserve keyboard-driven gameplay. Distinguish move power from target-dependent damage.
- **Display ownership:** `scripts/ui/move_display_data.gd` is presentation data only; `move_panel.gd` accepts a typed array through `hud.move_panel.set_moves(entries)`. Combat must eventually supply updates; the panel never calculates hits, spends PP or schedules turns. No live moves are assigned yet, so gameplay shows empty slots. Ember in `tests/validate_move_panel.gd` is a synthetic display fixture, not an implemented move. Original SVG icons cover Normal/Fire/Water/Grass and Physical/Special/Status; explicit texture overrides are supported, other types use abbreviated text fallback.
- **Validation:** Godot 4.4.1 headless imports, focused move-panel/HUD tests and exact species-resource checks passed during implementation. Normal Forward+ 1920x1080 synthetic HUD captures verified layout/icons/wrapping; capture via `validate_move_panel.gd -- --capture`. This does not certify dungeon-background readability, full new-species motion or performance. Existing certificate/editor-settings access and HUD shutdown warnings remain documented in the handoff. No fresh full-regression or sustained-60 claim is implied.

## Assignment 5 — Per-actor battle state (2026-11-05)

This supersedes the framework section's unbound-stat integration boundary. Only step 1 of the next implementation sequence is authorized/completed here; starter selection and subsequent systems await user direction.

- `PokemonBattleState` owns per-actor health, runtime level, exact copied battle stats and independent empty PP/stage containers. Shared species resources remain read-only. Stat-changing moves and stage effects remain deferred.
- Player and regular-enemy scenes now bind Chimchar (HP76/level20) and Stunky (HP42/level1, restored after the temporary HP7 playtest). Existing `health` and `level` APIs delegate to battle state; health object identity stays stable for HUD/death subscriptions. `maximum_hp` reports species HP or the legacy exported fallback when species is absent.
- Fresh runs reset player battle state from its configured species; floor setup preserves it. New enemies initialize their own state. Piplup/Turtwig stats are supported by the same resource path, but selection and new visual profiles are not implemented. Drapion retains fallback HP30/damage18 with no invented species stats.
- Damage remains fixed (player3/enemy2/boss18), and lifesteal remains active pending later steps. Higher live HP intentionally changes fight length; this foundation is not a balanced combat release. PP spending, move execution, typing/damage formulas, selection, unlocks and recovery changes have not shipped.
- Historical combat regressions explicitly select legacy HP/level fixtures; `validate_battle_state.gd` covers production stat binding, isolation, exact values, HUD, floor persistence and fresh reset. Consult the handoff for actual validation results and engine version.

## Capture consolidation and pending asset cleanup (2026-11-05)

- Sixteen capture scripts are now five scenario-driven entry points: `capture_characters.gd`, `capture_ramps.gd`, `capture_environment.gd`, `capture_atmosphere.gd`, `capture_visibility.gd`, with shared `capture_support.gd`. Commands/options and old-to-new scenario mapping are in `tests/README.md`. Historical capture filenames below/in the handoff refer to the superseded entry points; the scenarios remain available. Keep GPU readback assertions; headless checks cannot replace them.
- Chimchar remains the configured runtime default, and the player scene now has an initial Chimchar Idle atlas texture instead of the swordsman texture. Starter selection remains pending. Legacy fallback art/loading remains until approved removal.
- `docs/LEGACY_ASSET_CLEANUP_REVIEW.md` lists 68 legacy asset files and three extraction-related files proposed for deletion, plus dependent code/test updates. **Do not delete those assets until the user reviews/approves that list.** Active Midterm dungeon/boss music and all Pokémon source art stay. This user-requested review precedes any exception to the earlier fallback/source-preservation instructions.

## Demo starter selection (2026-11-08)

- This supersedes earlier pending-selection statements. Default startup and `demo_build` enter `scenes/ui/demo_start.tscn`: choose Chimchar/Piplup/Turtwig immediately -> shared inherited Demo gameplay. There is no extra Start screen and no function-key shortcut required. Direct gameplay scenes still work independently; Infinite/Limit configurations are preserved. Do not duplicate gameplay to add starters.
- Direct root-scene launches of `demo_main.tscn` also redirect to selection before starting a run. Main checks Demo mode plus `SceneTree.current_scene == self`; the selected gameplay child does not redirect. This covers running the editor's current Demo scene as well as default project startup. Manually instantiated diagnostic fixtures and Infinite/Limit entry scenes retain their existing paths. Test the real `SceneTree.change_scene_to_file()` path when changing startup, not just `instantiate()`.
- `scripts/ui/demo_start.gd` assigns species data and sprite profile before adding gameplay to the tree. The chosen species controls stats, name and artwork together. Floor transitions retain it; R/fresh-run reset restores the same starter. No gameplay actors/turns exist while choosing. Standard Buttons support mouse, keyboard UI navigation and acceptance; move HUD rows remain hover-only.
- Selection portraits normalize cached opaque Idle bounds to a shared 96px visible height/baseline; this menu-only AtlasTexture view preserves source pixels/aspect ratio and gameplay scale. Optional root **Menu Music** accepts a future track (currently empty); the scene-owned player repeats only while choosing and stops before dungeon playback. Keep menu and dungeon tracks from overlapping; no placeholder track is assigned in production.
- A/D (existing move actions) and arrow keys navigate the three choices with wrapping; Enter/Space confirm. Mouse hover over a card focuses its option. Only the focused portrait loops native south Walk using XML timing; others show Idle. `starter_portrait.gd` uses cached frames, one Idle-calibrated scale/ground reference and a stationary Control rectangle, retaining authored bob without forward movement or per-frame resizing/readback. Stop preview processing when entering gameplay. Portrait sizing above now uses this fixed draw reference rather than per-frame crops.
- Menu Music is now assigned to `assets/audio/music/character_select_menu.ogg` (2026-11-08), superseding the earlier empty-track note. Godot import uses loop=true, loop_offset=0 seconds; stop/clear selection playback before starting dungeon music. Preserve the original audio source.
- `config/pokemon_{piplup,turtwig}.tres` use Chimchar's scale (0.04), body-to-ground (8) and default animation mappings. Only identity/directory differs; native frame dimensions/timing/markers come from each species' XML through existing caches. Preserve artwork, cardinal rows, authored motion and logical occupancy.
- Native animation sheets must use lossless import without mipmaps. Chimchar Idle's direct scene reference exposed automatic 3D import conversion to lossy VRAM/mipmapped texture, altering its palette while Attack stayed lossless. Its import now explicitly uses `compress/mode=0`, `mipmaps/generate=false`, `detect_3d/compress_to=0`. Original PNGs remain untouched. `validate_pokemon_sprites.gd` rejects compressed/mipmapped sheets across all configured clips/species; do not fix palette issues with tint or lighting changes.
- Validation ownership: `validate_starter_selection.gd` covers menu/species/HUD/names/floor/restart/death behavior; `validate_pokemon_sprites.gd` now covers all five species' native frames/anchoring/timing. Default runner: 13 checks; full: 49. Consult the newest handoff for actual results and normal-render captures. Move execution, typing, damage formulas and PP spending remain pending.

## Initial move balance plan (2026-11-08)

- User restored Stunky to HP42; starter stats and Stunky's other stats stay unchanged. Target pacing against a fresh Stunky: Space basic 3–4 hits, initial physical move 2–3 hits, future projectile approximately 1–2 hits accounting for range.
- Confirmed first moves: Chimchar Scratch (Normal/Physical/power6/PP28), Piplup Pound (Normal/Physical/power6/PP27), Turtwig Tackle (Normal/Physical/power6/PP30). Basic attacks are PP-free; both action kinds consume one turn.
- This supersedes the earlier planned mainline core formula: start from the user's approximate Explorers of Sky expression `0.66*offense + 0.6*power + 0.5*attacker_level - 0.56*defense + 4.53`. Physical uses Atk/Def; future special moves use Sp Atk/Sp Def through the same calculator. Read stats through central effective-stat accessors so future stage effects can be added there; do not implement stage-changing moves yet. Basics use 70% of a neutral power6 physical calculation, excluding STAB/effectiveness.
- `docs/combat_balance.md` contains actual stats and requested pre-finalization estimates. Unscaled basics and moves both defeat HP42 Stunky in 2 hits. Shared scalar0.6 is a proposal giving basic damage14/14/15 (3 hits each) and move damage20/21/22 (3/2/2 hits) for Chimchar/Piplup/Turtwig, rounding once at the end. Coefficients, rounding and enemy attack policy await discussion; no new damage calculation, PP spending or move execution has shipped yet. Runtime damage remains fixed until integration is completed and tested.

## Initial Pokémon moves implemented (2026-11-08)

- This supersedes the preceding linear-formula proposal and pending-execution notes. `PokemonMoveData` and `config/moves/{scratch,pound,tackle}.tres` define the three Normal/Physical/power6 moves with PP28/27/30. Species `starting_moves` assigns the correct move to the first of at most four slots. Existing U (`move_slot_1`) executes it immediately in the facing direction; I/O/P remain empty. Space stays a separate PP-free basic attack. No Input Map or movement/skip-turn bindings were changed.
- `PokemonDamage` uses the user-supplied logarithmic formula `(153/256)*(A+P)-D/2+50*ln(10*(L+(A-D)/8)+500)-311`, clamping raw damage to1, applying modifiers and rounding once at the end. Basics use physical power1 with multiplier0.5 and no STAB/effectiveness; no 0.6/0.7 multipliers, randomness or criticals. Moves support STAB1.5 and a type-effectiveness modifier; a complete type chart is not implemented yet. Category selects physical Atk/Def or special Sp Atk/Sp Def independently of targeting.
- Damage reads `PokemonBattleState.get_effective_stat()` so future stages have one integration point. Stage-changing moves/effects and projectiles remain unimplemented. Move data includes range and targeting; unsupported execution patterns reject without PP loss. Main retains authoritative traversal/occupancy/damage/round lifecycle; native attack animations supply presentation only.
- One accepted U use spends one PP and one turn, including wall/empty misses. Zero PP, empty slots, echoes/releases and authoritative input locks do not spend PP or turns. Remaining PP is actor-owned, survives floors and is restored on fresh-run/R reset. `moves_changed` refreshes the existing four-row HUD and hover details. No shared species/move resource is mutated during a run.
- Stats are unchanged, StunkyHP42. Against Stunky, Chimchar/Piplup/Turtwig basics deal17/17/18 (3 hits), moves36/37/39 (2 hits). Configured Stunky basics now deal1 against these starters. Unconfigured actors retain their exported damage fallback, including Drapion damage18; boss defense remains placeholder1, so incoming player stat damage needs later boss balancing. Do not invent boss species stats. See `docs/combat_balance.md` and the newest handoff.
- `validate_pokemon_moves.gd` owns formula/modifier/effective-stat, PP/input/turn, four-direction/ramp, HUD and restart/floor/death/boss-victory coverage. Default runner now has14 checks; full suite50. See actual final results in the handoff; do not infer performance certification from screenshots/headless checks.

## Scratch presentation and floating damage (2026-11-08)

- `PokemonMoveData.animation_action` defaults to Attack. Scratch requests Scratch, which Chimchar's profile maps to native Strike (64x72, ten frames, 22/60s); its ordinary Attack mapping remains unchanged. Pound/Tackle keep Attack. Player prepares the requested action immediately before AttackLeap starts. Native visuals retain the semantic Attack action/one completion clock while selecting the configured clip and XML ramp timings. Finish/cancel restores ordinary Attack; a missing move clip falls back to Attack. Do not globally replace Chimchar Attack or schedule damage from Strike frames.
- `EntityHealth.damaged(amount)` reports actual clamped HP loss once, before death handling. `DamageNumbers` in the existing HUD observes player, regular enemies and boss; it draws outlined `-amount` labels above cached visible head bounds, rising48px/fading over0.8s. Zero/negative damage, healing, reset and invincibility produce no numbers. These are independent, nonblocking UI effects; no gameplay/input/fog state is mutated.
- Numbers respect actor-root fog visibility, not sprite-child defeat blinking. Weak actor references, detach checks and health-signal cleanup prevent stale actor/transform access. Fresh runs/floor replacement clear popups; generic round cancellation leaves lethal boss feedback intact. No per-frame image readback, resource loading, terrain scans or animation-speed coupling.
- Focused ownership: `validate_pokemon_moves` tests move-only clip timing/cardinal frames/ramps and the next basic attack; `validate_pokemon_sprites` covers Strike/source fallback; `validate_damage_numbers` covers health loss, rise/fade, fog/blink, actor removal and lifecycle cleanup. Default runner15/full51 scripts; see newest handoff for final results and normal-render evidence.

## Current stage duration and combat messages (2026-11-08)

- Supersedes floor-long stages: one five-turn timer per actor covers the entire stage stack. Another status application stacks/clamps and refreshes it, including capped attempts. Exclude the application round; expire after five subsequent completed rounds. Reset all stages together and log the Pokemon's stats returned to normal once. Tick living player/enemies/boss only at validated round completion, regardless of fog; no idle/rejected/cancelled-round ticking. Floors/new actors/fresh runs reset silently.
- Move-use messages precede effects: Pokemon used Move, then target took actual damage or Pokemon's Attack/Defense/etc. was reduced/increased. Growl emits one stat line per target. Basic attacks keep their existing wording. Capped attempts log refresh without a false stage change; no-target moves log no effect. Existing arrows trigger only real nonzero changes; expiry is dialogue only.
- Godot4.4.1 full56/56 PASS; focused owner `validate_status_duration`, default runner20/full56. Recheck generation after expiry signals before continuing/unlocking. See newest handoff for logs and normal-render dialogue captures.

## Current status moves and stat stages (2026-11-08)

- Status presentation now uses move-specific actions: Leer -> Chimchar Shoot, Growl -> Piplup Shoot, Withdraw -> Turtwig Withdraw. Preserve native XML timing/cardinal frames and the separate U/Space mappings. Four focused clip/combat checks and normal-render captures passed on Godot4.4.1; see newest handoff.

- I now executes Leer (Chimchar: Normal/Status/27PP/adjacent Defense-1), Growl (Piplup: Normal/Status/20PP/all enemies in the same procedural room/Attack-1), or Withdraw (Turtwig: Water/Status/16PP/self Defense+1). U's physical move, O/P empty slots, Space and J remain unchanged. Status misses/capped effects spend one PP and turn; zero PP/locks do neither. Corridors have no Growl room targets. No direct damage.
- Battle-state stages are independent per actor, additive and clamped -10..10. Effective stats floor original base times the supplied offensive/defensive lookup numerator/256, centrally before the unchanged damage formula. No expiry/base-stat mutation. Reset stages on floor replacement/new instance/fresh run; preserve player HP/PP across floors. Universal accessor supports all actors; Drapion's unconfigured scripted charge retains its existing fixed18 fallback, with no invented boss stats.
- Reuse `StatChangeEffect` for actual nonzero stage changes: green up/red down above cached sprite bounds. Preserve the existing Drapion charge arrow path. Effects do not block turns, respect actor fog visibility, and remain separate from stage state; no effect for a capped/no-target change.
- Godot4.4.1 full55/55 PASS; focused owner `validate_status_moves`, default runner19/full55. Normal1920x1080 captures inspected for all starters/boss. See newest handoff for logs and the fixed-charge limitation.

## Recovery pacing and repeat enemy spawns (2026-11-08)

- Current respawn grace period is **30 completed enemy-free turns every cycle**, superseding ten-turn descriptions below. Exclude the clearing turn; no-safe-location retries also wait30. `validate_repopulation` verifies both first/repeated30-turn boundaries on Godot4.4.1.

- Supersedes the initial five-turn healing delay: first HP after 15 completed peaceful walking/waiting turns, then every five. Attacks/damage/floor changes/fresh runs reset the initial delay. `recovery_initial_turns` and `recovery_turns_per_hp` configure these values. Existing J visibility blocking, 5x wait and no kill/PP recovery remain.
- Standard exploration floors still start with three enemies. All live enemies, including fogged ones, act once per accepted player turn. After clearing regular enemies, exclude the killing turn and count ten completed empty turns, then spawn one fresh Stunky through the shared actor setup path. Repeat after each clear; newly spawned actors first act next round. No real-time or blocked-input counting.
- `EnemyRepopulation` owns the timer and independent RNG. Only hidden, reachable room FLOOR tiles outside the player's room qualify; exclude corridors, stairs, ramps/transition reservations and occupancy. Use shared traversal for reachability, not physics. No candidates: reported deferral and retry after ten more turns. Reset on floor/fresh run/cancellation; exempt boss arena, benchmark and elevation fixtures. Preserve initial generation RNG and counts.
- Focused owners: `validate_recovery`, `validate_repopulation`, sequential and visibility checks. Godot4.4.1 full regression54/54 PASS; default runner18/full54. See newest handoff for logs and limits.

## Current waiting and recovery (2026-11-08)

- J/`wait_turn` consumes one stationary, PP-free turn. Holding repeats after 0.24s at 5x presentation/0.048s repeat intervals through the existing sequential enemy phase. Visible enemies block the key entirely. Use current `DungeonData.is_bright()` regular-enemy positions/boss footprint, not discovery history or camera visibility. Reveal during a phase immediately stops held waiting/restores 1x while the accepted round finishes normally; a new press is required afterward. Existing held movement stays 3x.
- Production recovery replaces kill healing: 1 HP per 5 completed walking/waiting turns. Attacks or actual damage reset progress; rejected/blocked actions do not advance it. Reset progress on floors/fresh runs. Damage serial and generation tokens prevent delayed healing from damaged/cancelled rounds. Max HP caps healing; no PP recovery/sleep animation. `Main.recovery_turns_per_hp` is configurable; legacy tests explicitly opt into historical kill healing, production defaults 0.
- `validate_recovery.gd` owns these contracts; default runner: 17/full: 53. See the newest handoff for validation results and limits.

## Current enemy combat update (2026-11-08)

- Supersedes historical level-1/basic-only Stunky descriptions: level15, HP42, Attack21, Defense18, Sp. Atk20, Sp. Def22. Starter resources remain unchanged. Stunky starts with Scratch (Normal/Physical/power6/PP28), not Tackle.
- `EnemyAttackPolicy` and `config/enemy_melee_attack_policy.tres` choose 95% Scratch/5% basic only inside an accepted existing melee attack. Use per-actor battle-state PP and a local enemy RNG; movement/blocked/dead actions do not roll or spend. Exhausted Scratch always falls back to basic without rolling; PP never goes negative. No restoration or additional moves.
- Both branches use centralized `PokemonDamage` and `PokemonBattleState.get_effective_stat()`. Scratch damage against Chimchar/Piplup/Turtwig is10/10/7; basic power1 with0.5 multiplier is4/3/2. Preserve traversal, pursuit, round order and per-round attack limits. The policy is reusable; production Drapion has no new moves/stats or behavior changes.
- Godot4.4.1: all52 validation scripts have final PASS results (initial full51/52, legacy sprite fixture corrected and isolated rerun passed). `validate_enemy_moves` owns selection/PP/attack-only RNG coverage; default runner16/full52. See the newest handoff section for logs, known warnings and limits.

## Week 10 Pokémon systems plan (2026-10-30)

This section records the current design and intended roadmap, **not implemented or validated behavior**. It authorizes the planned selection, moves, typing and stat systems beyond Checkpoint 4's presentation-only scope. Preserve existing gameplay contracts until their replacements are implemented and tested; do not treat proposals below as completed features.

- **Schedule and focus:** approximately four weeks total, targeting complete gameplay logic in Week 1 and the remaining three weeks for move particles, presentation, balancing and fixes. General graphics refinement is other groupmates' work. Favor a small shared move implementation over bespoke move mechanics so the elemental effects can be the class showcase.
- **Run entry and roster:** basic Start menu -> select one of three player Pokémon -> dungeon. Expand beyond Chimchar with water and grass choices; exact species remain undecided. Add two regular enemy species with their own moves alongside Stunky. Use configurable species/move data and the existing shared gameplay scenes; preserve original artwork and presentation contracts.
- **No XP or leveling progression:** omit XP entirely. Configure fixed levels independently for players, regular enemies and bosses, tuning them through playtesting. Species data includes types, HP, Atk, Sp Atk, Def and Sp Def, based on a consistent mainline generation/source such as Serebii. Distinguish base stats from calculated battle stats.
- **Damage:** use the standard mainline core damage formula with fixed level, move power, physical Atk/Def or special Sp Atk/Sp Def, same-type attack bonus and type effectiveness (including dual types and immunity). Damage should be intuitive, with useful effectiveness feedback. Exact rounding, random damage rolls and accuracy policy still need settling; critical hits and secondary effects are deferred for the initial implementation. Do not imply exact Mystery Dungeon combat replication or add abilities, held items or other unrelated battle systems.
- **Starting moves and stat changes:** each player starts with two moves: Scratch/Tackle-style physical damage and a stat-changing move such as Leer or Growl. Implement temporary stat stages before status moves so they actually affect damage; no requirement to make these moves optimal in ordinary encounters. Full status conditions such as poison, burn, sleep and paralysis are outside the initial scope. Stage limits, persistence/reset rules and exact starting moves remain to be finalized.
- **Move UI and input:** show move name, assigned key and remaining/max PP in a bar on the left. Bind through configurable input actions; final keys are undecided. Whether the existing Space attack becomes a PP-limited starting move, and what fallback exists when all PP is exhausted, remain open decisions.
- **Floor 3 unlock:** automatically teach each starter an elemental move on entering Floor 3, before combat resumes. Current choices are Ember, Razor Leaf and a water projectile (Bubble preferred provisionally; exact water move remains open). This replaces the earlier piercing Vine Whip and three-cell Flame Wheel concepts. All three use one shared straight projectile pattern: up to four tiles in the facing direction, stopping at the first wall or enemy and damaging one enemy once. Ember/water use special damage; Razor Leaf uses physical damage. Differentiate them primarily through fire, bubble/water and leaf effects, with configurable power/PP. Rendering never determines hits or damage; collision/targeting must use authoritative grid and elevation rules, not physics or particle contacts.
- **PP and recovery:** no PP recovery between floors; remaining PP carries through the run. Passive healing through peaceful turns is the preferred replacement for universal lifesteal, but the exact rate and interruption rules are not finalized. Walking and a dedicated stationary wait action should support recovery; waiting is not attacking in place. Proposed held waiting accelerates action presentation to 5x while preserving normal sequential enemy turns and authoritative locks. Optional sleep sprites after extended waiting are presentation only. Safe interruption behavior, healing counters and floor-reset policy must be specified and tested before implementation; the previously suggested five-turn/1-HP rule is provisional.
- **Dungeon length and bosses:** the final demo has no imposed time limit. Five floors are a starting playtest proposal; longer runs up to ten floors are allowed if enjoyable. Replayability and a satisfying complete run take priority over floor count. The current three-floor implementation remains until changed deliberately through shared configuration. Drapion remains the existing boss; replacing it or using it as a prelude to a larger final boss is undecided. Do not add a second boss by assumption.
- **Implementation order:** species/move data and damage -> stat stages -> shared move execution, targeting and PP -> selection/menu/HUD -> enemy roster and move behavior -> Floor 3 unlock, recovery/waiting and run progression -> full-run regression and balancing. Establish one complete player/enemy/move path before populating the roster. Use placeholder effects during logic work; expose deterministic presentation completion/cancellation for later particles.
- **Validation:** cover physical/special damage and type matchups, stat changes, PP spending, projectile range/blocking, enemy turns, selection and fresh-run reset, Floor 3 unlock exactly once per run, cross-floor HP/PP, waiting/recovery and restart/death/transition cancellation. Preserve single-tile boss occupancy, warning/charge/recharge and defeat lifecycle unless explicitly redesigned. Run shared-system regressions and update the handoff as systems actually ship; particle polish requires normal-render checks beyond headless logic tests.


# Superseded AGENTS.md before accepted-state audit (2026-12-02)

Historical instructions only; current AGENTS.md takes precedence. Values and status claims below may be obsolete.

# AGENTS.md — Visual AI Dungeon Project

## Start here

This project targets Godot **4.4.1** and GDScript: a 2.5D Mystery Dungeon crawler with authoritative 2D grid gameplay and 3D presentation. Assignment 6 starts from the implemented Assignment 5 baseline. Inspect relevant source and scene overrides; historical documents can be stale.

Read only the relevant sections of [docs/CODEX_HANDOFF.md](docs/CODEX_HANDOFF.md) for system details, configuration and evidence. Older checkpoints and the partially implemented Week 10 roadmap are preserved in [docs/AGENTS_CHECKPOINT_ARCHIVE.md](docs/AGENTS_CHECKPOINT_ARCHIVE.md); they are historical context, not active instructions. Follow the efficiency and testing policy below over historical testing guidance.

Prioritize working, maintainable, targeted changes. Do not add unrelated systems or runtime AI services. Assignment 6 features require user direction; do not assume unfinished roadmap proposals are implemented or newly requested.

## Loading screen (2026-12-01)

- Floor loads take seconds (the user timed ~5.7 s per floor change), during which the screen used to sit black and still. Now every floor load that goes through `Main._begin_floor_introduction()` (stairs, R restart, starter selection, tutorial) shows `LoadingIndicator` (`scripts/ui/loading_indicator.gd`, a child of `FloorIntroduction` between its black overlay and the title): Pikachu's Head animation (8 poses of `Head-Anim.png`, one crop for all, nearest-filtered at 5x) cycled every 0.11 s of real time, a progress bar and, under it, the floor being loaded (`Main.loading_caption()`: "Floor 3", "Floor 5 - Cavern Depths" from `floor_subtitles`, or "Tutorial"). It replaces the floor title card (user request, 2026-12-01): after the load the screen itself fades to the floor (`FloorIntroduction.fade_out_loading()`, `fade_from_black_duration`), so the dungeon name and the arena title hold (`final_floor_text_hold_duration`) no longer show when the screen is used. Stage names are still passed to `set_progress()` but not displayed.
- `load_test_floor()` pauses only while `_loading_animated`: after generation, then `DungeonRenderer.render_dungeon_staged()` (same stages as `render_dungeon()`, which is now split into `_render_structure`, `_render_cave_background`, `_render_out_of_bounds_terrain`, `_render_stones`, foliage, `_render_finish*`), with `OutOfBoundsFoliage.populate()` pausing between its placement passes through `load_progress`. Each pause updates the screen and awaits one frame. After the load, presentation updates resume behind the screen, which stays up two more frames (GPU upload of the new view hidden behind it) and at least `Main.loading_minimum_seconds` (0.8), then fades. Headless (non-animated) runs keep the old title card (`reveal()`). `render_dungeon()` and synchronous `load_test_floor()` calls behave exactly as before.
- While the floor is loading, R is ignored (it would start a second load) and `Main._process` skips `update_presentation()` (the floor is half built). `get_entity_world_position()` returns flat ground before any floor exists (first loading frames). Headless runs load in one go unless `Main.force_animated_loading`; `Main.animated_loading` turns the screen off. Owner check `validate_loading_screen` (forced on: new run and stairs, several frames, forward-only progress, restart ignored, minimum time, staged floor identical to the one-go render). Appearance checked in a private windowed render.
## Summer floor moods (2026-12-01)

- User request, approved from private prototype renders: Floor 1 = morning, Floor 2 = golden hour (`DungeonRenderer.floor_moods`, default "morning", "golden", "", "", "", "", repeating like the seasons; `floor_mood()`). `DungeonLighting.set_floor_mood(mood, winter)` (called by Main after each floor render, replacing `set_winter`) makes preset D show `morning_preset` (`config/lighting/morning_hd2d.tres`: higher, cooler sun) or `golden_preset` (`golden_hd2d.tres`: sun rotation (-36, -50, 0), warm sun and ambient, stronger glow; a first lower-sun version read as night) or `winter_preset`; F4 cycling unchanged.
- Particles: `shaders/summer_motes.gdshader` through a second `Snowfall` overlay (`Snowfall.set_overlay_shader()`, world-anchored, under the HUD): mode 0 pollen (sparse pale specks drifting sideways and up), mode 1 fireflies (warm dots with a soft glow, small loops, slow blink); `mood_particle_density` (live, 0 = off).

- On Final-Touchups-Alex (2026-12-02): rooms no longer have walls, so the wall torches were removed (user request). Seasons stay summer, summer, winter, winter, none, none. The morning/golden presets carry Alex's lowered brightness (x0.85: 0.884 / 0.901) and the same explicit shadow, SSAO, glow, fog and far-blur values as his spring/winter presets. Like snowfall, mood particles are off on the hidden floor that `NextFloorPreparation` builds in the background (density restored in `take()`), and `activate_prepared_floor()` refreshes them.

## Background and environment (merged from feature/spring-hd2d-background)

- Quaternius nature pack (`assets/environment/foliage/`): Public Domain Dedication, confirmed by the user (2026-11-30). The team's own tree models and textures are used with their permission.
- Merge validation (2026-11-30, Godot 4.4.1 headless full suite): plain `main` (fe471ec) already fails 34 of 86 scripts (e.g. `validate_floors` still expects 3 enemy spawns; many combat/HUD tests stop in `round_test_helper.complete_introduction`); the merge fails exactly those 34 and nothing else (56/90 PASS) after fixes found by the merge run: the foliage test now prints the runner's `PASS:` format; bridge plank decks are now cached per tile hash (`DungeonRenderer._bridge_deck`, so re-renders reuse the same floor meshes; `validate_upper_floor_variation`), and the water helper no longer leaks a mesh node on floors without streams/ponds (`validate_out_of_bounds_foliage`). Fixing main's 34 is separate work.
- Floor seasons in this merged Demo (6 floors, Drapion arena on 5-6): summer, summer, winter, winter, none, none (`DungeonRenderer.out_of_bounds_floor_seasons`). Arena floors render with `preserve_terrain`, so they have no out-of-bounds scenery anyway.

## Bridge tiles on elevated corridors (2026-11-23)

- User asked to replace the plain side of long corridors with the groupmate bridge model (`bridge_and_oob_models.7z`; OOB tiles ignored, `bridge_broken` not imported yet). `assets/environment/bridge/bridge.{obj,mtl}` is a 2-unit source tile like the modular set (SOURCE_SCALE 0.5): deck (top y 0.10) plus four corner posts and two rails along its Z axis.
- `EnvironmentGeometryPlan.bridge_tile()`: elevation-1 CORRIDOR, not a reserved transition, walkable on both ends of one axis and neither side of the other (straight run). With `DungeonRenderer.upper_corridor_bridges_enabled` (default true, plan option `bridges`), `required()` omits the WALKWAY support there and `create_bridge_tile()` draws the deck as the tile's "floor" surface (top exactly on the floor plane, so `misplaced_floor_surface` holds) and the posts/rails as purpose `bridge_rail`, accepted by `inspect_instances` only on bridge tiles. East-west runs rotate 90 degrees. The lower cave ground shows below. Corners, junctions, ramp ends and elevation-0 corridors are unchanged. Wood albedo is the MTL Kd converted linear-to-sRGB (as read raw it rendered near black). Rendering only; traversal/heights unchanged.
- Broken variant (follow-up): `bridge_broken.{obj,mtl}` (same deck, sagging rail, loose plank on the deck; `is_flipped_bridge()` turns half of them 180 degrees so the damaged rail is on either side) replaces about `upper_corridor_broken_bridge_ratio` 0.09 of bridge tiles, chosen by `DungeonRenderer.is_broken_bridge()` from a coordinate/visual-seed hash (not gameplay RNG); functionally identical. `ModularDungeonVisuals.bridge_deck_surface/top(mesh)` cache per model. Owner check `validate_bridge_tiles` (decks on the floor plane, no walkway support, ratio 0/1/default, determinism, data/RNG untouched, toggle off).
- Plank decks (follow-up, user approved from private previews): `BridgePlanks.deck()` replaces only the model's flat deck with `bridge_plank_count` 7 boards across the bridge on two stringers, with gaps. Per-board shade/length jitter; `bridge_old_plank_ratio` 0.2 greyer/sunk boards; `bridge_broken_plank_ratio` 0.1 snapped boards with a stepped break and a see-through gap. Values come from `floor_hash(tile)`, not gameplay RNG. The middle board is always whole at full height, so the deck surface stays exactly on the floor plane. Vertex-colored material; wood tone from the drawn model's own deck material (linear-to-sRGB). `bridge_planks_enabled` restores the flat deck. User judges appearance; `validate_bridge_tiles` checks both deck kinds stay on the plane.
- Curved corners (follow-up, user approved from a standalone preview): `EnvironmentGeometryPlan.bridge_corner_tile()` is an elevation-1 CORRIDOR whose only walkable neighbors are two perpendicular elevation-1 CORRIDOR tiles (ramps/room entrances keep stone). `BridgeCorner` builds, in the bridge model's source space, an 8-plank fan around the inner corner (same old/broken plank ratios, middle plank whole so the deck top is the floor plane), two curved stringers, and rails: three model posts (`ModularDungeonVisuals.bridge_post_surface`) along an outer arc with two rail chords plus one inner post; the outer tile corner stays open. Canonical piece opens to +X/+Z and `create_bridge_corner_tile()` picks the matching quarter turn. `any_bridge_tile()` drives walkway omission and rail acceptance; `validate_wall_styles` exempts corners from the 1x1 floor check. Checked: bridge_tiles, environment_geometry, wall_styles PASS; corners found/validated on three seeds. User judges appearance.
- Junction platforms (follow-up): `bridge_platform_tile()` is an elevation-1 CORRIDOR (not reserved) whose 3 or 4 walkable neighbors are all elevation-1 CORRIDOR. `create_bridge_platform_tile()` draws the plank deck plus the bridge model's -X railing (two posts and a rail) turned to face the one closed side of a T; crossings get no railing. Ramp transitions stay stone except the upper landing (`EnvironmentGeometryPlan.upper_landing()`: the raised flat tile at the top of the stairs, index 4 of the reserved segment), which may be any bridge kind; for corners/platforms its own top stair tile counts as a connection (user request 2026-11-24). Lower landings and stair tiles are unchanged.
- Corner rail clearance (2026-11-24): the user saw Piplup clipping through corner fences. The outer rail had passed 0.39 source units from the tile centre (actors stand there; straight rails keep 0.8). `BridgeCorner.rail_radius()` now bulges the rail toward the open corner (`RAIL_BULGE` 0.45, minimum 0.84 from centre) in four sections, and `deck_radius()` widens the deck to match, clamped to the tile square. Transparency was suggested but rejected in favour of fixing the geometry. Checked: bridge_tiles, environment_geometry, wall_styles PASS; platforms validated on 10 of 29 seeds.
- Corner middle post removed (2026-11-25): Chimchar still clipped slightly on corners whose curve faces away from the camera (sides W+S and S+E). The middle outer post stood closest behind the tile centre and cut the leaning billboard's arm even shortened to 70%, so the outer curve now has only its two end posts (plus the inner post); the rail sections are unchanged. Checked in private zoomed renders of all four orientations; tests not rerun.
- Checked on Godot 4.4.1: default gameplay runner 23/23, environment_geometry, upper_platforms, cave_background, sunlight_atmosphere, rock_slopes, fog, lighting, terrain_visibility, visibility_refresh, continuous_terrain, terrain_fill PASS. Appearance from private software renders only; user judges in Forward+.

### Out-of-bounds foliage and seasons (2026-11-24, foliage branch)

- User-approved from private previews (several rounds). `OutOfBoundsFoliage` (child of `OutOfBoundsScenery`, after the stones) places trees, bushes, plants, flower patches, procedural grass tufts, stumps and fallen logs evenly (no distance fade; stones keep theirs) 0.5-14 tiles past the kept layout. Season per floor from `DungeonRenderer.out_of_bounds_floor_seasons` (default `summer`, `winter`, `none`, repeating past the end; Main sets `DungeonRenderer.floor_number` before each render). Summer: Quaternius-style low-poly OBJ models in `assets/environment/foliage/` (user to confirm the pack's source/licence, believed CC0), meadow paint on gentle terrain (`grass_amount`), about 240 trees, 130 bushes, 1600 plants, 1750 flowers in 3-7 flower patches of one color (cyan petals recolored white/yellow/pink/violet), 7300 grass tufts, 25 stumps, 13 logs. Winter: snowy trees/bushes/stumps/logs, no plants/flowers/grass, shader `snow_amount` (also on stone tops). None: bare terrain. Models' lavender "Snow" material is replaced by the ground snow color; MTL Kd is linear (converted to sRGB).
- Meadow: the terrain shader blends green/dry grass where the macro noise (`grass_scale` 0.11) forms patches on ground with normal.y above ~0.72-0.9; MultiMesh instances with COLOR.a 0 (stones) never take it. The CPU reads the same macro texture (`OutOfBoundsFoliage.meadow()`), so groves, tufts and flowers stand in the painted grass and tufts follow its dry/green tone. `GrassClump` builds six tuft variants (10-18 arching blades, 3 triangles each, dark root to light tip, some straw tips) with `shaders/grass_clump.gdshader` (double-sided, normal = tuft up axis tilted with the slope). Logs lie along the slope; tufts lean 70% with it. Tufts and flowers cast no shadows.
- Foliage is darkened by the terrain's lifted fog shade; `OutOfBoundsScenery.apply_shade()` forwards every change (it changes with the player's elevation). Near the rim (<3 tiles) nothing rises above map level (trees up to 0.25 above; shorter than 0.9 skipped). Coordinate hash of `floor_visual_seed*31 + layout_key + 77`, never generation RNG; ~0.7 s per floor in GDScript (most in grass/plant placement). Renderer settings: `out_of_bounds_foliage_enabled`, `_floor_seasons`, `_tree/_bush/_plant/_flower/_grass/_wood_density`, `_meadow_amount`, `_snow_amount`. `placements` records every instance for headless checks.
- Follow-up (user-approved from private previews, 2026-11-24): fewer objects than the first patch but more green. Terrain meadow paint widened (`meadow_low` 0.22, slope cutoff with a noise-jittered normal.y 0.58-0.76 edge and rock bumps poking through); the CPU mirror is `ground_grass()`. Approximate counts per floor: 195 trees (kept 2.5+ tiles from the dungeon and clear of water), 110 bushes, 1160 plants in clumps of 2-5 (mostly one species; a 1.8x near-dungeon boost fades by 4.5 tiles), 1300 flowers whose 7-tile map areas each use one color pair (white/blue favored), 5600 grass tufts, ~90 Quaternius rocks (mostly mossy, near the dungeon). Summer only: up to 7 ponds in natural hollows (water level just under the hollow's rim so the shore follows the terrain; lilypads, reeds, shore flowers/plants, some willows) and up to 2 winding streams that walk downhill with a meander into a pond or hollow (level never rises downstream; Quaternius pebbles on banks and in the bed). Ponds and streams are flat transparent water meshes with their own colors, re-shaded with the terrain. No mushrooms (rejected). Not test-run at the user's request; `validate_out_of_bounds_foliage` was not updated for ponds/streams.
- Checked: `validate_out_of_bounds_foliage`, `validate_out_of_bounds_stones` and `validate_out_of_bounds_scenery` PASS on Godot 4.4.1 (the latter now counts only terrain chunks among the scenery's children; it had failed since the stones commit added a child); appearance from private software renders only, GPU frame cost unmeasured (about 300k grass triangles). User judges appearance in Forward+. Pond and Floor 3 remain open.

### Winter dead trees (2026-11-30)

- User-supplied `DeadTree_1-5` (OBJ, ~3000 faces each, 9-16 model units tall) are the only trees on winter floors (kind `dead_trees`; the Quaternius snowy and dead snow trees are no longer used there, user request). Snowy bushes, stumps and logs stay. They keep their relative heights (`DEAD_TREE_SCALE` 0.19 world units per model unit, 0.8-1.15 jitter: about 1.7-3.5 tiles), stand in loose stands where the meadow pattern is strong and singly in the open, at least 2.5 tiles from the dungeon and clear of water; near-rim height limit as for trees. Their MTL named a bark texture (`C:/Bark_DeadTree.png` plus a normal map) by absolute path: those two lines were removed from the project copies so imports stay clean; the texture was supplied later and is bound in code (see Winter pines). About 80 per floor (~250k triangles). Winter has no bushes (user request); snowy stumps and logs stay.
- Snow (2026-11-30, user asked for whiter, more powdery snow): dead trees use `shaders/snowy_bark.gdshader` (plain bark plus snow on faces with world normal.y above ~0.15-0.55, edge feathered by world-space value noise; `shade` follows the terrain fog shade with the grass tufts). Terrain snow now covers all but steep faces (world normal.y 0.42-0.72 with macro-noise jitter), color (0.95, 0.96, 0.98) shared with the models' snow, smooths the rock normal under it (85%) and takes only 40% of the border fog shade so it stays white.
- Winter lighting and snow lumps (2026-11-30): `config/lighting/winter_hd2d.tres` (cool white sun, blue-grey ambient and fog tint, saturation 0.94) stands in for preset D on winter floors: `DungeonLighting.winter` (set by Main after each floor render from `DungeonRenderer.floor_season()`) makes `active_preset()` return `winter_preset` while D is selected; F4 cycling and presets A-C are unchanged. Crash fix (2026-11-30): switching the preset during a floor load fired `SunlightAtmosphere._lighting_changed()` before its `_process` had seen the new dungeon, so it re-placed the beam for the previous floor's room id and indexed past the new floor's `rooms` (`Out of bounds get index` at `_place_room`) whenever the new floor had fewer rooms. `_lighting_changed()` now refreshes its floor context first (and bounds-checks the room id). Reproduced on 5 of 30 seeds and fixed (0 of 30); sunlight_atmosphere, lighting_presets, lighting PASS. Snow lumps on the dead trees were tried and removed (user disliked the white blobs); the branch-top snow from `snowy_bark` stays. Checked in private renders only; `validate_lighting_presets` not rerun.
- Frozen ponds (2026-11-30): winter floors get up to `FROZEN_PONDS` 10 ponds (user asked for about 2.5x the first 4) from the same hollow search as summer (`_make_ponds(..., limit, gap)`, gap 0.8 tiles between winter ponds), with no lilypads, reeds or shore dressing; other foliage keeps clear of them. `shaders/pond_ice.gdshader`: opaque, double-sided (pond fans face down, so the normal is forced to world up), blue-grey ice with soft frost patches; cracks were tried and removed (user disliked them). Inspector: `DungeonRenderer` Out-of-bounds scenery > Frozen ponds (`frozen_pond_ice_color`, `_frost_amount` 0.3, `_frost_strength` 0.2: user-chosen defaults); their setters push to the current floor's ice through `OutOfBoundsFoliage.apply_ice()`, so edits in the running game's remote Inspector apply at once. Checked in private renders and a headless check of the live setter.

### Out-of-bounds stones (2026-11-24, foliage branch)

- First foliage step, user-approved from private previews ("between A and B, closer to A, with more shade variation"). `OutOfBoundsStones` (child of `OutOfBoundsScenery`) places boulders (size 0.14-0.46 world) and 2-5 rubble stones around each on a jittered 0.5 grid, only 0.45-8 tiles past the kept layout cells (the band the gameplay camera sees): more on steep ground and at the foot of the rim, clumped by noise, thinning past 5 tiles. Near the rim (<2.5 tiles) no stone rises above `ground_level - 0.04` (exact shape reach). Six displaced-icosphere shapes, flat shaded, one MultiMesh each, sharing the terrain `ShaderMaterial` so fog shade/lighting match; per-stone MultiMesh color = shade lift 0.06 +/- 0.14 and a small warm/cool shift, read by the shader as `instance_tint` (COLOR; white for terrain). Coordinate hash of `floor_visual_seed*31 + layout_key`, never gameplay RNG. Renderer settings: `out_of_bounds_stones_enabled`, `_stone_density`, `_stone_size`, `_stone_lift`, `_stone_shade_spread`, `_stone_warmth_spread`. About 370 boulders/1200 rubble and ~0.1 s per floor. `placements` records every stone for headless checks (MultiMesh readback is unavailable headless).
- Checked: `validate_out_of_bounds_stones` PASS on Godot 4.4.1. Other suites not rerun at the user's request (they inspect visually). Next foliage steps (bushes/trees, pond) await the user's review.

### Winter pines (2026-11-30)

- User-supplied `Pine_3-5` (OBJ; bark plus alpha leaf cards, 7-10 model units tall) join the dead trees on winter floors (kind `pines`, `PINE_SCALE` 0.26 world units per model unit with 0.8-1.15 jitter: about 1.5-3 tiles). About 80 per floor in loose groves where the meadow pattern is strong, 2.5+ tiles from the dungeon, clear of water; near-rim tree height limit applies. The team later supplied their textures, now in `assets/environment/foliage/textures/` (2048 px, imported VRAM-compressed with mipmaps, the normal map as a normal map): leaf cards use `shaders/snowy_pine_leaves.gdshader` with `Leaf_Pine_C.png` (color and alpha scissor) plus snow on upward-facing sprigs (normal.y 0.3-0.7) in noise clumps; the user asked for most of the needles snowed over: `DungeonRenderer.winter_pine_snow_cover` (Inspector, Out-of-bounds scenery > Winter trees, default 0.8 (user-chosen), live like the ice settings); bark uses `snowy_bark` with `textured` on (`Bark_NormalTree.png` plus its normal map, flattened under snow). The MTL texture lines (absolute `C:/` paths) stay removed; the textures are bound in code. An earlier procedural-needle stand-in was replaced. `Leaf_Pine.png` (white tint version) was not added; dead trees use the later-supplied `Bark_DeadTree.png` (pasted as a 2000 px image, saved as PNG) through `snowy_bark` with `textured`, plus `Bark_DeadTree_Normal.png`, a normal map derived from that texture's shading (blurred luminance gradients; no authored one was supplied). Checked in private renders only.

### Winter tree height range (2026-11-30)

- User found some winter trees too small (the models are mature trees). Dead trees and pines now take a height spread evenly between `DungeonRenderer.winter_tree_min_height` (default 2.0 tiles) and `winter_tree_max_height` (3.5), Inspector Out-of-bounds scenery > Winter trees, passed as foliage settings `tree_min`/`tree_max` (new floors only, not live). This replaces the per-model scales (`DEAD_TREE_SCALE`, `PINE_SCALE`, removed). Near the dungeon edge (<3 tiles) a tree that the rim height limit would shrink below the minimum is left out instead of shrunk (summer trees keep the 0.9 floor). Checked: seed 7 heights 2.01-3.5 (68 dead trees, 75 pines; previously 73/76), 3.0-3.0 when min = max; private renders.

### Winter snowfall (2026-11-30)

- Light falling snow over the screen on winter floors, modeled on Stardew Valley's drifting spring petals (user reference) at about the same frequency (~45 flakes per screen). `Snowfall` (CanvasLayer 0, child of DungeonRenderer, so it draws above the 3D scene and under the HUD, menus and floor fade) is one full-screen `ColorRect` with `shaders/snowfall.gdshader`: three depth layers of round, soft-edged flakes in varied sizes (radius ~3-11 px at 1080p, scaled with screen height), falling 28-64 px/s with a gentle sway, a pale blue-grey rim and faint shadow so they read over white ground. Each layer is a grid of cells, a hashed share of which holds one flake kept inside its cell; no CPU work per frame, no gameplay effect. `DungeonRenderer._update_snowfall()` runs at the end of every floor render (render_dungeon frees its children, so the node is recreated as needed) and shows it only on winter floors. Inspector: `DungeonRenderer` Out-of-bounds scenery > Winter snowfall (`winter_snowfall_enabled` on, `_density` 1.0, `_speed` 2.0, `_size` 1.0, `_opacity` 0.8: user-chosen defaults), live. Checked: shows on floor 2 only across 1 -> 2 -> 3 -> 2, live density update, private renders. Tests not run. World-anchored (user request): each frame `Snowfall._process()` projects last frame's screen-centre world point (camera ray at the presentation camera's `follow_distance`, i.e. the followed sprite) and accumulates its screen movement into the shader's `scroll`; layers scroll at 0.85/1.0/1.2 of it for parallax, so the snow moves with the scene as the camera follows the player. Jumps larger than half the screen (new floor) are ignored. Checked: one-tile move, middle layer scroll equals the player's tile screen motion (206 px both).

### Winter floor test scene (2026-11-30)

- `scenes/main/winter_floor_test.tscn` inherits `no_enemies_spawn.tscn` with `Main.test_start_floor = 3`: fresh runs (including R restarts) start on Floor 3, the first winter floor, with no regular enemies. Runs through the starter menu like the other Demo variants. Testing only; production default 1. Checked headlessly (floor 2, winter season and lighting, 0 enemies).

### T-junction test scene (2026-11-24)

- `scenes/main/T-junction.tscn` inherits `no_enemies_spawn.tscn` with `Main.test_start_on_bridge_junction = true`: exploration floors regenerate (up to 60 layouts, generator RNG only) until one has a bridge T-junction, and the player starts on it (`Main._bridge_junction()`; warning and normal start if none). Runs through the starter menu like the other Demo variants. Testing only; production defaults false.

### Testing scene without enemies (2026-11-23; renamed 2026-12-01)

- Renamed from `no_stunky_spawn.tscn` (now that several enemy species spawn); the scene keeps its uid, so scenes inheriting it are unaffected. `scenes/main/no_enemies_spawn.tscn` inherits `demo_main.tscn` with `Main.regular_enemies_enabled = false` and `enemy_respawn_enabled = false`: no regular enemies on any floor, the Floor 3 boss stays. Spawn tiles are still generated, so layouts and generation RNG match the Demo. Running it directly redirects to the starter menu like the Demo; Main stores its `scene_file_path` in Engine meta `demo_gameplay_scene`, which `demo_start.gd` instantiates instead of `demo_main.tscn`. Checked headlessly (variant 0 enemies, default Demo 3); starter_selection, repopulation, modes, music PASS.

### Out-of-bounds terrain follows the layout outline (2026-11-23)

- User wanted the dark filler between the layout and the 42x32 map edge gone, keeping a one-tile dark rock buffer around rooms/corridors (a flat terrain ledge and no buffer were previewed and rejected). `DungeonRenderer.layout_cells(data, out_of_bounds_layout_margin=1)` keeps map cells within one tile of the walkable extent of their row band (west/east), no further north than one tile above their column band's topmost walkable tile, plus every row south of the layout. `is_terrain_owned_cell`, `CaveTerrainBackdrop.plan(..., kept)` and `OutOfBoundsScenery` use these kept cells instead of the map rectangle; inner pockets stay cave rock (user plans to revisit). Rendering only.
- `OutOfBoundsScenery`: chamfer distance field over cells replaces the map-rectangle distance; the rim takes the buffer rock's top (`RIM_SINK` 0.06 below it); a one-quad strip tucks under kept edge cells and drops `TUCK_DROP` so no sky crack opens at the shared edge (verified 0 background pixels in a private render). Heights/quads use hoisted array lookups; terrain build about 100-160 ms. `out_of_bounds_ledge_width` (default 0) is an optional flat terrain ledge.
- The user reverted a follow-up that darkened terrain near the buffer (edge shading). `validate_out_of_bounds_scenery` was then updated for the outline without it (kept cells, tucked strip, rim under the buffer rock), together with two terrain fixes from that commit: near the southern edge the buffer rim still rests on the south border rocks, and normals use the surface before the tuck drop so the hidden strip does not bend lighting on the visible edge. `validate_wall_styles` exempts bridge plank decks from its 1x1 floor size check (owned by `validate_bridge_tiles`). Full suite 61/61 PASS on Godot 4.4.1 (wall_styles after the test-only exemption).

### Spring depth fog off (2026-11-23)

- After in-game review the user kept the plateau terrain exactly as shipped (they liked the rolling hills) and rejected the pale-green Spring depth fog as reading like toxic gas. `config/lighting/spring_hd2d.tres` now has `depth_fog_enabled = false`; its tint/density stay stored for a later revisit (assistant suggestion: pale cool blue at about half density). A gentler-hills/less-cracks/blue-haze prototype was rendered and not adopted. Glow, far blur, adjustments, filmic tonemap and SunlightAtmosphere are unchanged. `validate_lighting_presets` now follows the preset switch and proves re-enabling restores tint/density.

### Plateau out-of-bounds terrain and anti-tiling rock (2026-11-18)

- Supersedes the cliff profile below. Chosen from private prototype renders (scratch worktree, Xvfb + `--rendering-driver opengl3`; no repo capture tests): the user wanted whole ridged mountains visible from the gameplay camera, grey realistic rock and no visible tiling. The map is now a plateau: at the west/north/east edges the ground drops (`out_of_bounds_rim_width`0.6 tiles) to a lowland `out_of_bounds_lowland_depth`2.4 below the map floor, with small ridged mountains (`out_of_bounds_mountain_height`2.8, `out_of_bounds_feature_size`5.6, `out_of_bounds_rise_distance`1.6) whose tops stay near map level. Grid spacing 0.25 (~107k triangles, ~0.5 s per floor build; deep map-interior vertices skip noise). Terrain chunks cast shadows (`out_of_bounds_cast_shadows`). Shade lift 0.45.
- While `DungeonRenderer.out_of_bounds_owns_sides()` (terrain enabled, border width >0, cave fill active), the renderer omits on those sides: external border records (`CaveTerrainBackdrop.plan(..., external_from_y)`), the north apron strip and the side strips above the southern edge (`CaveSceneryApron.terrain_owned_until`), and decorative geometry-plan/legacy filler outside the map (`is_terrain_owned_cell()`). Required structure lies inside the map. Disabling the terrain restores all of them. Fixtures (`preserve_terrain`) are unaffected.
- `shaders/out_of_bounds_terrain.gdshader` + `RockTextureSet` (runtime-built once, ~0.3 s): Texture2DArray of three 256px layers (authored cave stone grain, cellular cracks, FBM grit) packing tangent normal RG, height B, albedo variation A; stochastic triangle-grid sampling with random offset/rotation per lattice vertex; height-aware layer blending by slope/macro; whiteout triplanar normal maps; two macro noise signals for warm/cool grey, rust on steep faces, dirt in crevices/valleys and dusty crests. Up to 27 texture reads per terrain pixel: watch GPU frame time. Owner check `validate_out_of_bounds_scenery`.

### Out-of-bounds cliff face and rock shading (2026-11-18)

- Superseded the same day by the plateau section above; kept for history.

- In-editor check showed the first terrain read as flat fog. Real frames rendered privately (Xvfb + Godot `--rendering-driver opengl3`, scratch only, not a repo test) proved the terrain existed but the fixed 35-degree camera sees only about 2-5 tiles past the north edge, so peaks never enter frame. User chose option 1: keep the camera and make that band a readable cliff, not a camera change.
- Height profile is now ledge (`out_of_bounds_foothill_height`0.5 over 1 tile) + cliff (`out_of_bounds_cliff_height`6.0, rising from `out_of_bounds_cliff_distance`0.25 over `out_of_bounds_cliff_width`2.0 tiles, varied 70-100% along the edge by noise) + mountains beyond the cliff top (`out_of_bounds_mountain_height`4.0 over `out_of_bounds_rise_distance`10). Steepest step ~78 degrees by design (test bound 3.0 per 0.5).
- `shaders/out_of_bounds_terrain.gdshader` now shades rock bands of varied tone with soft dark seams (spacing 0.7, warped), spring grass on gentle faces with ragged edges, and grain/relief from the shared `CaveStoneMaterial.detail()` sampled triplanar. Spring preset haze reduced: fog density 0.016 to 0.008, glow 0.5 to 0.35. Camera framing unchanged.

### Procedural out-of-bounds terrain (2026-11-18)

- User reviewed ridges plus trees in the editor and asked to replace the "green needle" ridge tiles with one continuous, smoother, more realistic terrain, no toggle back to the tiles, and no trees/bushes for now (the tree commit was reverted; placement returns later). Shading is a placeholder pending a separate pass.
- `OutOfBoundsScenery` now builds one heightfield (0.5-unit grid, 16-unit chunks, ~27k triangles, ~20 MeshInstance3D nodes, ~110 ms per floor build) over the west, north and east sides out to `out_of_bounds_extent`22 tiles; nothing south of the map's southern edge. Height = max(floor + `CLEARANCE`, apron ground + (foothills + mountains) x south fade). Foothills (`out_of_bounds_foothill_height`0.8) rise over 3 tiles; mountains (`out_of_bounds_mountain_height`6.0) follow `smoothstep(0, out_of_bounds_rise_distance 12)` and a blend of FBM and ridged FastNoiseLite (`out_of_bounds_feature_size`14, `out_of_bounds_roughness`0.45). The floor is a bilinear field of border-rock tops at cell corners so the surface covers every external rock. Heights fade to the floor over `out_of_bounds_south_fade`10 tiles before the southern edge. Outer edges have skirts to the ground base.
- Noise seed = `floor_visual_seed` plus a read-only layout key from player spawn and stairs, so floors differ without touching generation RNG. `shaders/out_of_bounds_terrain.gdshader` is a placeholder (muted ground color, darker on steep slopes, lifted border fog shade). Owner check `validate_out_of_bounds_scenery` (map/south exclusion, crack-free chunks, rock coverage, rise, steepest step <=1.2 per 0.5, winding/normals, determinism, settings, toggles, fixtures).

### Spring HD-2D background (2026-11-13)

- User accepted the elemental projectile iteration after manual play; no balance/placeholder changes were requested. This iteration starts the Octopath-style background: groupmate ridge models plus a screen-space post-processing preset. Bridge models from the same archive are not imported yet.
- Superseded 2026-11-18: the ridge-tile placement described here was replaced by continuous procedural terrain (see the section above). Its `oob_{1,2,3}.obj` files remain in `assets/environment/out_of_bounds/` but are unreferenced; the user has not asked to delete them.
- `DungeonLightingPreset` has an HD-2D group (glow, exponential depth fog, far blur via `CameraAttributesPractical` on the WorldEnvironment, adjustments, tonemap), defaults off. New preset D `config/lighting/spring_hd2d.tres` is the Demo default (`demo_main.tscn` LightingPresets `selected_preset=3`); `main.tscn`/Limit keep A. F4 cycles four. Volumetric fog stays with SunlightAtmosphere; baseline capture now includes camera attributes.
- Owners: `validate_out_of_bounds_scenery`, updated `validate_lighting_presets`; full suite60. Headless checks prove placement/settings only; the user judges appearance, ridge density/height, fog/blur strength and frame cost in normal rendering.

## Current baseline and unresolved work

- Starter selection, native Pokémon presentation, shared species/battle state, initial physical/status moves, independent PP, five-turn stat stages, waiting/recovery and repeated enemy spawning are implemented. Current Stunky level is 10; enemy-free respawn grace is 100 completed turns. Demo has two exploration floors and a single-tile Drapion boss on Floor 3, with authored stats and X-Scissor. Preserve these unless requested otherwise; details and superseded values live in the handoff.
- Native role defaults are Chimchar/Stunky/Drapion, with selectable Piplup/Turtwig. Retired placeholder art and music were intentionally removed; do not restore paths or extraction commands from historical notes. Preserve original Pokémon artwork, XML timing, offsets, nearest filtering and native presentation ownership.
- **Occlusion remains unfinished.** Reproduce reported corner/southern-wall edge cases and first-activation lag in normal rendering before changing it. Compare first and repeated activation; investigate trigger correctness and frame cost without assuming the cause. Existing fixtures do not certify all corners or sustained 60 FPS.
- Preserve intended occlusion behavior: only combined camera-to-player sprite blockage greater than 25% on the authoritative current tile activates the circle; a blocked neighbor alone never activates it. Protect ramps/stairs/supports/player floor, retain soft 3×3 nearby terrain lighting and full visible actor sprites, and preserve attack visibility priority/frozen occlusion decisions. Fog remains independent.
- Latest recorded Godot 4.4.1 regression evidence is 57/57, with documented warnings and a historical music timing flake. Older Checkpoint 4 evidence used 4.7.2. This is historical evidence, not a requirement to rerun everything or certification of GPU appearance, exports or sustained 60 FPS.

## Elemental projectile branch baseline

- Ember, Bubble and Razor Leaf unlock on Floor 3 (configurable), fill the first empty move slot (normally O), and retain PP across floors; fresh runs forget the unlock. Each uses a four-tile straight lane following authoritative traversal, stopping at the first blocker or enemy/boss. Misses consume PP and a turn.
- Starter types enable existing STAB; type effectiveness remains neutral. Native Shoot clips drive the character presentation; projectile billboards remain placeholders. Appearance, Shoot timing, fog interaction and balance need manual verification.
- Implementation details and previously reported validation are in the newest projectile section of [docs/CODEX_HANDOFF.md](docs/CODEX_HANDOFF.md). Use the efficiency policy below for new work; historical full-suite runs are not a requirement.

## Architectural ownership

- `DungeonData` owns topology, elevations, ramps, and fog state. Use `Vector2i` positions and shared `can_traverse()` rules, not physics collision, navigation meshes, or a second dungeon representation.
- `Main` coordinates rounds, occupancy, and floor lifecycle. Keep reusable generation, enemy behavior, health, camera, audio, and UI logic in their existing helpers.
- Three entry scenes share inherited gameplay. Do not duplicate gameplay scenes/scripts for mode differences. Preserve mode/configuration across restart.
- Rendering must not mutate gameplay tiles, elevations, spawns, connectivity, or generation RNG. Decorative geometry has no gameplay collision/navigation effects.
- Keep damage independent of visuals. `CharacterVisual` selects frames; `AttackLeap` owns attack visual transforms. Avoid competing transform animations.

## Preserve gameplay and procedural contracts

- Successful movement and Space attacks consume turns; blocked movement does not. There is no bump attack. Preserve independently shuffled, sequential enemy actions and existing mechanics unless requested otherwise.
- Check lifecycle/generation tokens after every awaited presentation and before scheduling another action or unlocking input. Cancellation must never revive stale rounds. Floor-introduction locks remain authoritative through the final fade.
- Stairs must not run an outgoing floor's enemy phase. Preserve HP across floors; reset through the existing fresh-run path.
- Preserve randomized room placement, ordering, chain connectivity, and same-height L corridors. Do not silently replace them with nearest-neighbor/MST routing, flatten elevations, or enforce diagnostic spacing thresholds.
- Standard transitions reserve three straight ramp tiles plus a flat buffer at each end. Preserve cardinal bidirectional traversal, side-entry restrictions, compatible combat adjacency, and atomic validation before carving.
- Use bounded retries and explicitly reported fallbacks. Preserve benchmark, boss arena, and legacy fixture exemptions.
- Visual randomness must be coordinate-based and independent of generator RNG. Explain intentional same-seed behavior changes and test them.

## Rendering invariants

- Preserve perspective camera angle/framing unless requested. Do not solve occlusion by switching to overhead/orthographic presentation.
- Distinguish conventional walls, mandatory upper-room foundations, shallow corridor supports, decorative terraces, and cave backing. Removing walls must not remove necessary support.
- Shorten wall components only, not combined walkable floors. Do not randomly rotate directional assets or ramps.
- Use authoritative elevation/world-position helpers; preserve sprite feet, ramp clearance, aspect ratios, nearest filtering, and source artwork.
- Keep fog/discovery separate from selective occlusion. Restore occlusion without overwriting fog materials/state; hidden geometry must not leave unintended shadows.
- Preserve ramp asset contracts and distinguish ramp stair models from exit staircase visuals.

## Working and validating safely

- Inspect `git status` and relevant diffs first. Substantial uncommitted work may exist. Never reset, clean, overwrite user configurations, or delete assets assuming they are disposable.
- Scope changes carefully. Do not destructively modify original art or imported source assets. Do not commit, push, publish, or regenerate exports unless requested.
- Follow the Codex Efficiency and Testing Policy below when choosing verification. Consult `tests/README.md` only for relevant test ownership and commands; suite availability does not require running it.
- Exit code zero is insufficient: check errors/assertions and require completion/PASS messages. Use deterministic presentation completion/cancellation in tests rather than sleeps.
- Headless success proves neither GPU appearance nor 60 FPS. For visual changes, report what needs manual verification in Godot; do not launch extensive automated capture runs by default.
- Separate verified behavior, limitations, and assumptions. Update the handoff when architecture/startup/configuration changes materially.

## Rendering performance contracts

- Keep `CaveGroundSurface`, `CaveRockSlopes` and shared `CaveStoneMaterial` rendering-only. Preserve angular tops, coherent sloping joins, authored stone detail, protected ramps and mandatory foundations.
- `DungeonLighting` owns reversible presets. `SunlightAtmosphere` owns one reused room-sized beam and floor-lifetime caches. `GroundMist` is automatic and independent of beam/corridor visibility; atmospheric mist is separate from logical fog of war.
- Preserve texture-keyed sprite sampling, event-driven terrain fog refresh, static geometry/material reuse and dirty atmosphere-mask uploads. Avoid per-frame image readback, decompression, terrain scans or mesh rebuilds. In-place fog edits at an unchanged player tile require explicit refresh.
- Target 1920×1080 and stable frame times. Sustained 60 FPS remains unverified; do not remove detail or alter gameplay on speculative performance grounds.

## Codex Efficiency and Testing Policy

This project uses Godot 4.4.1 and GDScript.

Our priority is efficient, targeted implementation and verification while preserving existing gameplay behavior.

Repository Exploration

Inspect only files relevant to the requested task and their immediate dependencies.

Avoid repeatedly searching or reading files whose contents are already understood within the current task.

Do not perform full-repository analysis unless required by a cross-system change.

Avoid reading large generated assets, import metadata, or unrelated scene files unnecessarily.

Implementation

Make minimal, targeted changes.

Reuse existing systems rather than introducing duplicate architecture.

Do not perform unrelated refactors or optimizations.

Do not modify unrelated gameplay mechanics or balancing values.

Testing and Verification

Use risk-based testing proportional to the scope of each change.

Level 1 — Small changes:
For stat adjustments, configuration edits, simple UI changes, and asset references, perform a focused syntax/import check when relevant. Do not run the entire test suite.

Level 2 — Gameplay features:
For combat mechanics, projectile behavior, PP handling, or AI changes, run relevant focused tests and one Godot headless validation.

Level 3 — Major changes:
For shared system refactors, dungeon generation changes, or modifications to global turn scheduling, run broader regression tests as necessary.

Testing Restrictions

Do not automatically run every available test after each modification.

Avoid repeated headless launches unless a prior run revealed a relevant error.

Do not create extensive new test suites for small changes.

Do not repeatedly run tests that have already passed unless subsequent code changes affect them.

If a test fails, investigate the relevant failure rather than rerunning everything.

Prefer targeted tests over full-project verification.

For visual changes, explain what requires manual verification in Godot rather than attempting extensive automated visual testing.

Completion

After implementation and focused verification:

Summarize the changes made.

Report the tests performed and their results.

Identify any unverified behavior.

Stop.

Do not continue with additional testing, refactoring, or optimization unless explicitly requested.

# Superseded combat balance notes before accepted-state audit (2026-12-02)

Historical tuning/formula discussion; current config resources take precedence.

# Initial move damage contract — 2026-11-08

Status: implemented initial Normal physical moves and deterministic stat-based
basic attacks. Stunky is restored to 42 HP; starter stats are unchanged. The
logarithmic formula below supersedes the earlier linear approximation and its
proposed 0.6/0.7 multipliers. Stat-changing moves and projectiles remain deferred.

## Current species resources

Read directly from `config/species/{chimchar,piplup,turtwig,stunky,drapion}.tres`.
These are authored battle stats, not mainline base stats.

| Species | Level | HP | Attack | Defense | Sp. Atk | Sp. Def |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Chimchar | 20 | 76 | 39 | 35 | 38 | 38 |
| Piplup | 20 | 80 | 40 | 36 | 42 | 35 |
| Turtwig | 20 | 67 | 43 | 41 | 43 | 41 |
| Stunky | 15 | 42 | 21 | 18 | 20 | 22 |
| Drapion | 30 | 92 | 50 | 43 | 47 | 43 |

## Confirmed initial moves

| Starter | Move | Type | Category | Power | PP |
| --- | --- | --- | --- | ---: | ---: |
| Chimchar | Scratch | Normal | Physical | 6 | 28 |
| Piplup | Pound | Normal | Physical | 6 | 27 |
| Turtwig | Tackle | Normal | Physical | 6 | 30 |

Basic attacks remain PP-free and use a neutral power-1 physical result with a
0.5 multiplier, excluding STAB and effectiveness. Both basics and moves consume
one turn. Initial moves occupy the existing `move_slot_1`/U binding; I/O/P stay
empty. Existing Space and movement mappings are unchanged.

## Calculation assumptions and results

User-supplied Explorers-inspired formula (`ln` is the natural logarithm):

`raw = (153/256) * (A + P) - D/2 + 50 * ln(10 * (L + (A-D)/8) + 500) - 311`

Physical uses effective Attack/Defense; special uses effective Sp. Atk/Sp. Def.
Raw damage is clamped to at least 1 before modifiers. A lower bound of 1 on the
logarithm argument protects extreme future modifiers from NaN. Damage rounds to
nearest once after all modifiers, with a minimum of 1 for positive multipliers;
zero effectiveness returns zero damage. No randomness, critical hits or accuracy
rolls. Basics multiply the unrounded power-1 raw result by 0.5. Hits to defeat are
`ceil(42 / damage)` for a fresh Stunky, without healing or other combat effects.

Current neutral results against Stunky:

| Starter | Raw move result | Basic damage | Basic hits | Move damage | Move hits |
| --- | ---: | ---: | ---: | ---: | ---: |
| Chimchar | 36.28925 | 17 | 3 | 36 | 2 |
| Piplup | 36.97289 | 17 | 3 | 37 | 2 |
| Turtwig | 39.02293 | 18 | 3 | 39 | 2 |

This meets the initial pacing targets. Future projectile powers/range still need
tuning. STAB is 1.5 when a move matches the attacker's species types; these three
Normal moves receive no STAB. Type effectiveness is a supported calculator
modifier (neutral by default); a full type-chart lookup is not implemented yet.

## Integration design

`PokemonDamage` is the shared calculator. It reads offense/defense through
`PokemonBattleState.get_effective_stat()` for both basic and move damage. The
accessor currently returns the actor's copied stat; future stage multipliers
belong there. Stage effects are not implemented yet.

Move resources in `config/moves/` own identity, category, power, type, max PP,
range and targeting pattern. Species data assigns starting moves; actors copy up
to four move references and own independent remaining PP. The existing HUD is
updated through `moves_changed`, including power/description tooltips. Adjacent
hits use `DungeonData.can_traverse()` and Main's existing combat handling.
Executed misses spend PP and a turn; zero PP, unassigned slots and input locks
do not. Floors retain PP; fresh runs restore it. Native attack presentation and
sequential enemy actions are shared with Space. No new effects or input map.

Stunky is level 15 with Scratch (Normal/Physical/power6/PP28). Accepted melee
attacks choose Scratch with probability 0.95 while usable, otherwise a PP-free
basic. Exhausted Scratch always falls back to basic without a selection roll.
Each spawned enemy owns its remaining PP; shared move definitions stay read-only.

| Defender | Scratch damage | Tackle damage (same parameters) | Basic damage |
| --- | ---: | ---: | ---: |
| Chimchar | 10 | 10 | 4 |
| Piplup | 10 | 10 | 3 |
| Turtwig | 7 | 7 | 2 |

Tackle is shown for comparison only; Stunky is assigned Scratch. Both branches
use the shared calculator and effective-stat accessor. Enemy movement never
rolls for a move or spends PP. No PP restoration was added.

Unconfigured legacy actors retain exported
damage as a compatibility fallback; this preserves Drapion's outgoing charge
damage18. Drapion has no authored species stats and its defense is still the
existing placeholder1; incoming stat-based attacks therefore make this boss
easier to defeat, pending a separate boss-stat balancing pass. No boss stats were
invented and its HP30/footprint/charge/recharge/victory lifecycle is unchanged.

## Recovery update (2026-11-08)

Production no longer heals on enemy kills. Walking and J waiting restore 1 HP
after an initial 15 completed peaceful turns, then every five turns in the same
streak; attacking or damage resets progress and the initial delay.
J is blocked whenever an enemy is currently revealed by fog, and a reveal
interrupts held 5x waiting immediately. PP is never restored. See the handoff
for repeat/cancellation contracts and tests.

Exploration floors retain their initial three enemies. Once cleared, one hundred full
enemy-free turns spawn one Stunky in a hidden reachable room outside the
player's room/corridor. The clearing turn is excluded; this repeats after each
clear. Boss arena and diagnostic fixtures are exempt.

## Status moves and effective stats (2026-11-08)

I assigns Leer (27 PP, adjacent enemy Defense-1), Growl (20 PP, same-room
enemies Attack-1) and Withdraw (Water, 16 PP, self Defense+1). They cause no
direct damage and cost one turn/PP even with no target or a capped stage.
Stages clamp to -10..10. They last five subsequent turns; another status move
refreshes the affected actor's entire stack timer. Expiry resets all stages and
logs the return to normal. Floors/new runs clear stages and timers silently.
Effective stats floor base times the supplied Explorers offensive/defensive
lookup numerator/256. Base stats and neutral damage results above are unchanged.
One Leer gives Stunky Defense12; Growl gives Attack16; Withdraw gives Turtwig
Defense53. All authored physical/special/basic damage uses this shared accessor.
Drapion still uses its existing fixed18 scripted-charge fallback pending authored
boss stats; no new boss stats or replacement damage formula were introduced.

## Authored Drapion combat (2026-11-09)

Supersedes the historical HP30/fixed18 fallback above. Drapion is Poison/Dark,
level30, HP92, Attack50, Defense43, Sp. Atk47, Sp. Def43. At an actual attack
decision, choose95% Bug/Physical X-Scissor (power40, PP10) or5% neutral basic
(power1, multiplier0.5). X-Scissor keeps the existing frozen two-tile lane,
charge and mandatory one-turn recharge, spending PP only on execution whether
hit or miss. Basic uses the same lane immediately without charge/recharge.
Exhaustion always selects basic. Both use shared effective stats/formula.

| Starter | Boss basic damage | X-Scissor damage | Player move damage | Hits to defeat HP92 |
| --- | ---: | ---: | ---: | ---: |
| Chimchar | 19 | 61 | 22 | 5 |
| Piplup | 18 | 60 | 22 | 5 |
| Turtwig | 17 | 57 | 24 | 4 |

These are neutral, unstaged, no-healing values. There is no type-chart lookup
yet; Bug gives no STAB to Poison/Dark Drapion. A full-health starter survives
one X-Scissor with15/20/10 HP, but two are lethal. Dodging/recharge windows are
critical; basics have no telegraph and become the sole attack after10 executed
X-Scissors. No coefficients, starter/Stunky stats or boss timing were rebalanced.

## Elemental projectile moves (2026-11-13)

Entering Floor 3 (configurable `Main.elemental_move_floor`) teaches the starter
its `floor_unlock_move` once per run, into slot O. Starters now carry types
Fire/Water/Grass, so these moves receive STAB1.5; existing Normal moves and
basics are unaffected. There is still no type chart (effectiveness neutral).

| Starter | Move | Type | Category | Power | PP | Range |
| --- | --- | --- | --- | ---: | ---: | ---: |
| Chimchar | Ember | Fire | Special | 6 | 10 | 4 |
| Piplup | Bubble | Water | Special | 6 | 10 | 4 |
| Turtwig | Razor Leaf | Grass | Physical | 8 | 10 | 4 |

All three use one straight projectile pattern: up to four tiles in the facing
direction following `can_traverse()`, stopping at the first wall/elevation
change and hitting only the first enemy or boss in the lane. Misses still spend
PP and a turn.

| Starter | vs Stunky (HP42) | Hits | vs Drapion (HP92) | Hits |
| --- | ---: | ---: | ---: | ---: |
| Chimchar Ember | 50 | 1 | 31 | 3 |
| Piplup Bubble | 54 | 1 | 35 | 3 |
| Turtwig Razor Leaf | 60 | 1 | 38 | 3 |

Compared with the slot-U moves (36/37/39 vs Stunky, 22/22/24 vs Drapion), the
unlock is a limited-PP ranged finisher. Powers/PP are configuration; tune after
manual playtesting.


# Superseded lighting preset notes before accepted-state audit (2026-12-02)

Historical resource values/performance evidence; current config resources take precedence.

# Alpha lighting presets

Godot 4.4.1 Forward+. This lighting pass leaves the existing uncommitted terrain work, all environmental geometry, gameplay, camera and material maps unchanged.

## Switching

The shared Main scene contains `LightingPresets`, inherited by Demo and Limit Testing. Its `selected_preset` Inspector setting selects startup A/B/C. **A remains the default.** In development builds, **F4** cycles A -> B -> C and prints the selected name. Hold/repeat does not cycle repeatedly. Disable `debug_switch_enabled` to remove the hotkey. Preset selection persists through R and floor transitions because the controller remains with Main. Programmatic switching: `get_node("LightingPresets").apply_preset(1)`.

Editable resources:

- `config/lighting/baseline.tres`
- `config/lighting/natural_sunlight.tres`
- `config/lighting/atmospheric.tres`
- `config/lighting/spring_hd2d.tres` (D, 2026-11-13)

A captures the actual scene light and environment at startup rather than approximating them with new constants. Every selection restores that capture before applying its overrides. Environment resources are duplicated so editing a live preset cannot change the original scene or another game instance. Switching changes no fog materials, sprite configuration, mesh, camera, visibility cache or gameplay state. The controller has no process callback.

## Settings and assessment

| Setting | A: current baseline | B: natural sunlight | C: atmospheric HD-2D |
| --- | --- | --- | --- |
| Primary lights | One directional | Same single directional | Same single directional |
| Sun direction | Exact scene transform | Euler (-48, -32, 0) degrees | Same as B |
| Sun RGB | White | (1.00, 0.94, 0.84) | Same as B |
| Sun energy | 0.90 | 1.00 | 1.00 |
| Angular distance | 0.50 degrees | 0.50 degrees | 0.75 degrees |
| Ambient RGB | (1, 1, 1) | (0.78, 0.85, 1.00) | (0.72, 0.80, 0.94) |
| Ambient energy | 0.25 | 0.30 | 0.27 |
| Shadow bias / normal bias | 0.03 / 0.20 | 0.025 / 0.12 | Same as B |
| Directional shadow range | 40 | 40 | 40 |
| Shadow cascades/atlas/filter quality | Original project settings | Unchanged | Unchanged |
| SSAO | Off | Off | On: radius 0.65, intensity 0.55, power 1.15, detail 0.35 |

Ambient illumination remains color-based. Reflected environment light remains disabled as in A; direct material highlights remain available. No sky/reflection probe, SSAO global-quality override, SSR, SSIL, SDFGI, VoxelGI, volumetric fog, bloom, exposure, tonemapping, color grading or camera change was added. C changes the angular source size modestly; it does not increase the shadow atlas or number of lights.

The original white ambient and relatively broad top lighting make small ledges look flat. B gives cracks and ledges more directional contrast, warmer exposed stone and cooler readable shadow fill. C adds restrained contact depth with a slightly cooler/darker ambient balance and modest softness. In normal-renderer previews, bright paths and sprite silhouettes remain distinguishable in enclosed elevation-0 rooms, open elevation-1 platforms, ramp approaches and upper bridges. Distant nonbright terrain remains deliberately dim under the existing fog rules; lighting does not replace discovery or selectively fading geometry.

## Material limits

- Imported OBJ/MTL floors and conventional walls mostly use flat material colors with **modeled** cracks, chips and masonry. Their small cracks can receive directional shading and geometric shadows; they are not painted high-resolution texture detail. Half-height wall scaling compresses some of that relief.
- Cave/cliff materials already reuse 128x128 albedo/normal/roughness maps baked from the authored floor model. Cliff normal strength is 0.3, with restrained high roughness. Continuous ground uses the same stone signal and derivative relief. This existing shared-map prototype is retained rather than duplicating materials for each preset or adding another texture pipeline.
- Normal maps change surface illumination, not the silhouette or physical shadow volume. Their source resolution/model relief and the shadow map's resolution limit tiny crack detail. Raising shadow intensity cannot fix missing geometry/maps. Better dedicated stone maps remain future art work if the baked relief is insufficient.
- Characters remain unshaded, nearest filtered, billboarded, alpha-prepass sprites with double-sided shadow casting. Their colors stay independent of sun/ambient tint, while their cast shadows change direction/softness with the light. This preserves readability.

## Validation and benchmark

`validate_lighting_presets.gd` exercises all three inherited game modes: exact baseline/environment round trips, isolated scene resources, one light, no expensive unsupported effects, immediate switching without turns, F4 repeat filtering, restart persistence, and unchanged fog/occlusion/material state, camera, DungeonData and both generation/turn RNG. Existing lighting validation continues to check the original .25 ambient baseline and sprite shadow behavior.

Normal comparison helper:

```powershell
& $godot --path . --log-file .godot/lighting_presets/benchmark.log --script res://tests/capture_lighting_presets.gd --quit-after 20000
# Quick images only, not timing evidence:
& $godot --path . --log-file .godot/lighting_presets/preview.log --script res://tests/capture_lighting_presets.gd -- preview
```

Fixed seeds 4 and 17, four identical poses each (enclosed lower room, exposed upper platform, ramp approach and shallow upper bridge). Each preset warms 60 frames and samples 120 at actual 1920x1080, Forward+, 100 Hz V-Sync, max_fps=0. All existing sprite/fog/terrain optimizations remain enabled. No concurrent validation runner runs during the timed capture. Geometry is built once per seed and never rebuilt to switch lights.

For seed 4's lower/upper views, a separate 30-frame warmup/90-frame shadow-off sample estimates the total shadow-associated cost. Its delta is **not an isolated GPU shadow-pass timestamp**: it includes changes in filtering, shading and pass scheduling. Exact pass timings require the Godot Visual Profiler. Raw data, measured settings, screenshots and logs live in ignored `.godot/lighting_presets/`.

All **40/40 validation scripts** reported PASS with no script/assertion/parse/shader failures. Headless import registered the new classes; normal GPU captures completed with valid images and a PASS marker. Existing certificate-store/editor-settings/shader-cache save errors remain in the restricted environment. The GPU process exits 1 after cache-save errors despite completing its capture; these are separate from shader compilation or test assertions. Some validation shutdown resource warnings also remain.

Pooled comparison across eight matched views (960 measured frames per preset):

| Preset | Frame mean ms | Frame p95 ms | Frame p99 ms | GPU mean ms | Render CPU mean ms | Mean draw calls | Frames >16.67 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| A baseline | 10.005 | 10.735 | 12.313 | 3.949 | 3.265 | 407.9 | 0 / 960 |
| B natural sunlight | 9.991 | 10.699 | 11.697 | 3.878 | 3.280 | 418.4 | 0 / 960 |
| C atmospheric | 10.083 | 11.601 | 13.721 | 4.413 | 3.428 | 420.8 | 1 / 960 |

A and B had no sampled frames above 16.67 ms. C had one at 17.178 ms (0.104%). All preset p95/p99 values stayed below 16.67 ms, supporting 60 FPS headroom in these short idle views, not sustained exploration/combat/OBS certification. Timing differences below a few tenths of a millisecond include clock/scheduling noise.

Estimated shadow-associated cost (on minus off), seed 4:

| Preset / view | GPU difference ms | Shadow-associated draw calls |
| --- | ---: | ---: |
| A / lower | 1.297 | 213 |
| B / lower | 0.796 | 208 |
| C / lower | 1.087 | 209 |
| A / upper | 0.533 | 67 |
| B / upper | 1.033 | 70 |
| C / upper | 0.617 | 70 |

The light angle changes which objects enter shadow cascades, explaining some draw-call variation even though no geometry or light count changes. A/B/C all retain four directional shadow cascades (mode 2) and the 40-unit range. Current project SSAO quality and shadow-filter settings were both recorded as integer 2 and remain unmodified. Tonemapping stays linear (mode 0). C adds about 0.536 ms viewport GPU time over B on average; this combines SSAO and source-size changes and is not a standalone SSAO timestamp.

**Alpha recommendation: B.** It gives visibly stronger crack/ledge contrast with warm sunlight and readable cooler shadows, at essentially baseline GPU cost. Character colors remain clear and the bright-path/dim-terrain contrast survives. C is a useful optional presentation comparison with modest extra cost, but its added contact-depth effect is subtle in these assets, so B preserves more headroom. A remains the startup default for a dependable comparison; select B in the LightingPresets Inspector for an Alpha run, or press F4 once.


For interactive pass attribution in Godot 4.4.1: run the shared scene from the editor, open **Debugger > Visual Profiler**, enable profiling, stand at an unchanged tile, use F4, and compare the same render-pass categories after warmup. Share the per-pass GPU/CPU timings (especially shadow and SSAO passes), actual F3 resolution, preset, seed, tile and capture length. Keep the ordinary Profiler open separately for script/turn stalls. These editor timings include editor overhead; the standalone measurements above do not.

## Files

`scenes/main/main.tscn` adds only the controller node/script. New helpers: `scripts/core/dungeon_lighting.gd` and `dungeon_lighting_preset.gd`; three `config/lighting/*.tres` resources; `tests/validate_lighting_presets.gd` and `capture_lighting_presets.gd`; generated script UID companions; this report and the handoff. No renderer, material, generation or gameplay code was edited in this lighting pass.

Godot references: [Environment / SSAO](https://docs.godotengine.org/en/4.4/classes/class_environment.html#class-environment-property-ssao-enabled), [DirectionalLight3D shadow range and cascades](https://docs.godotengine.org/en/4.4/classes/class_directionallight3d.html#class-directionallight3d-property-directional-shadow-max-distance).

## D - Spring HD-2D (2026-11-13)

`config/lighting/spring_hd2d.tres` is the fourth preset and the **Demo scene default** (`LightingPresets.selected_preset = 3` in `demo_main.tscn`); the shared `main.tscn` and Limit Testing keep A. F4 now cycles A -> B -> C -> D. `DungeonLightingPreset` gained an "HD-2D post-processing" group whose defaults are off, so A/B/C behave exactly as before.

| Setting | D value |
| --- | --- |
| Sun | (-48, -32, 0) degrees, RGB (1.00, 0.96, 0.86), energy 1.05, angular 0.75 |
| Ambient | RGB (0.80, 0.90, 0.80), energy 0.38 |
| SSAO | On, same values as C |
| Glow | On, intensity 0.35, bloom 0.1, HDR threshold 1.0, soft-light blend |
| Depth fog | Off since 2026-11-23 (the pale green read as toxic gas). Stored for a later revisit: exponential, light RGB (0.80, 0.88, 0.76), density 0.008, aerial perspective 0.6, no sky/height fog |
| Far blur | `CameraAttributesPractical` on the WorldEnvironment: far distance 19, transition 14, amount 0.06, near blur off |
| Adjustments | Brightness 1.02, contrast 1.04, saturation 1.12 |
| Tonemap | Filmic, exposure 1.0 |

Volumetric fog remains owned by `SunlightAtmosphere`; presets never touch it. The baseline capture now includes `WorldEnvironment.camera_attributes`, restored on every selection. Tune the look in the preset resource: `far_blur_distance` governs how far past the player the background softens, `fog_density` how quickly out-of-bounds ridges fade toward the fog color.
