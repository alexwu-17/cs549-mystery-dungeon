# Accepted-state repository audit

Reviewed 2026-12-02 against committed baseline `14aa756` and the existing working tree. Scope: documentation and verified dead presentation/helper code only. No gameplay balancing, generation, traversal, combat, species/move resources, pathfinding odds, spawn algorithms or scene configuration was changed.

## Audit coverage

Inventoried scripts, shaders, scenes, configs, tests, tools, project/autoload settings, export settings and Markdown documentation. Followed literal resource paths and global class-name consumers, then checked candidate removals against scene/resource overrides, fixtures, captures and the default menu/Demo/Infinite/Limit Testing entry paths. Dynamic asset families and supplied art were retained; absence of a literal filename alone is not deletion evidence. Generated import metadata, translations, exported site files and unrelated pre-existing scene metadata were left alone.

The final static resource-reference scan found no missing literal `res://` targets in scripts/shaders/scenes/config/tests/tools/project settings, excluding dynamic templates, directories and ignored diagnostic output paths. This is a source scan, not an exported-build certification. Current canonical Markdown links were checked separately.

## Removed code

| Removed | Evidence / preserved replacement |
| --- | --- |
| Unused volumetric sunlight mode | No shipped scene/config/production caller selected mode 2; only obsolete comparison tools/tests selected it. Default room mesh beams are retained. |
| `shaders/sunlight_mist.gdshader` and UID | Only the retired volumetric branch preloaded this shader. No remaining live source references. |
| FogVolume allocation/material and duplicated environment ownership in SunlightAtmosphere | Only used by the retired mode. Normal mesh mode and Spiritomb's off state do not use them. DungeonLighting's live preset environment handling is retained. |
| Beam discovery-mask buffers, per-floor image/texture allocation and refresh uploads | Only the retired volumetric shader sampled this mask; current mesh shader and ScreenFog do not. Beam activation still queries the same receiver/room brightness through `_update_visible()`. |
| `scripts/utils/point.gd`, `rectangle.gd` and UIDs | No external path or Point/Rectangle class consumers anywhere in runtime source, scenes, resources, tests or tools. Current authoritative code uses Vector2i/Rect2i. |

Removed obsolete volumetric/mask assertions and comparison iterations from the owning tests/capture helper. The capture helper retains beam off/on measurement. Main changes are comments correcting old loading-icon/height-map descriptions, not executable behavior.

Depth-aware ground fog and its legacy helpers were already removed by the preceding accepted commit; the audit did not restore them.

## Intentionally retained

- `Skeleton` and `Minotaur` are active regular-enemy and Drapion classes, not abandoned placeholder gameplay. Species-less fallback combat values are exercised by fixtures.
- Legacy ramps/three-level generation, benchmark modes, validation geometry, debug scenes and their rendering fallbacks are still referenced by explicit configurations/tests.
- Flow-cache/local-flow switches and BFS fallbacks are live AI implementations and comparison fixtures. Removing them would touch gameplay and is outside this cleanup.
- Renderer/material/stair/cliff/bridge/foliage toggles are referenced by current rendering branches, scoped boss material paths, owner checks or diagnostic scenes. A true default does not prove its opposite is unreachable. Their removal could change fixture behavior, material scope or rendered output, so they were retained.
- `atmospheric_fog_enabled` is the explicit user-requested live toggle. Beam off/mesh states are still needed by Spiritomb lighting.
- Loading/prepared-floor controls, debug lighting presets and performance overlays are live features, not unused rollback code.
- MusicManager is referenced by `project.godot` as an autoload. Native Pokemon source files, asset bake tools, license/provenance files and dated simulation reports remain.

## Documentation

Replaced stale AGENTS/README descriptions with the accepted six-floor baseline, current visual/fog/loading/audio ownership, spawn/pathfinding facts and strict no-gameplay-change guidance. Added [CURRENT_STATE](CURRENT_STATE.md) as the current overview. Updated modes/exports, combat/species snapshot, lighting presets, sunlight/cloud fog and test instructions. Added current-state pointers to older system references and historical labels to experiment/failure reports.

Superseded AGENTS, combat and lighting notes were preserved in [AGENTS_CHECKPOINT_ARCHIVE](AGENTS_CHECKPOINT_ARCHIVE.md). CODEX_HANDOFF is explicitly implementation history, with a current-state pointer; its old measurements/values are not silently presented as current guarantees. No archived benchmark or full-suite results were recomputed.

## Focused evidence

- Temporary before/after harness reconstructed the committed SunlightAtmosphere and its old shader from `14aa756` in ignored scratch files. Compared every room on seed 4 against cleaned code: exact receiver anchors, widths/lengths, safe/blocked results, support plans, mesh vertices/UVs/colours and material parameters; identical gameplay snapshot and generation/turn/enemy movement RNG states. PASS. Logs remain in `.godot/cleanup-equivalence*.log`.
- `validate_sunlight_atmosphere.gd`: PASS headless, covering current mesh/on-off states, upper-end range from every room tile, cached anchors, room exit concealment, solid-overhang rejection, environment preservation and entry/floor lifecycle.
- `validate_arena_material_scope.gd`: PASS, including Drapion/Spiritomb material scope and floor-6 beam suppression.
- `validate_spiritomb_reveal.gd`: PASS, including four defeats, arena rebuild, custom lighting/off state, live Spiritomb AI/moves/victory, HP/PP and restart cancellation.
- Normal Forward+ sunlight owner check and final reference/whitespace checks are recorded in the audit handoff completion entry.

No full suite, exports or sustained FPS benchmark were run. Known host certificate/cache/dummy-renderer/shutdown diagnostics are distinct from script/assertion failures. No performance gain is claimed beyond removing unused comparison nodes and mask allocation/uploads. Remaining balance choices and previously documented edge cases were not changed.
