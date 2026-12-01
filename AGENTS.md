# AGENTS.md — Visual AI Dungeon Project

## Start here

This project targets Godot **4.4.1** and GDScript: a 2.5D Mystery Dungeon crawler with authoritative 2D grid gameplay and 3D presentation. Assignment 6 starts from the implemented Assignment 5 baseline. Inspect relevant source and scene overrides; historical documents can be stale.

Read only the relevant sections of [docs/CODEX_HANDOFF.md](docs/CODEX_HANDOFF.md) for system details, configuration and evidence. Older checkpoints and the partially implemented Week 10 roadmap are preserved in [docs/AGENTS_CHECKPOINT_ARCHIVE.md](docs/AGENTS_CHECKPOINT_ARCHIVE.md); they are historical context, not active instructions. Follow the efficiency and testing policy below over historical testing guidance.

Prioritize working, maintainable, targeted changes. Do not add unrelated systems or runtime AI services. Assignment 6 features require user direction; do not assume unfinished roadmap proposals are implemented or newly requested.

## Beach floor (2026-12-01)

- User request, modeled on Stardew Valley's beach (hard water colour bands by depth, waves washing up the sand and back), chosen from private prototype renders. New foliage season `beach` (`OutOfBoundsFoliage.Season.BEACH`); the Demo scene sets `DungeonRenderer.out_of_bounds_floor_seasons` to beach, summer, winter, winter, none, none, so Demo Floor 1 is an island (the renderer default, used by main.tscn and the tests, stays summer-first).
- Terrain (`OutOfBoundsScenery.beach`, set by the renderer before setup): instead of rim, lowland and mountains, sand slopes from the foot of the rim (`BEACH_TOP` 0.35 below map level) down under the sea (`SEA_BELOW_MAP` 1.25 below map level) so the shoreline lies about `DungeonRenderer.beach_width` (8.0; widened from 6.4 at the user's request) tiles out, wandering by `SHORE_WANDER` with the rolling noise, plus low dunes near the rim. The terrain shader (`beach_amount`) paints sand on all but steep faces and darker wet sand up to the highest point the swash reached in the last ~second; stones keep their rock colour (COLOR.a 0).
- Sea (`OutOfBoundsScenery._build_sea`, `shaders/beach_water.gdshader`): one opaque flat plane around the whole map (south too, out to the horizon) at the top of the swash. Its shader reads the terrain heights from a per-floor `FORMAT_RF` texture: hard bands by depth (shallow, teal, blue, deep; seabed averaged over ~1 tile and a broad wobble so band edges curve smoothly), the waterline rising and falling by `beach_wave_reach` (0.12) every `beach_wave_period` (3.5 s) out of step along the coast (macro noise phase, shared with the wet sand), a foam edge, a fainter second foam line and Stardew-style currents: small, dense, curly squiggles drawn as even-width contour lines of a smooth swirling field (layered, warped sine waves), broken up by a second slow field and churning over time (`current_spacing` 0.21 tiles, `current_speed`, `current_strength` shader uniforms). Earlier sparkle dots, straight diagonal strokes and a cell network were tried and rejected by the user; discarded where the sand is above the water. Shaded with the terrain.
- Props: the team's palms (PalmTree_1-4 from Quaternius's Ultimate Platformer Pack, CC0; PalmTree_5, a short palm, and the bushes were tried and dropped at the user's request) about 45-50 per floor at `PALM_SCALE` 0.46 (about 2.1-2.4 tiles), sparse dune grass (`Grass_Large_Extruded`, about 30-40), plain Quaternius rocks near the dungeon and a few driftwood logs; nothing but rocks stands in the sea or swash. The kit's MTL files name no textures: `_beach_material()` binds `PalmTree_Leaves.png` (alpha scissor, two-sided), `PalmTree_Trunk.png` (supplied separately, saved from a WebP) with `PalmTree_Trunk_Normal.png`, and `Grass.png` by material name. Assets in `assets/environment/foliage/beach/`.
- Inspector (`DungeonRenderer`, Out-of-bounds scenery > Beach): `beach_width`, `beach_wave_period`, `beach_wave_reach`, `beach_water_shallow/_teal/_blue/_deep`, `beach_palm_density`, `beach_palm_size`; new floors only. Not covered by validation tests (the user verifies visually; none were run for this change). The user's own rocks were not supplied yet.

## Beach glints and wind gusts (2026-12-01)

- User request, approved from private prototype renders. Glints (`shaders/beach_water.gdshader`): rare, brief, crisp pure-white flashes on the current strokes only. Patches on a grid in the swirl coordinates (so they travel with the currents) each flash on their own timer (`pow(max(0, sin(TIME * rate * jitter + phase)), 30)`, thresholded) where a small blob overlaps a widened stroke; more likely where the swirl field's fake tilt (finite-difference gradient) reflects `sun_dir` (the scene's DirectionalLight3D, +basis.z) toward the camera; none in the shallowest band or on foam.
- Wind gusts (`shaders/wind_gusts.gdshader`, shown through a second `Snowfall` overlay via `Snowfall.set_overlay_shader()`, so it is world-anchored and under the HUD/loading screen; beach floors only): thin white wavy strokes with one or two shorter parallel lines, ending in an inward spiral curl (hand-drawn wind doodles, per the user's reference); drawn on from the tail, then wiped from the tail and faded, drifting while visible; faint blue-grey edge for contrast on sand. Gust timing (`shaders/beach_wind.gdshaderinc`, two channels, about one gust per channel every 16-22 s at frequency 1, about half the 1150x720 sky cells skip each gust) is shared with `shaders/palm_leaves.gdshader`, which replaces the palm leaf material and sways the crowns while a gust blows (world-space push scaled by height).
- Inspector (`DungeonRenderer`, Out-of-bounds scenery > Beach, live): `beach_glint_amount` (0.5) and `beach_glint_rate` (1.0), 0 = no glints; `beach_wind_gust_frequency` (1.0) and `beach_wind_strength` (1.0), 0 = no wind. Built on the three committed beach patches; separate uncommitted wave/current changes found in another scratch copy were not included. Not covered by validation tests (the user is adding them).

## Loading screen (2026-12-01)

- Floor loads take seconds (the user timed ~5.7 s per floor change), during which the screen used to sit black and still. Now every floor load that goes through `Main._begin_floor_introduction()` (stairs, R restart, starter selection, tutorial) shows `LoadingIndicator` (`scripts/ui/loading_indicator.gd`, a child of `FloorIntroduction` between its black overlay and the title): Pikachu's Head animation (8 poses of `Head-Anim.png`, one crop for all, nearest-filtered at 5x) cycled every 0.11 s of real time, a progress bar and, under it, the floor being loaded (`Main.loading_caption()`: "Floor 3", "Floor 5 - Cavern Depths" from `floor_subtitles`, or "Tutorial"). It replaces the floor title card (user request, 2026-12-01): after the load the screen itself fades to the floor (`FloorIntroduction.fade_out_loading()`, `fade_from_black_duration`), so the dungeon name and the arena title hold (`final_floor_text_hold_duration`) no longer show when the screen is used. Stage names are still passed to `set_progress()` but not displayed.
- `load_test_floor()` pauses only while `_loading_animated`: after generation, then `DungeonRenderer.render_dungeon_staged()` (same stages as `render_dungeon()`, which is now split into `_render_structure`, `_render_cave_background`, `_render_out_of_bounds_terrain`, `_render_stones`, foliage, `_render_finish*`), with `OutOfBoundsFoliage.populate()` pausing between its placement passes through `load_progress`. Each pause updates the screen and awaits one frame. After the load, presentation updates resume behind the screen, which stays up two more frames (GPU upload of the new view hidden behind it) and at least `Main.loading_minimum_seconds` (0.8), then fades. Headless (non-animated) runs keep the old title card (`reveal()`). `render_dungeon()` and synchronous `load_test_floor()` calls behave exactly as before.
- While the floor is loading, R is ignored (it would start a second load) and `Main._process` skips `update_presentation()` (the floor is half built). `get_entity_world_position()` returns flat ground before any floor exists (first loading frames). Headless runs load in one go unless `Main.force_animated_loading`; `Main.animated_loading` turns the screen off. Owner check `validate_loading_screen` (forced on: new run and stairs, several frames, forward-only progress, restart ignored, minimum time, staged floor identical to the one-go render). Appearance checked in a private windowed render.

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