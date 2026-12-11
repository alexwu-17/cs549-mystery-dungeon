# AGENTS.md - Visual AI Dungeon Project

## Start here

This project targets **Godot 4.4.1**, GDScript and the desktop Forward+ renderer. The user accepted the current graphics/gameplay on 2026-12-02. **Do not rebalance, alter gameplay or redesign graphics without a new user request.** Cleanup must preserve the accepted behavior, procedural layout/RNG, collision, pathfinding, combat, loading and visual output.

Read [docs/CURRENT_STATE.md](docs/CURRENT_STATE.md) first for the current source-backed baseline and documentation map. [docs/CODEX_HANDOFF.md](docs/CODEX_HANDOFF.md) and [docs/AGENTS_CHECKPOINT_ARCHIVE.md](docs/AGENTS_CHECKPOINT_ARCHIVE.md) retain implementation history; older values, full-suite totals and proposed work are not current requirements. Inspect source/resources and inherited scene overrides before trusting historical notes. Do not implement unfinished roadmap proposals automatically.

## Startup and floor progression

- `project.godot` starts `scenes/ui/demo_start.tscn`: tutorial/starter selection, then the shared Demo scene. Starters are Chimchar, Piplup and Turtwig. Native Pokemon assets and authored XML frame timing remain authoritative.
- Demo has **six floors**: 1-2 summer (morning/golden hour), 3-4 winter, 5 Drapion, 6 final approach, sealed diamond arena/four-Pokemon encounter, then Spiritomb's square arena. `GameModeConfig` owns floor boundaries. Legacy class names `Skeleton`/`Minotaur` still implement current regular-enemy/Drapion behavior; they are not dead placeholder code.
- Infinite and Limit Testing still share `scenes/main/main.tscn`. Preserve their configs and explicit debug fixtures. Do not delete code merely because production Demo does not exercise it.
- Standard exploration uses `config/standard_generation.tres`: 42x32 map, 6-9 rooms, two gameplay elevations (0/1). Three straight stair/ramp tiles plus landing buffers connect levels; one elevation is 3 world units.

## Gameplay contracts to preserve

- `DungeonData` and `Vector2i` tile coordinates own topology, walkability, elevations, ramps, discovery and visibility. Use `can_traverse()` and existing occupancy, never physics/navmesh as another gameplay authority.
- Main coordinates sequential rounds, shuffled enemy order, input locks, floor lifecycle and cancellation tokens. Recheck tokens after awaited presentation; stale callbacks must never unlock a new round/run. Stairs skip the outgoing enemy phase.
- Successful movement, attacks, waits and applicable moves consume turns; blocked movement does not. Preserve facing, no bump attack, PP, status durations, damage formulas, type/STAB behavior, recovery and respawn rules.
- Initial enemies: floors 1-2 have 5 (up to 4 in separated rooms, remainder random); floors 3-4 have 7 (up to 5 in separated rooms, remainder random). Placement/species RNG ownership must remain unchanged.
- Pursuit: with 2 or fewer known living enemies, use the exact occupancy-aware path. Otherwise odd enemy phases choose the preferred move with odds 100% below 25, 80% at 25-39, 70% at 40-49, 60% at 50-59 and 50% at 60+; even phases always choose it. Failed rolls below 40 wait; at 40+ they may wander. The shared phase counter resets on floor load. Preserve the negative unknown-count sentinel, blockers, flow caches/local-flow behavior and movement RNG draws. Historical strategy simulations are reports, not active policies.
- Starter elemental moves unlock on floor 3; the final Spiritomb transition teaches Recovery through the existing acknowledgment flow. Pokemon sprites, battle effects, UI, music and stats are not cleanup targets.

## Accepted rendering

- Preserve the gameplay camera's perspective, pitch and framing. `DungeonRenderer` is presentation-only; meshes/materials must not mutate layout, spawns, connectivity, traversal or RNG.
- Exploration uses open-field scenery, rocky pillar/cliff formations, blended upper shoulders, summer moss/banks/flora and winter base snow. Keep directional ramps, seamless stair stone/cobblestone, bridges and broken planks, and consistent pixel surface detailing. Floors 5-6 have their own authored material scopes; never globally apply the beige floor finish to Spiritomb.
- Floor 5's outer rock area uses the actual Blender relief tiles. Spiritomb uses the restored purple-lit authored relief with the older cave-stone material. Floor 6 has no room sunlight beam; approach torches remain.
- `ScreenFog` is the only cosmetic atmospheric fog: a toggleable CanvasLayer below the HUD, broad horizontal clouds moving left-to-right at 0.0625 screen heights/second, faint on bright pixels and stronger on dark pixels. Do not reintroduce depth-aware ground fog, terrain-height fields or tile/discovery masks.
- Forest cloud baseline is 1-; winter floors 3-4 are 1.3-. Floor 6: corridor 3- forest, sealed-room camera completion 7.8- forest, four-Pokemon battle 0-, Spiritomb 3.9- forest. FinalFloorSequence restores captured opacity on teardown. Respect the global atmospheric-fog enable toggle.
- `SunlightAtmosphere` owns cached room mesh shafts; upward extensions end beyond the camera viewing range, with only the floor end fading. The unused volumetric comparison and its mask/environment clone path have been retired. Off/mesh states remain because Spiritomb's lighting disables shafts.
- Gameplay fog-of-war and selective camera occlusion remain separate from atmospheric clouds. Preserve protected ramps/floors/supports, sprite visibility, shadows and material restoration. Keep existing circle-trigger thresholds and frozen attack decisions.
- Deterministic visual hashes must not consume generation or combat RNG. Reuse textures/materials/meshes, preserve batching and nearest filtering, and avoid per-frame terrain scans, image readback or mesh rebuilds. Current foliage rejection bounds and prepared-floor caching are intentional optimizations.

## Loading, audio and seasonal effects

- LoadingIndicator uses the atlas packed from `assets/extras/pikachurunning.gif`, four 450x321 frames, real-time 0.035 seconds/frame (2- original speed), nearest filtering and per-frame white eye repairs. Do not restore the old Pikachu-head animation.
- Animated loading yields between generation/render/foliage slices, keeps progress monotonic, ignores restart during loading, hides partially built floors, then fades directly into gameplay. Minimum display is 0.8 seconds; headless loading is synchronous unless explicitly forced.
- Background preparation keeps one hidden exploration floor; prepared scenery must not display snow/mood particles before activation. Preserve staged/synchronous equivalence and lifecycle/resource ownership.
- Floors 1-4 music is `Craggy_Coast_orchestral.ogg`, looping from 92.167 seconds; existing boss/approach/Spiritomb music and their timing remain. `MusicManager` is a live autoload even if no scene references its script.
- Seasonal snowfall/pollen/fireflies use their existing lightweight, world-anchored overlays below the HUD. Preserve authored seasons, lighting presets, snow settings and floor mood assignments.

## Architectural ownership

- Keep shared entry-scene inheritance; do not duplicate gameplay implementations for modes.
- CharacterVisual/Pokemon presentation own frames/offsets; AttackLeap owns attack transforms. Damage and tile positions remain independent of animation.
- Scene/resource overrides, class-name references, dynamic asset paths, autoloads, tooling and tests count as consumers during dead-code audits. A default-false switch or an old class name does not establish dead code.
- Keep original supplied art, licenses, imported source assets, developer/benchmark fixtures and active quality/configuration switches. Remove only verified unreferenced code or retired comparison paths, with focused equivalence evidence.

## Working and validating safely

- Inspect git status/diffs first. Never reset/clean or overwrite unrelated user changes. Editor-generated `.import`, `.translation` and scene metadata may already be dirty; do not bundle them into commits or delete them as cleanup.
- Do not commit, push, rebuild exports or publish unless explicitly requested. No runtime AI services or unrelated systems.
- Follow the efficiency policy below. Test availability and old reports do not require a full-suite run. Existing historical failures are documented in `docs/INFO_FAILING_TESTS.md`; do not silently change gameplay to satisfy obsolete assertions.
- Require a completion/PASS message and inspect script/parse/assertion errors; exit code zero alone is insufficient. Known host certificate/cache/shutdown diagnostics must be distinguished from actual test failures.
- Normal-render checks should disable animated loading when they need immediate synchronous fixtures. Headless success does not certify GPU appearance, exported builds or 60 FPS. Target 1920x1080; sustained frame-time claims require measurement.

## Codex Efficiency and Testing Policy

Inspect files relevant to the task and immediate dependencies; repo-wide audits require an explicit cross-system task. Avoid generated assets/import dumps and repeated reads. Make maintainable, targeted changes; do not turn cleanup into unrelated refactoring or optimization.

Use risk-based validation: simple docs/config edits need relevant static checks; gameplay changes need their owning focused checks; shared refactors need only the additional regressions justified by their affected contracts. Do not run the full automated suite automatically. Finish imports before dependent checks. Prefer deterministic presentation completion to sleeps. Investigate failures rather than rerunning everything.

After implementation, report changed behavior (or preserved behavior), focused evidence and unverified limitations. Stop once the requested work and required checks are complete.
