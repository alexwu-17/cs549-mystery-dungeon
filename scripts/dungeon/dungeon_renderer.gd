class_name DungeonRenderer
extends Node3D


const TILE_SIZE: float = DungeonData.TILE_SIZE
const ELEVATION_HEIGHT: float = DungeonData.ELEVATION_HEIGHT
const FLOOR_THICKNESS: float = 0.2
const OCCLUSION_CLEAR_FRACTION: float = 0.6
var _visibility_materials := TerrainVisibilityMaterial.new()
var _visibility_center := Vector3.ZERO
var _terrain_occlusion := TerrainOcclusion.new()
var _using_player_occlusion := false
const STAIRS_VISUAL: PackedScene = preload("res://scenes/environment/stairs_placeholder.tscn")
const EXIT_STAIRS = preload("res://scripts/dungeon/exit_stairs_visual.gd")
## Disable and reload the floor to restore the original tilted illustration.
@export var solid_exit_stairs_enabled: bool = true
const RAMP_VISUAL: PackedScene = preload("res://scenes/environment/up_stairs.tscn")

var dungeon_data: DungeonData
var fog_visuals: Array[Dictionary] = []
var normal_material: StandardMaterial3D
var dim_material: StandardMaterial3D
var other_elevation_material: StandardMaterial3D
@export var other_elevation_fog_color: Color = Color(0.07, 0.07, 0.07)
@export_range(0.5, 1.0, 0.25) var conventional_wall_height_scale: float = 0.5
## Shared world-aligned beige stone. Reload floor after changing.
@export var floor_stone_material_enabled: bool = true
var _authored_final_floor: bool = false
var _arena_stone_surround: bool = false
var _arena_stone_materials: Dictionary = {}
## Optional pixel surface materials for environmental objects. Reload floor to compare.
@export var pixel_environment_enabled: bool = true
@export var floor_variation_enabled: bool = true
@export var floor_quarter_turns_enabled: bool = true
@export var upper_floor_quarter_turns_enabled: bool = true
@export_range(0.0, 0.1, 0.01) var floor_color_variation: float = 0.04
@export var floor_visual_seed: int = 0
@export_range(0.0, 1.0) var obstructing_wall_opacity: float = 0.2
@export var stair_seams_enabled: bool = true
## Small rock support faces and dark cobblestone steps; reload floor to compare.
@export var stair_stone_finish_enabled: bool = true
## Summer stair moss/plants and lower winter snow banks. Reload floor to compare.
@export var stair_nature_enabled: bool = true
@export var terrain_fill_enabled: bool = true
@export_range(0, 8) var terrain_fill_margin: int = 3
@export var upper_elevation_open_platforms: bool = true
## Experimental solid, faceted rocks. Disable and reload to restore layered cliffs.
@export var procedural_rock_cliffs_enabled: bool = true
@export var blended_rock_corners_enabled: bool = true
## Wider upper support and tile-blending stone shoulder. Zero restores the lip.
@export_range(0.0, 0.4, 0.01) var rock_upper_expansion: float = 0.36
## Summer ground clumps and low crevice plants on the rock cliffs; next render.
## Base drifts only; individual stones remain bare in winter.
@export var winter_cliff_snow_enabled: bool = true
@export var summer_cliff_banks_enabled: bool = true
@export var mossy_cliff_bases_enabled: bool = true
@export var cliff_base_flora_enabled: bool = true
@export_range(0.0, 2.0, 0.1) var cliff_base_flora_density: float = 1.0
@export_range(0.0, 3.0, 0.05) var upper_corridor_support_height: float = 1.0
## Straight elevated corridor tiles become wooden bridge tiles with railings and
## no stone support below (validated geometry only).
@export var upper_corridor_bridges_enabled: bool = true
## Share of bridge tiles drawn with the broken model (sagging rail, loose plank).
## Chosen per tile from coordinates and the floor's visual seed, not gameplay RNG.
@export_range(0.0, 1.0, 0.01) var upper_corridor_broken_bridge_ratio: float = 0.09
## Bridge decks are built from individual planks instead of the model's flat slab.
@export var bridge_planks_enabled: bool = true
@export_range(3, 12) var bridge_plank_count: int = 7
## Share of planks drawn old (greyer, slightly sunk) and broken (snapped, with a gap).
@export_range(0.0, 1.0, 0.01) var bridge_old_plank_ratio: float = 0.2
@export_range(0.0, 1.0, 0.01) var bridge_broken_plank_ratio: float = 0.1
@export var upper_terrain_mode: UpperTerrainVisuals.Mode = UpperTerrainVisuals.Mode.TERRACES
@export_range(0, 8) var upper_filler_max_distance: int = 3
@export_range(1, 3) var terrace_band_width: int = 1
@export var terrace_irregular_edges: bool = true
@export_range(1, 3) var terrace_protected_clearance: int = 1
var terrain_metrics: Dictionary = {}
@export var geometry_validation_enabled: bool = true
@export var geometry_diagnostics_enabled: bool = false
var geometry_plan: Dictionary = {}
var geometry_diagnostics: Dictionary = {}
var geometry_box_meshes: Dictionary = {}
var validated_geometry_active: bool = false
var terrain_fill_cells: Dictionary = {}
## Reversible exploration presentation: no lower walls/filler; landscape below bridges.
## Disable and reload the floor to restore the previous cliff-and-wall rendering.
@export var open_field_environment_enabled: bool = true
## Height and horizontal reach of the earthen bank below exploration floors.
## Applied on the next floor render; floors and gameplay elevations never move.
@export_range(0.2, 1.5, 0.05) var open_field_bank_height: float = 0.8
@export_range(0.4, 2.0, 0.05) var open_field_bank_width: float = 0.85
var open_field_environment_active := false
@export var cave_fill_enabled: bool = true
@export var cave_ceiling_variation_enabled: bool = true
@export_range(0.0, 0.1, 0.01) var cave_ceiling_color_variation: float = 0.03
@export_range(4, 16, 4) var cave_batch_chunk_size: int = 8
@export var cave_ground_blending_enabled: bool = true
@export var cave_ground_height_variation_enabled: bool = true
@export_range(0, 16, 1) var cave_scenery_border_width: int = 6
@export var cave_continuous_ground_enabled: bool = true
@export var cave_stone_mapping_enabled: bool = true
@export var cave_weathered_edges_enabled: bool = true
@export_group("Out-of-bounds scenery")
## Plateau terrain beyond the logical map (west, north and east). While enabled it
## replaces the flat border ground, apron and out-of-map filler on those sides.
@export var out_of_bounds_scenery_enabled: bool = true
## Tiles the terrain reaches beyond the map edge.
@export_range(4, 48, 1) var out_of_bounds_extent: int = 22
## How far below the map floor the lowland lies, in world units (one floor elevation is 3.0).
@export_range(0.0, 10.0, 0.05) var out_of_bounds_lowland_depth: float = 2.4
## Tiles over which the ground drops from the map edge to the lowland.
@export_range(0.1, 6.0, 0.05) var out_of_bounds_rim_width: float = 0.6
## Height of the lowland mountains above the lowland floor.
@export_range(0.0, 10.0, 0.05) var out_of_bounds_mountain_height: float = 2.8
## Tiles from the map edge until the mountains reach full height.
@export_range(0.1, 20.0, 0.1) var out_of_bounds_rise_distance: float = 1.6
## Typical width of one mountain, in tiles.
@export_range(1.0, 60.0, 0.1) var out_of_bounds_feature_size: float = 5.6
## Detail of smaller bumps on the larger forms (fractal gain).
@export_range(0.0, 1.0, 0.05) var out_of_bounds_roughness: float = 0.45
## Tiles over which heights return to the ground before the southern map edge.
@export_range(0.5, 30.0, 0.5) var out_of_bounds_south_fade: float = 10.0
## Share of the border fog palette lifted toward white for the sky-lit terrain.
@export_range(0.0, 1.0, 0.05) var out_of_bounds_shade_lift: float = 0.45
## Terrain shadows define the ridges seen from above.
@export var out_of_bounds_cast_shadows: bool = true
## Tiles of cave rock kept beyond the walkable outline before the terrain takes over.
@export_range(0, 3) var out_of_bounds_layout_margin: int = 1
## Width in tiles of the flat terrain ledge along the layout before the rim drops.
@export var out_of_bounds_ledge_width: float = 0.0
## Boulders and rubble on the out-of-bounds terrain (rendering only).
@export var out_of_bounds_stones_enabled: bool = true
## Multiplies how many boulders appear (rubble follows the boulders).
@export_range(0.0, 3.0, 0.05) var out_of_bounds_stone_density: float = 1.0
## Multiplies boulder and rubble size.
@export_range(0.25, 3.0, 0.05) var out_of_bounds_stone_size: float = 1.0
## How much lighter than the ground stones are on average (0 = same shade).
@export_range(-0.3, 0.5, 0.01) var out_of_bounds_stone_lift: float = 0.06
## Range of per-stone brightness around that average.
@export_range(0.0, 0.8, 0.01) var out_of_bounds_stone_shade_spread: float = 0.28
## Range of per-stone warm (brownish) to cool (bluish) shift.
@export_range(0.0, 0.3, 0.01) var out_of_bounds_stone_warmth_spread: float = 0.07
## Trees, bushes, plants, flowers, grass tufts and logs on the out-of-bounds
## terrain, by season (rendering only).
@export var out_of_bounds_foliage_enabled: bool = true
## Season per floor: "summer", "winter" or "none" (no foliage, bare rock).
## Floors past the end of the list repeat it from the start.
@export var out_of_bounds_floor_seasons: PackedStringArray = PackedStringArray(["summer", "summer", "winter", "winter", "none", "none"])
## Density multipliers per kind of foliage (0 removes that kind).
@export_range(0.0, 3.0, 0.05) var out_of_bounds_tree_density: float = 1.0
@export_range(0.0, 3.0, 0.05) var out_of_bounds_bush_density: float = 1.0
@export_range(0.0, 3.0, 0.05) var out_of_bounds_plant_density: float = 1.0
@export_range(0.0, 3.0, 0.05) var out_of_bounds_flower_density: float = 1.0
@export_range(0.0, 1.25, 0.05) var out_of_bounds_grass_density: float = 1.0
## Stumps and fallen logs.
@export_range(0.0, 3.0, 0.05) var out_of_bounds_wood_density: float = 1.0
## Strength of the green meadow paint on summer ground (0 = bare rock).
@export_range(0.0, 1.0, 0.05) var out_of_bounds_meadow_amount: float = 1.0
## Strength of the snow on winter ground and stone tops.
@export_range(0.0, 1.0, 0.05) var out_of_bounds_snow_amount: float = 0.85
@export_subgroup("Winter trees")
## Height range of the winter trees (dead trees and pines), in tiles. Each tree
## gets a height spread evenly in this range; near the dungeon edge, trees that
## would have to be shrunk below the minimum are left out. Applies to newly
## generated floors.
@export_range(0.5, 8.0, 0.1) var winter_tree_min_height: float = 2.0
@export_range(0.5, 8.0, 0.1) var winter_tree_max_height: float = 3.5
## Share of the pines' needle sprigs covered by snow (0 green, 1 all facing up).
## Applies live, like the frozen-pond settings.
@export_range(0.0, 1.0, 0.05) var winter_pine_snow_cover: float = 0.8:
	set(value):
		winter_pine_snow_cover = value
		if not is_instance_valid(out_of_bounds_scenery): return
		for child in out_of_bounds_scenery.get_children():
			if child is OutOfBoundsFoliage: child.apply_pine_snow(value)
@export_subgroup("Winter snowfall")
## Light falling snow over the screen on winter floors (live).
@export var winter_snowfall_enabled: bool = true:
	set(value):
		winter_snowfall_enabled = value
		_update_snowfall()
## Multiplies how many flakes fall (1 is about as many as Stardew Valley's petals).
@export_range(0.0, 3.0, 0.05) var winter_snowfall_density: float = 1.0:
	set(value):
		winter_snowfall_density = value
		_update_snowfall()
## Multiplies how fast the flakes fall.
@export_range(0.1, 3.0, 0.05) var winter_snowfall_speed: float = 2.0:
	set(value):
		winter_snowfall_speed = value
		_update_snowfall()
## Multiplies flake size.
@export_range(0.25, 3.0, 0.05) var winter_snowfall_size: float = 1.0:
	set(value):
		winter_snowfall_size = value
		_update_snowfall()
## Flake opacity.
@export_range(0.0, 1.0, 0.05) var winter_snowfall_opacity: float = 0.8:
	set(value):
		winter_snowfall_opacity = value
		_update_snowfall()
@export_subgroup("Floor moods")
## Mood per floor, like the seasons: "morning" (bright morning light and drifting
## pollen), "golden" (golden-hour light, fireflies) or "" (none). Floors past the end of the list repeat it.
@export var floor_moods: PackedStringArray = PackedStringArray(["morning", "golden", "", "", "", ""])
## Pollen and firefly amount (0 = none).
@export_range(0.0, 3.0, 0.05) var mood_particle_density: float = 1.0:
	set(value):
		mood_particle_density = value
		_update_mood_effects()
@export_subgroup("Frozen ponds")
## These apply live: changing them in the running game's remote Inspector
## updates the ice of the current floor at once.
## Base color of the clear ice.
@export var frozen_pond_ice_color: Color = Color(0.36, 0.51, 0.61):
	set(value):
		frozen_pond_ice_color = value
		_update_frozen_pond_ice()
## Share of the ice covered by white frost patches (0 clear, 1 all).
@export_range(0.0, 1.0, 0.05) var frozen_pond_frost_amount: float = 0.3:
	set(value):
		frozen_pond_frost_amount = value
		_update_frozen_pond_ice()
## How white the frost patches get.
@export_range(0.0, 1.0, 0.05) var frozen_pond_frost_strength: float = 0.2:
	set(value):
		frozen_pond_frost_strength = value
		_update_frozen_pond_ice()
@export_subgroup("")
@export_group("")
## Floor being rendered (set by Main before render_dungeon); picks the season.
var floor_number: int = 1
## Screen snowfall on winter floors (created on the first one).
var snowfall: Snowfall
## Pollen or fireflies over "morning"/"golden" floors (created on the first one).
var mood_particles: Snowfall
const SUMMER_MOTES_SHADER := preload("res://shaders/summer_motes.gdshader")
var cave_background: CaveTerrainBackdrop
var out_of_bounds_scenery: OutOfBoundsScenery
var cave_fill_active: bool = false
## Map cells the dungeon layout keeps (see layout_cells); the out-of-bounds
## terrain owns the rest north of the map's southern edge.
var terrain_kept: Dictionary = {}
var _occlusion_frame: int = -1
var _occlusion_context: Array = []
var _stone_variants: Dictionary = {}
var cave_rock_profiles: Dictionary = {}
var _rock_meshes: Dictionary = {}


## True while the out-of-bounds terrain owns the west, north and east surroundings.
## Requires the cave background (it supplies the remaining south border).
func out_of_bounds_owns_sides() -> bool:
	return out_of_bounds_scenery_enabled and cave_scenery_border_width > 0 and cave_fill_active


## Cells the layout does not keep, north of the map's southern edge, belong to the terrain then.
func is_terrain_owned_cell(data: DungeonData, cell: Vector2i) -> bool:
	return out_of_bounds_owns_sides() and cell.y < data.map_bounds.end.y and not kept_cells_for(data).has(cell)


## Retain only a local rock buffer. Interior pockets belong to the same
## seasonal landscape as the outside, rather than a row/column envelope.
static func layout_cells(data: DungeonData, margin: int = 1) -> Dictionary:
	var kept: Dictionary = {}
	for tile: Vector2i in data.tiles:
		if not data.is_walkable(tile): continue
		for y in range(-margin, margin + 1):
			for x in range(-margin, margin + 1):
				var cell := tile + Vector2i(x, y)
				if data.map_bounds.has_point(cell): kept[cell] = true
	return kept


func kept_cells_for(data: DungeonData) -> Dictionary:
	if data == dungeon_data and not terrain_kept.is_empty(): return terrain_kept
	return layout_cells(data, out_of_bounds_layout_margin)


## This floor's mood (floor_moods, repeating).
func floor_mood() -> String:
	if floor_moods.is_empty(): return ""
	return floor_moods[posmod(floor_number - 1, floor_moods.size())].strip_edges().to_lower()


## Shows pollen (morning) or fireflies (golden) over the current floor.
func _update_mood_effects() -> void:
	if not is_inside_tree(): return
	var mood := floor_mood() if is_instance_valid(out_of_bounds_scenery) else ""
	var show := mood in ["morning", "golden"] and mood_particle_density > 0.0
	if not is_instance_valid(mood_particles):
		if not show: return
		mood_particles = Snowfall.new()
		mood_particles.set_overlay_shader(SUMMER_MOTES_SHADER, "MoodParticles")
		add_child(mood_particles)
	mood_particles.visible = show
	mood_particles.apply({"mode": 1 if mood == "golden" else 0, "density": mood_particle_density})


## Shows the snowfall on winter floors (when enabled) and pushes its settings.
func _update_snowfall() -> void:
	if not is_inside_tree(): return
	var show := winter_snowfall_enabled and is_instance_valid(out_of_bounds_scenery) and floor_season() == OutOfBoundsFoliage.Season.WINTER
	# render_dungeon frees the renderer's children each floor, snowfall included.
	if not is_instance_valid(snowfall):
		if not show: return
		snowfall = Snowfall.new()
		add_child(snowfall)
	snowfall.visible = show
	snowfall.apply({"density": winter_snowfall_density, "speed": winter_snowfall_speed, "size": winter_snowfall_size, "opacity": winter_snowfall_opacity})


## Frozen-pond ice settings, as the foliage and ice shader take them.
func frozen_pond_settings() -> Dictionary:
	return {"ice_color": frozen_pond_ice_color, "frost_amount": frozen_pond_frost_amount, "frost_strength": frozen_pond_frost_strength}


## Pushes the frozen-pond settings to the current floor's ice (live edits).
func _update_frozen_pond_ice() -> void:
	if not is_instance_valid(out_of_bounds_scenery): return
	for child in out_of_bounds_scenery.get_children():
		if child is OutOfBoundsFoliage: child.apply_ice(frozen_pond_settings())


## Out-of-bounds season for floor_number (out_of_bounds_floor_seasons, repeating).
func floor_season() -> OutOfBoundsFoliage.Season:
	if out_of_bounds_floor_seasons.is_empty(): return OutOfBoundsFoliage.Season.NONE
	return OutOfBoundsFoliage.season_named(out_of_bounds_floor_seasons[posmod(floor_number - 1, out_of_bounds_floor_seasons.size())])


## Set while Main's loading screen is up (see render_dungeon_staged); called
## between stages as load_progress.call(stage_text, fraction) and awaited.
var load_progress: Callable
## Null for ordinary loading; shared by the hidden floor's incremental builders.
var background_build: RefCounted
var background_structure_planned := false


func render_dungeon(data: DungeonData, preserve_terrain: bool = false, structure_only: bool = false) -> bool:
	assert(background_build == null, "Hidden incremental renderers must use render_dungeon_staged")
	var early: Variant = _render_structure(data, preserve_terrain, structure_only)
	if early != null: return early
	if cave_fill_active:
		if not _render_cave_background(data): return false
		if _render_out_of_bounds_terrain(data):
			_render_stones(data)
			var foliage := _foliage_for_floor()
			if foliage != null:
				foliage.populate(out_of_bounds_scenery, _foliage_seed(data), floor_season(), _foliage_settings())
				out_of_bounds_scenery.diagnostics["foliage"] = foliage.counts
			_render_finish_out_of_bounds()
	_render_finish()
	return true


## Same result as render_dungeon(), but pauses between stages (and between
## foliage passes) through `progress`, awaited, so a loading screen can animate.
## Main's loading screen and hidden next-floor preparation share these stages.
## background_build adds finer checkpoints; ordinary loading has no budget.
func render_dungeon_staged(data: DungeonData, preserve_terrain: bool, progress: Callable) -> bool:
	load_progress = progress
	var early: Variant = await _render_structure_staged(data, preserve_terrain, false)
	if early != null:
		load_progress = Callable()
		return early
	await progress.call("Shaping the land", 0.45)
	if cave_fill_active:
		if not await _render_cave_background_staged(data):
			load_progress = Callable()
			return false
		if await _render_out_of_bounds_terrain_staged(data):
			await progress.call("Placing stones", 0.55)
			await _render_stones(data)
			if background_build != null and background_build.cancelled: return false
			var foliage := _foliage_for_floor()
			if foliage != null:
				await progress.call("Growing trees and plants", 0.6)
				foliage.load_progress = progress
				foliage.background_build = background_build
				await foliage.populate(out_of_bounds_scenery, _foliage_seed(data), floor_season(), _foliage_settings())
				foliage.load_progress = Callable()
				if background_build != null and background_build.cancelled: return false
				out_of_bounds_scenery.diagnostics["foliage"] = foliage.counts
			_render_finish_out_of_bounds()
	if background_build != null and background_build.cancelled: return false
	await progress.call("Finishing up", 0.92)
	await _render_finish()
	load_progress = Callable()
	return true


## Dungeon geometry (tiles, walls, terraces, fill). Returns null to continue
## with the scenery stages, or the final result when it already finished
## (a validation failure, or the structure-only fallback render).
func _plan_structure(data: DungeonData, preserve_terrain: bool, structure_only: bool) -> Variant:
	_authored_final_floor = preserve_terrain and floor_number == GameModeConfig.DEMO_FINAL_FLOOR
	_arena_stone_surround = preserve_terrain and floor_number == GameModeConfig.DRAPION_FLOOR
	_arena_stone_materials.clear()
	_using_player_occlusion = false
	_visibility_materials = TerrainVisibilityMaterial.new()
	_occlusion_context.clear()
	_stone_variants.clear()
	cave_rock_profiles.clear()
	_rock_meshes.clear()
	dungeon_data = data
	fog_visuals.clear()
	terrain_fill_cells.clear()
	terrain_metrics.clear()
	geometry_plan = {}
	cave_background = null
	out_of_bounds_scenery = null
	geometry_diagnostics = {"active": false, "repairs": [], "unresolved": [], "fallback": structure_only}
	validated_geometry_active = geometry_validation_enabled and terrain_fill_enabled and upper_elevation_open_platforms and upper_terrain_mode != UpperTerrainVisuals.Mode.UNLIMITED and not preserve_terrain and not data.legacy_ramp and data.room_elevations.has(1) and not data.room_elevations.has(-1)
	var flat_ground := geometry_validation_enabled and terrain_fill_enabled and upper_elevation_open_platforms and upper_terrain_mode != UpperTerrainVisuals.Mode.UNLIMITED and not preserve_terrain and not data.legacy_ramp and not data.room_elevations.has(1) and not data.room_elevations.has(-1)
	cave_fill_active = cave_fill_enabled and (validated_geometry_active or flat_ground) and data.map_bounds.has_area()
	open_field_environment_active = open_field_environment_enabled and out_of_bounds_owns_sides()
	terrain_kept = layout_cells(data, out_of_bounds_layout_margin) if out_of_bounds_owns_sides() else {}
	if open_field_environment_active:
		terrain_kept = {}
		for tile: Vector2i in data.tiles:
			if not data.is_walkable(tile): continue
			if upper_corridor_bridges_enabled and EnvironmentGeometryPlan.any_bridge_tile(data, tile): continue
			terrain_kept[tile] = true
	if validated_geometry_active:
		var original := TerrainFillVisuals.layout(data, terrain_fill_margin)
		var options := {"support_height": upper_corridor_support_height, "maximum": 0 if cave_fill_active else upper_filler_max_distance, "width": terrace_band_width,
			"irregular": terrace_irregular_edges, "clearance": terrace_protected_clearance, "pitch": 35.0, "mode": upper_terrain_mode, "wall_scale": conventional_wall_height_scale, "cave_caps": cave_fill_active, "bridges": upper_corridor_bridges_enabled, "cliffs": cave_fill_active, "open_field": open_field_environment_active, "rocks": cave_fill_active and procedural_rock_cliffs_enabled}
		var camera := get_viewport().get_camera_3d()
		if camera != null and camera.get("pitch_degrees") != null: options.pitch = float(camera.get("pitch_degrees"))
		geometry_plan = EnvironmentGeometryPlan.build(data, original, options, structure_only)
		var checked := EnvironmentGeometryPlan.repair(geometry_plan, data, original)
		geometry_plan = checked.plan
		# Decorative boundary filler outside the map would stand above the lowered
		# plateau terrain; drop it on the terrain-owned sides. Required structure
		# (walls, foundations, supports) always lies inside the map.
		var kept: Array = []
		for element in geometry_plan.elements:
			if not is_terrain_owned_cell(data, element.cell): kept.append(element)
		geometry_plan.elements = kept
		if options.rocks: RockCliffs.prepare(geometry_plan.elements,data)
		elif cave_fill_active: CliffFoundation.prepare(geometry_plan.elements)
		if cave_fill_active and not options.cliffs:
			CaveTerrainBackdrop.refine_boundaries(data, geometry_plan.elements, floor_visual_seed, cave_ground_height_variation_enabled)
		geometry_diagnostics.active = true
		geometry_diagnostics.repairs = checked.repairs
		var applied_depth := clampf(upper_corridor_support_height, 0.1, ELEVATION_HEIGHT / 3.0)
		if not options.cliffs and not is_equal_approx(applied_depth, upper_corridor_support_height):
			geometry_diagnostics.repairs.append({"code": "clamped_walkway_depth", "requested": upper_corridor_support_height, "applied": applied_depth})
		geometry_diagnostics.unresolved = checked.unresolved
		if not checked.unresolved.is_empty():
			if not structure_only:
				push_warning("Environmental plan rejected; rebuilding required structure without terraces: " + str(checked.unresolved))
				var reasons: Array = checked.unresolved.duplicate(true)
				var restored := render_dungeon(data, preserve_terrain, true)
				geometry_diagnostics["fallback_reasons"] = reasons
				return restored
			push_error("Environmental structure could not be validated: " + str(checked.unresolved))
			return false
	if cave_fill_active and cave_continuous_ground_enabled and cave_weathered_edges_enabled and not geometry_plan.get("options", {}).get("cliffs", false):
		cave_rock_profiles = CaveRockSlopes.prepare(data,geometry_plan.get("elements",[]),self)
	if normal_material == null:
		normal_material = StandardMaterial3D.new()
		dim_material = StandardMaterial3D.new()
		dim_material.albedo_color = Color(0.22, 0.22, 0.22)
		other_elevation_material = StandardMaterial3D.new()
	other_elevation_material.albedo_color = other_elevation_fog_color
	return null


func _render_structure(data: DungeonData, preserve_terrain: bool, structure_only: bool) -> Variant:
	# Callable.call permits a synchronous result from the conditional coroutine.
	# No checkpoint can suspend when background_build is null.
	assert(background_build == null)
	return _render_structure_staged.call(data, preserve_terrain, structure_only)


func _render_structure_staged(data: DungeonData, preserve_terrain: bool, structure_only: bool) -> Variant:
	if not background_structure_planned:
		var early: Variant = _plan_structure(data, preserve_terrain, structure_only)
		if early != null: return early
	background_structure_planned = false

	for child in get_children():
		child.free()

	for grid_position: Vector2i in dungeon_data.tiles:
		if background_build != null and not await background_build.checkpoint(): return false
		var tile_type: DungeonData.TileType = dungeon_data.get_tile(grid_position)

		if tile_type == DungeonData.TileType.VOID:
			continue
		if tile_type == DungeonData.TileType.WALL:
			continue # Boundary models are owned by their neighboring walkable tiles.

		if tile_type == DungeonData.TileType.RAMP:
			if dungeon_data.ramp_tiles.has(grid_position):
				if dungeon_data.ramp_tiles[grid_position].index == 0:
					create_ramp_segment(dungeon_data.ramp_segments[dungeon_data.ramp_tiles[grid_position].segment])
			else:
				create_ramp_tile(grid_position)
		elif tile_type == DungeonData.TileType.STAIRS:
			create_stairs_tile(grid_position)
		else:
			create_floor_tile(grid_position)
	if validated_geometry_active:
		for record in geometry_plan.elements:
			if background_build != null and not await background_build.checkpoint(): return false
			create_planned_element(record)
		if not verify_environment_geometry():
			if background_build != null: return false
			if not structure_only:
				var reasons: Array = geometry_diagnostics.unresolved.duplicate(true)
				push_warning("Environmental instances rejected; rebuilding structure-only visual fallback: " + str(reasons))
				var restored := render_dungeon(data, preserve_terrain, true)
				geometry_diagnostics["fallback_reasons"] = reasons
				return restored
			push_error("Environmental structure failed instance validation: " + str(geometry_diagnostics.unresolved))
			return false
	elif terrain_fill_enabled:
		create_terrain_fill(preserve_terrain)
	return null


## Cave rock backing around the layout (cave fill floors only). False on an
## invalid backdrop.
func _render_cave_background(data: DungeonData) -> bool:
	assert(background_build == null)
	return _render_cave_background_staged.call(data)


func _render_cave_background_staged(data: DungeonData) -> bool:
	var covered: Dictionary = {}
	for record in geometry_plan.get("elements", []):
		if record.purpose in [EnvironmentGeometryPlan.BOUNDARY, EnvironmentGeometryPlan.TERRACE]: covered[record.cell] = record
	if not validated_geometry_active:
		for cell in terrain_fill_cells:
			# In a flat map all emitted legacy filler is solid lower backing.
			covered[cell] = true
	cave_background = CaveTerrainBackdrop.new()
	cave_background.name = "CaveBackground"
	add_child(cave_background)
	await cave_background.setup(data, covered, self)
	if background_build != null and background_build.cancelled: return false
	geometry_diagnostics["cave_background"] = cave_background.diagnostics
	if not cave_background.diagnostics.violations.is_empty():
		push_error("Invalid bounded cave background: " + str(cave_background.diagnostics.violations))
		return false
	if geometry_diagnostics_enabled: print("CAVE BACKGROUND ", cave_background.diagnostics)
	return true


## The out-of-bounds terrain around the kept layout. False when this floor has
## none (disabled, no border, or no cave backing records).
func _render_out_of_bounds_terrain(data: DungeonData) -> bool:
	assert(background_build == null)
	return _render_out_of_bounds_terrain_staged.call(data)


func _render_out_of_bounds_terrain_staged(data: DungeonData) -> bool:
	if not (out_of_bounds_scenery_enabled and cave_scenery_border_width > 0 and (open_field_environment_active or not cave_background.records.is_empty())):
		return false
	out_of_bounds_scenery = OutOfBoundsScenery.new()
	out_of_bounds_scenery.name = "OutOfBoundsScenery"
	add_child(out_of_bounds_scenery)
	await out_of_bounds_scenery.setup(data, cave_background, self)
	if background_build != null and background_build.cancelled: return false
	return true


func _render_stones(data: DungeonData) -> void:
	if out_of_bounds_stones_enabled:
		var stones := OutOfBoundsStones.new()
		out_of_bounds_scenery.add_child(stones)
		stones.background_build = background_build
		await stones.populate(out_of_bounds_scenery, floor_visual_seed * 31 + OutOfBoundsScenery.layout_key(data), {
			"density": out_of_bounds_stone_density, "size": out_of_bounds_stone_size, "lift": out_of_bounds_stone_lift,
			"pixel_assets": pixel_environment_enabled, "shade_spread": out_of_bounds_stone_shade_spread, "warmth_spread": out_of_bounds_stone_warmth_spread})
		out_of_bounds_scenery.diagnostics["stones"] = stones.counts


## Creates this floor's (empty) foliage node, or returns null when the season
## has none. The caller runs populate() with _foliage_seed/_foliage_settings.
func _foliage_for_floor() -> OutOfBoundsFoliage:
	var season := floor_season()
	if not out_of_bounds_foliage_enabled or season == OutOfBoundsFoliage.Season.NONE: return null
	var foliage := OutOfBoundsFoliage.new()
	out_of_bounds_scenery.add_child(foliage)
	return foliage


func _foliage_settings() -> Dictionary:
	return {
		"trees": out_of_bounds_tree_density, "bushes": out_of_bounds_bush_density, "plants": out_of_bounds_plant_density,
		"flowers": out_of_bounds_flower_density, "grass": out_of_bounds_grass_density, "wood": out_of_bounds_wood_density,
		"meadow": out_of_bounds_meadow_amount, "snow": out_of_bounds_snow_amount,
		"pixel_assets": pixel_environment_enabled, "ice": frozen_pond_settings(), "pine_snow": winter_pine_snow_cover,
		"stair_flora": stair_stone_finish_enabled and stair_moss_active(), "cliff_flora": cliff_base_flora_enabled, "cliff_density": cliff_base_flora_density,
		"tree_min": winter_tree_min_height, "tree_max": winter_tree_max_height}


func _foliage_seed(data: DungeonData) -> int:
	return floor_visual_seed * 31 + OutOfBoundsScenery.layout_key(data) + 77


func _render_finish_out_of_bounds() -> void:
	out_of_bounds_scenery.apply_shade(dim_material.albedo_color)
	geometry_diagnostics["out_of_bounds"] = out_of_bounds_scenery.diagnostics


func _render_finish() -> void:
	_update_snowfall()
	_update_mood_effects()
	await _terrain_occlusion.setup(fog_visuals, background_build)
	if background_build != null and background_build.cancelled: return
	# Pipeline warmup draws proxies under the active camera. Keep it behind the
	# loading screen rather than introducing shader compilation during gameplay.
	if background_build == null: _visibility_materials.warm_up(self, fog_visuals, pixel_environment_enabled, stair_stone_finish_enabled)


func activate_prepared_floor() -> void:
	background_build = null
	process_mode = Node.PROCESS_MODE_INHERIT
	show()
	_update_snowfall()
	_update_mood_effects()
	_visibility_materials.warm_up(self, fog_visuals, pixel_environment_enabled, stair_stone_finish_enabled)


func create_planned_element(record: Dictionary) -> void:
	var bounds: AABB = record.bounds
	var mesh := MeshInstance3D.new()
	mesh.name = record.purpose
	var tint := ModularDungeonVisuals.FILL_COLOR
	var cliff: bool = geometry_plan.get("options", {}).get("cliffs", false) and record.purpose in [EnvironmentGeometryPlan.FOUNDATION, EnvironmentGeometryPlan.WALKWAY, EnvironmentGeometryPlan.TERRACE]
	var rocks: bool = cliff and geometry_plan.options.get("rocks", false)
	var ceiling: bool = not cliff and cave_fill_active and record.purpose in [EnvironmentGeometryPlan.BOUNDARY, EnvironmentGeometryPlan.TERRACE]
	if rocks:
		var moss := mossy_cliff_bases_enabled and floor_season() == OutOfBoundsFoliage.Season.SUMMER_SPRING
		var shape: Array = ["rocks", record.id, floor_visual_seed, moss, blended_rock_corners_enabled, rock_upper_expansion]
		if not _rock_meshes.has(shape): _rock_meshes[shape] = RockCliffs.mesh(record, floor_visual_seed, moss, blended_rock_corners_enabled, rock_upper_expansion)
		mesh.mesh = _rock_meshes[shape]
		record["visual_bounds"] = AABB(mesh.mesh.get_aabb().position+bounds.get_center(),mesh.mesh.get_aabb().size)
		record["upper_expansion"] = rock_upper_expansion
		mesh.position = bounds.get_center()
		tint = Color.WHITE
	elif cliff:
		var shape: Array = [bounds.size, record.cliff_offsets]
		if not _rock_meshes.has(shape): _rock_meshes[shape] = CliffFoundation.mesh(record)
		mesh.mesh = _rock_meshes[shape]
		mesh.position = bounds.get_center()
	elif record.purpose == EnvironmentGeometryPlan.BOUNDARY or ceiling:
		if record.has("rock_profile"):
			var shape := CaveRockSlopes.shape_key(record)
			if not _rock_meshes.has(shape): _rock_meshes[shape] = CaveRockSlopes.mesh(record)
			mesh.mesh = _rock_meshes[shape]
		else:
			mesh.mesh = TerrainFillVisuals.cave_mesh(bounds.size.y) if cave_fill_active else TerrainFillVisuals.mesh(bounds.size.y, record.detailed)
		mesh.position = Vector3(record.cell.x, bounds.end.y, record.cell.y)
		if cave_fill_active and cave_ceiling_variation_enabled and not record.has("rock_profile"): mesh.rotation.y = float(posmod(floor_hash(record.cell), 4)) * PI / 2.0
	else:
		var key := "%s:%s:%s" % [record.purpose, bounds.size, record.layer]
		if not geometry_box_meshes.has(key):
			var box := BoxMesh.new()
			box.size = bounds.size
			box.material = TerrainFillVisuals.material()
			geometry_box_meshes[key] = box
		mesh.mesh = geometry_box_meshes[key]
		mesh.position = bounds.get_center()
		if record.purpose == EnvironmentGeometryPlan.FOUNDATION:
			tint = tint.darkened([0.14, 0.02, 0.09][record.layer])
	add_child(mesh)
	var covered: Array[Vector2i] = []
	covered.assign(record.get("cells", [Vector2i(record.cell)]))
	register_fog_visual(mesh, covered, false, true)
	var visual: Dictionary = fog_visuals.back()
	visual["purpose"] = record.purpose
	visual["plan_id"] = record.id
	visual["owner"] = record.owner
	mesh.set_meta("geometry_purpose", record.purpose)
	mesh.set_meta("geometry_owner", record.owner)
	mesh.set_meta("geometry_id", record.id)
	visual.materials[0] = ModularDungeonVisuals.materials(mesh.mesh.surface_get_material(0), dim_material.albedo_color, other_elevation_material.albedo_color, tint)
	if ceiling:
		var factor := 1.0
		if cave_ceiling_variation_enabled: factor += (float(posmod(floor_hash(record.cell) / 4, 9)) / 4.0 - 1.0) * cave_ceiling_color_variation
		visual.materials[1] = ModularDungeonVisuals.materials(mesh.mesh.surface_get_material(1), dim_material.albedo_color, other_elevation_material.albedo_color, ModularDungeonVisuals.FILL_COLOR * Color(factor, factor, factor, 1))
	# Keep the existing three fog states and selective transparency ownership.
	# Duplicate cached variants before adding optional world-space stone detail.
	if cave_stone_mapping_enabled and not rocks and record.purpose != EnvironmentGeometryPlan.WALKWAY:
		for surface in range(visual.materials.size()):
			for state in range(visual.materials[surface].size()):
				var original: StandardMaterial3D = visual.materials[surface][state]
				var key := original.get_instance_id()
				if not _stone_variants.has(key):
					var stone: StandardMaterial3D = original.duplicate()
					CaveStoneMaterial.configure(stone)
					_stone_variants[key] = stone
				visual.materials[surface][state] = _stone_variants[key]
	if record.purpose == EnvironmentGeometryPlan.WALKWAY:
		visual["support"] = true
	else:
		visual.filler = true
		visual.candidate = true
		visual.fill_owner = record.owner
		visual.fill_elevation = dungeon_data.get_elevation(record.owner)
		visual.fill_distance = record.get("distance", 1)


func verify_environment_geometry() -> bool:
	if not validated_geometry_active: return true
	var registered: Dictionary = {}
	for visual in fog_visuals:
		if is_instance_valid(visual.get("mesh")): registered[visual.mesh.get_instance_id()] = true
	for child in get_children():
		if child is MeshInstance3D and not registered.has(child.get_instance_id()):
			geometry_diagnostics.repairs.append({"code": "unregistered_mesh", "id": child.name, "cell": Vector2i(roundi(child.position.x), roundi(child.position.z))})
			child.free()
	var problems := EnvironmentGeometryPlan.inspect_instances(geometry_plan, dungeon_data, fog_visuals)
	geometry_diagnostics["initial_violations"] = problems.duplicate(true)
	var records: Dictionary = {}
	for record in geometry_plan.elements: records[record.id] = record
	# One bounded local repair pass. Required structure is never omitted for camera
	# clearance; runtime selective fading handles genuine sprite obstruction.
	for problem in problems:
		if problem.code == "orphan_unplanned_instance":
			for index in range(fog_visuals.size() - 1, -1, -1):
				if is_instance_valid(fog_visuals[index].get("mesh")) and fog_visuals[index].mesh.get_instance_id() == problem.instance:
					fog_visuals[index].mesh.free()
					fog_visuals.remove_at(index)
			geometry_diagnostics.repairs.append(problem)
			continue
		if problem.code == "unexpected_instance":
			for index in range(fog_visuals.size() - 1, -1, -1):
				if fog_visuals[index].get("plan_id", "") == problem.id:
					if is_instance_valid(fog_visuals[index].get("mesh")): fog_visuals[index].mesh.free()
					fog_visuals.remove_at(index)
			geometry_diagnostics.repairs.append(problem)
			continue
		if not records.has(problem.id): continue
		if problem.code not in ["missing_instance", "misplaced_instance", "duplicate_instance"]: continue
		for index in range(fog_visuals.size() - 1, -1, -1):
			if fog_visuals[index].get("plan_id", "") == problem.id:
				if is_instance_valid(fog_visuals[index].get("mesh")): fog_visuals[index].mesh.free()
				fog_visuals.remove_at(index)
		create_planned_element(records[problem.id])
		geometry_diagnostics.repairs.append(problem)
	geometry_diagnostics.unresolved = EnvironmentGeometryPlan.inspect_instances(geometry_plan, dungeon_data, fog_visuals)
	var expected: Dictionary = {}
	var actual: Dictionary = {}
	for record in geometry_plan.elements: expected[record.purpose] = int(expected.get(record.purpose, 0)) + 1
	for visual in fog_visuals: actual[visual.purpose] = int(actual.get(visual.purpose, 0)) + 1
	geometry_diagnostics["expected_planned"] = expected
	var expected_surfaces: Dictionary = {}
	for record in geometry_plan.surfaces: expected_surfaces[record.purpose] = int(expected_surfaces.get(record.purpose, 0)) + 1
	geometry_diagnostics["expected_surface_cells"] = expected_surfaces
	geometry_diagnostics["actual_meshes"] = actual
	geometry_diagnostics["validated"] = geometry_diagnostics.unresolved.is_empty()
	if geometry_diagnostics_enabled: print("ENVIRONMENT GEOMETRY ", geometry_diagnostics)
	return geometry_diagnostics.validated


func create_terrain_fill(preserve_terrain: bool = false) -> void:
	if open_field_environment_active: return
	var layout := TerrainFillVisuals.layout(dungeon_data, terrain_fill_margin)
	var mode := upper_terrain_mode if upper_elevation_open_platforms and not preserve_terrain else UpperTerrainVisuals.Mode.UNLIMITED
	var pitch := 35.0
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.get("pitch_degrees") != null: pitch = float(camera.get("pitch_degrees"))
	layout = UpperTerrainVisuals.prepare(dungeon_data, layout, mode, upper_filler_max_distance, terrace_band_width, terrace_irregular_edges, terrace_protected_clearance, pitch)
	terrain_metrics = layout.metrics
	terrain_fill_cells = layout.cells
	for cell in terrain_fill_cells.keys():
		if is_terrain_owned_cell(dungeon_data, cell): terrain_fill_cells.erase(cell)
	var ground_rules: Dictionary = CaveTerrainBackdrop.ground_rules(dungeon_data, {}) if cave_fill_active else {}
	var wall_top := TerrainFillVisuals.wall_top_offset(FLOOR_THICKNESS / 2.0)
	for tile: Vector2i in terrain_fill_cells:
		var entry: Dictionary = terrain_fill_cells[tile]
		# Upper walkways stay narrow. Their support is directly below the floor,
		# rather than the old wall-height filler spreading into neighboring void.
		if is_open_upper_tile(entry.owner) and dungeon_data.get_tile(entry.owner) == DungeonData.TileType.CORRIDOR:
			continue
		var open_platform := is_open_upper_tile(entry.owner)
		var top: float = entry.get("top", entry.height * ELEVATION_HEIGHT + (FLOOR_THICKNESS / 2.0 if open_platform else wall_top))
		if dungeon_data.get_elevation(entry.owner) == 0 and dungeon_data.get_tile(entry.owner) != DungeonData.TileType.RAMP:
			top = TerrainFillVisuals.wall_top_offset(FLOOR_THICKNESS / 2.0, conventional_wall_height_scale)
			if cave_fill_active and cave_ground_height_variation_enabled and dungeon_data.map_bounds.has_point(tile) and CaveTerrainBackdrop.can_vary(tile, ground_rules):
				top = CaveTerrainBackdrop.varied_top(tile, floor_visual_seed)
		var fill := MeshInstance3D.new()
		fill.name = "TerrainFill"
		# Drapion's entire surround uses the authored Blender FLOOR relief,
		# like Floor 6's AuthoredStoneCaps, rather than flat distant boxes.
		var detailed_cap: bool = _arena_stone_surround or (entry.distance == 1 and not open_platform and not entry.get("decorative", false))
		fill.mesh = TerrainFillVisuals.mesh(top - float(layout.base), detailed_cap)
		fill.position = Vector3(tile.x * TILE_SIZE, top, tile.y * TILE_SIZE)
		add_child(fill)
		register_fog_visual(fill, [tile], false, true)
		var visual: Dictionary = fog_visuals.back()
		visual.filler = true
		visual.candidate = true
		visual.fill_owner = entry.owner
		visual.fill_elevation = entry.elevation
		visual.fill_distance = entry.distance
	for skirt in layout.skirts:
		create_platform_skirt(skirt)


func create_platform_skirt(entry: Dictionary) -> void:
	var tile: Vector2i = entry.owner
	var direction: Vector2i = entry.direction
	var box := BoxMesh.new()
	box.size = Vector3(0.04 if direction.x != 0 else TILE_SIZE, entry.top - entry.bottom, 0.04 if direction.y != 0 else TILE_SIZE)
	box.material = TerrainFillVisuals.material()
	var mesh := MeshInstance3D.new()
	mesh.name = "PlatformStoneEdge"
	mesh.mesh = box
	mesh.position = Vector3(tile.x * TILE_SIZE + direction.x * (TILE_SIZE / 2.0 - 0.02), (entry.top + entry.bottom) / 2.0, tile.y * TILE_SIZE + direction.y * (TILE_SIZE / 2.0 - 0.02))
	add_child(mesh)
	register_fog_visual(mesh, [tile], false, true)
	var visual: Dictionary = fog_visuals.back()
	visual.filler = true
	visual.fill_owner = tile
	visual.fill_elevation = 1
	visual.fill_distance = 1
	visual["platform_edge"] = true
	visual["edge_direction"] = direction
	visual.materials[0] = ModularDungeonVisuals.materials(box.material, dim_material.albedo_color, other_elevation_material.albedo_color, ModularDungeonVisuals.FILL_COLOR)


func create_floor_tile(grid_position: Vector2i) -> void:
	if validated_geometry_active and upper_corridor_bridges_enabled and EnvironmentGeometryPlan.bridge_tile(dungeon_data, grid_position):
		create_bridge_tile(grid_position)
		return
	if validated_geometry_active and upper_corridor_bridges_enabled and EnvironmentGeometryPlan.bridge_corner_tile(dungeon_data, grid_position):
		create_bridge_corner_tile(grid_position)
		return
	if validated_geometry_active and upper_corridor_bridges_enabled and EnvironmentGeometryPlan.bridge_platform_tile(dungeon_data, grid_position):
		create_bridge_platform_tile(grid_position)
		return
	if is_open_upper_tile(grid_position):
		var angle := 0.0
		if upper_floor_quarter_turns_enabled and floor_variation_enabled and floor_quarter_turns_enabled and dungeon_data.get_tile(grid_position) in [DungeonData.TileType.FLOOR, DungeonData.TileType.CORRIDOR] and not dungeon_data.reserved_transitions.has(grid_position):
			angle = float(posmod(floor_hash(grid_position),4))*PI/2.0
		for index in range(ModularDungeonVisuals.FLOOR.get_surface_count()):
			create_asset_surface(grid_position, ModularDungeonVisuals.surface_mesh(ModularDungeonVisuals.FLOOR, index), angle, false)
		if dungeon_data.get_tile(grid_position) == DungeonData.TileType.CORRIDOR and not validated_geometry_active:
			create_upper_corridor_support(grid_position)
		return
	var edges: Array[Vector2i] = []
	if open_field_environment_active and dungeon_data.get_elevation(grid_position) == 0:
		for index in range(ModularDungeonVisuals.FLOOR.get_surface_count()):
			var angle := float(posmod(floor_hash(grid_position), 4)) * PI / 2.0 if index == 0 and can_vary_floor(grid_position) and floor_quarter_turns_enabled else 0.0
			create_asset_surface(grid_position, ModularDungeonVisuals.surface_mesh(ModularDungeonVisuals.FLOOR, index), angle, false)
		return
	for direction: Vector2i in DungeonData.CARDINALS:
		if dungeon_data.get_tile(grid_position + direction) in [DungeonData.TileType.WALL, DungeonData.TileType.VOID]:
			edges.append(direction)
	var source: Mesh = ModularDungeonVisuals.FLOOR
	var rotation_angle: float = 0.0
	# Authored walls face +Z; the corner occupies +Z and +X.
	if edges.size() == 1:
		source = ModularDungeonVisuals.FLOOR_WALL
		rotation_angle = atan2(float(edges[0].x), float(edges[0].y))
	elif edges.size() == 2 and edges[0] != -edges[1]:
		source = ModularDungeonVisuals.CORNER
		for turn in range(4):
			var direction := Vector2i.DOWN
			for step in range(turn): direction = Vector2i(direction.y, -direction.x)
			if edges.has(direction) and edges.has(Vector2i(direction.y, -direction.x)):
				rotation_angle = turn * PI / 2.0
				break
	for index in range(source.get_surface_count()):
		var angle := rotation_angle
		if source == ModularDungeonVisuals.FLOOR and index == 0 and can_vary_floor(grid_position) and floor_quarter_turns_enabled:
			angle += float(posmod(floor_hash(grid_position), 4)) * PI / 2.0
		create_asset_surface(grid_position, ModularDungeonVisuals.surface_mesh(source, index), angle, index > 0)
	if source == ModularDungeonVisuals.FLOOR:
		for direction in edges:
			create_asset_surface(grid_position, ModularDungeonVisuals.WALL, atan2(float(direction.x), float(direction.y)), true)


## Wooden bridge deck plus railing posts. The deck is the tile's floor surface
## (its top sits exactly on the floor plane); railings run along the open sides.
## Plank decks are generated once per (kind, tile hash, settings) and reused on
## re-renders, like the other shared floor meshes (re-rendering the same floor
## gives the same mesh objects). Bounded: cleared when it grows large.
var _bridge_decks: Dictionary = {}
func _bridge_deck(kind: String, seed_value: int) -> ArrayMesh:
	var key := [kind, seed_value, bridge_plank_count, bridge_old_plank_ratio, bridge_broken_plank_ratio]
	if not _bridge_decks.has(key):
		if _bridge_decks.size() > 512: _bridge_decks.clear()
		_bridge_decks[key] = BridgePlanks.deck(seed_value, bridge_plank_count, bridge_old_plank_ratio, bridge_broken_plank_ratio) if kind == "straight" else BridgeCorner.deck(seed_value, bridge_old_plank_ratio, bridge_broken_plank_ratio)
	return _bridge_decks[key]


func create_bridge_tile(tile: Vector2i) -> void:
	var along_z := dungeon_data.is_walkable(tile + Vector2i.UP)
	var scale := ModularDungeonVisuals.SOURCE_SCALE * TILE_SIZE
	var floor_top := dungeon_data.get_elevation(tile) * ELEVATION_HEIGHT + FLOOR_THICKNESS / 2.0
	var broken := is_broken_bridge(tile)
	var model := ModularDungeonVisuals.BRIDGE_BROKEN if broken else ModularDungeonVisuals.BRIDGE
	var deck_top := ModularDungeonVisuals.bridge_deck_top(model)
	var deck_index := ModularDungeonVisuals.bridge_deck_surface(model)
	for index in range(model.get_surface_count()):
		var deck := index == deck_index
		var mesh: Mesh = ModularDungeonVisuals.surface_mesh(model, index)
		if deck and bridge_planks_enabled:
			# Per-tile planks from a coordinate hash; the middle plank keeps the floor plane.
			mesh = _bridge_deck("straight", floor_hash(tile))
		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		visual.scale = Vector3.ONE * scale
		# The model's railings run along its Z axis; turn it for east-west bridges.
		visual.rotation.y = 0.0 if along_z else PI / 2.0
		# Half the broken tiles turn around so the damaged rail lands on either side.
		if broken and is_flipped_bridge(tile): visual.rotation.y += PI
		visual.position = grid_to_world(tile, dungeon_data.get_elevation(tile))
		visual.position.y = floor_top - deck_top * scale
		add_child(visual)
		register_fog_visual(visual, [tile], false, true)
		var registered: Dictionary = fog_visuals.back()
		if broken and index == ModularDungeonVisuals.bridge_loose_plank_surface():
			registered["bridge_grain_axis"] = ModularDungeonVisuals.bridge_loose_plank_axis()
		var source: Material = mesh.surface_get_material(0)
		# The OBJ's Kd is Blender's linear color; Godot reads it as sRGB, which
		# renders the wood near black. Convert so it matches the authored look.
		# Plank decks are vertex-colored; their wood tone comes from the model's own deck.
		var authored_source: Material = model.surface_get_material(deck_index) if deck else source
		var authored: Color = authored_source.albedo_color if authored_source is StandardMaterial3D else Color(0.212231, 0.124772, 0.082283)
		var wood: Color = authored.linear_to_srgb()
		registered.materials[0] = ModularDungeonVisuals.materials(source, dim_material.albedo_color, other_elevation_material.albedo_color, wood)
		if not deck:
			registered.purpose = EnvironmentGeometryPlan.BRIDGE_RAIL
			visual.set_meta("geometry_purpose", EnvironmentGeometryPlan.BRIDGE_RAIL)


## Curved 90-degree bridge tile: plank deck (the tile's floor surface, top on the
## floor plane) plus the model's posts and rails along the turn.
func create_bridge_corner_tile(tile: Vector2i) -> void:
	var sides := EnvironmentGeometryPlan.bridge_corner_sides(dungeon_data, tile)
	# The canonical piece opens to +X and +Z; find the quarter turn that matches.
	var angle := 0.0
	for turn in range(4):
		var basis := Basis(Vector3.UP, turn * PI / 2.0)
		var a := basis * Vector3.RIGHT
		var b := basis * Vector3.BACK
		var want := [Vector3(sides[0].x, 0, sides[0].y), Vector3(sides[1].x, 0, sides[1].y)]
		if (a.is_equal_approx(want[0]) and b.is_equal_approx(want[1])) or (a.is_equal_approx(want[1]) and b.is_equal_approx(want[0])):
			angle = turn * PI / 2.0
			break
	var scale := ModularDungeonVisuals.SOURCE_SCALE * TILE_SIZE
	var floor_top := dungeon_data.get_elevation(tile) * ELEVATION_HEIGHT + FLOOR_THICKNESS / 2.0
	var model := ModularDungeonVisuals.BRIDGE
	var deck_index := ModularDungeonVisuals.bridge_deck_surface(model)
	var post := ModularDungeonVisuals.bridge_post_surface(model)
	var authored: Material = model.surface_get_material(deck_index)
	var wood: Color = (authored.albedo_color if authored is StandardMaterial3D else Color(0.212231, 0.124772, 0.082283)).linear_to_srgb()
	var parts := [[_bridge_deck("corner", floor_hash(tile)), true], [BridgeCorner.rails(model, post), false]]
	for part in parts:
		var mesh: Mesh = part[0]
		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		visual.scale = Vector3.ONE * scale
		visual.rotation.y = angle
		visual.position = grid_to_world(tile, dungeon_data.get_elevation(tile))
		visual.position.y = floor_top - BridgePlanks.TOP * scale
		add_child(visual)
		register_fog_visual(visual, [tile], false, true)
		var registered: Dictionary = fog_visuals.back()
		for surface in range(mesh.get_surface_count()):
			registered.materials[surface] = ModularDungeonVisuals.materials(mesh.surface_get_material(surface), dim_material.albedo_color, other_elevation_material.albedo_color, wood)
		if not part[1]:
			registered.purpose = EnvironmentGeometryPlan.BRIDGE_RAIL
			visual.set_meta("geometry_purpose", EnvironmentGeometryPlan.BRIDGE_RAIL)


## Square junction platform: plank deck plus the bridge model's railing on the one
## closed side of a T-junction (a crossing has no railing).
func create_bridge_platform_tile(tile: Vector2i) -> void:
	var sides := EnvironmentGeometryPlan.bridge_corner_sides(dungeon_data, tile)
	var closed := Vector2i.ZERO
	for direction: Vector2i in DungeonData.CARDINALS:
		if not sides.has(direction): closed = direction
	# The model's -X railing (two posts and a rail) faces the closed side.
	var angle := 0.0
	if closed != Vector2i.ZERO:
		for turn in range(4):
			if (Basis(Vector3.UP, turn * PI / 2.0) * Vector3.LEFT).is_equal_approx(Vector3(closed.x, 0, closed.y)):
				angle = turn * PI / 2.0
				break
	var scale := ModularDungeonVisuals.SOURCE_SCALE * TILE_SIZE
	var floor_top := dungeon_data.get_elevation(tile) * ELEVATION_HEIGHT + FLOOR_THICKNESS / 2.0
	var model := ModularDungeonVisuals.BRIDGE
	var deck_index := ModularDungeonVisuals.bridge_deck_surface(model)
	var authored: Material = model.surface_get_material(deck_index)
	var wood: Color = (authored.albedo_color if authored is StandardMaterial3D else Color(0.212231, 0.124772, 0.082283)).linear_to_srgb()
	for index in range(model.get_surface_count()):
		var deck := index == deck_index
		if not deck and (closed == Vector2i.ZERO or ModularDungeonVisuals.surface_bounds(model, index).get_center().x > 0.0): continue
		var mesh: Mesh = ModularDungeonVisuals.surface_mesh(model, index)
		if deck and bridge_planks_enabled:
			mesh = _bridge_deck("straight", floor_hash(tile))
		var visual := MeshInstance3D.new()
		visual.mesh = mesh
		visual.scale = Vector3.ONE * scale
		visual.rotation.y = angle
		visual.position = grid_to_world(tile, dungeon_data.get_elevation(tile))
		visual.position.y = floor_top - ModularDungeonVisuals.bridge_deck_top(model) * scale
		add_child(visual)
		register_fog_visual(visual, [tile], false, true)
		var registered: Dictionary = fog_visuals.back()
		registered.materials[0] = ModularDungeonVisuals.materials(mesh.surface_get_material(0), dim_material.albedo_color, other_elevation_material.albedo_color, wood)
		if not deck:
			registered.purpose = EnvironmentGeometryPlan.BRIDGE_RAIL
			visual.set_meta("geometry_purpose", EnvironmentGeometryPlan.BRIDGE_RAIL)


## Deterministic per tile: a hash separate from the floor-variation buckets.
func is_broken_bridge(tile: Vector2i) -> bool:
	if upper_corridor_broken_bridge_ratio <= 0.0: return false
	var value := posmod(floor_hash(tile + Vector2i(7919, 104729)) * 2654435761, 2147483647)
	return float(posmod(value >> 7, 10000)) / 10000.0 < upper_corridor_broken_bridge_ratio


## Even split between the two sides for broken tiles (independent hash bit).
func is_flipped_bridge(tile: Vector2i) -> bool:
	return posmod(floor_hash(tile + Vector2i(-31337, 271)) >> 5, 2) == 1


func is_open_upper_tile(tile: Vector2i) -> bool:
	return upper_elevation_open_platforms and dungeon_data.get_elevation(tile) == 1


func create_upper_corridor_support(tile: Vector2i) -> void:
	if upper_corridor_support_height <= 0.0: return
	# Meet the actual imported floor underside, without overlapping its faces.
	var floor_bottom := ELEVATION_HEIGHT + FLOOR_THICKNESS / 2.0 + (ModularDungeonVisuals.FLOOR.get_aabb().position.y - ModularDungeonVisuals.FLOOR_TOP) * ModularDungeonVisuals.SOURCE_SCALE * TILE_SIZE
	var box := BoxMesh.new()
	box.size = Vector3(TILE_SIZE, upper_corridor_support_height, TILE_SIZE)
	box.material = TerrainFillVisuals.material()
	var support := MeshInstance3D.new()
	support.name = "UpperCorridorSupport"
	support.mesh = box
	support.position = Vector3(tile.x * TILE_SIZE, floor_bottom - upper_corridor_support_height / 2.0, tile.y * TILE_SIZE)
	add_child(support)
	register_fog_visual(support, [tile], false, true)
	var visual: Dictionary = fog_visuals.back()
	visual["support"] = true
	# Supporting stone uses the filler palette, independently of floor/wall art.
	visual.materials[0] = ModularDungeonVisuals.materials(box.material, dim_material.albedo_color, other_elevation_material.albedo_color, ModularDungeonVisuals.FILL_COLOR)


func floor_hash(tile: Vector2i) -> int:
	# Separate from every gameplay RNG; bounded inputs avoid 64-bit overflow.
	var value := posmod(tile.x * 73856093 ^ tile.y * 19349663 ^ posmod(floor_visual_seed, 1000000) * 83492791, 2147483647)
	value = posmod((value ^ (value >> 13)) * 1274126177, 2147483647)
	return value ^ (value >> 16)


func can_vary_floor(tile: Vector2i) -> bool:
	return floor_variation_enabled and dungeon_data.get_elevation(tile) == 0 and dungeon_data.get_tile(tile) in [DungeonData.TileType.FLOOR, DungeonData.TileType.CORRIDOR] and not dungeon_data.reserved_transitions.has(tile)


func create_asset_surface(tile: Vector2i, mesh: Mesh, angle: float, wall: bool) -> void:
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.scale = Vector3.ONE * ModularDungeonVisuals.SOURCE_SCALE * TILE_SIZE
	if wall and dungeon_data.get_elevation(tile) == 0:
		visual.scale.y *= conventional_wall_height_scale
	visual.rotation.y = angle
	visual.position = grid_to_world(tile, dungeon_data.get_elevation(tile))
	# Scale isolated wall surfaces around the floor contact plane, never around
	# the origin of a combined floor-wall/corner model.
	visual.position.y += FLOOR_THICKNESS / 2.0 - ModularDungeonVisuals.FLOOR_TOP * visual.scale.y
	add_child(visual)
	register_fog_visual(visual, [tile], false, true, wall)
	fog_visuals.back()["stone_floor"] = not wall and floor_stone_material_enabled and not _authored_final_floor
	if not wall and can_vary_floor(tile):
		var bucket := posmod(floor_hash(tile) / 4, 9)
		var factor := 1.0 + (float(bucket) / 4.0 - 1.0) * floor_color_variation
		var source := mesh.surface_get_material(0)
		fog_visuals.back().materials[0] = ModularDungeonVisuals.materials(source, dim_material.albedo_color, other_elevation_material.albedo_color, ModularDungeonVisuals.FLOOR_COLOR * Color(factor, factor, factor, 1.0))

func create_ramp_tile(grid_position: Vector2i) -> void:
	# Legacy fixture retains its one-tile footprint using the same height scale.
	create_slope(grid_position, Vector2i.RIGHT, dungeon_data.get_elevation(grid_position), 1)


func create_ramp_segment(segment: Dictionary) -> void:
	create_slope(segment.lower_buffer + segment.direction, segment.direction, segment.lower, 3)


func stair_moss_active() -> bool:
	return stair_nature_enabled and floor_number in [1,2] and floor_season() == OutOfBoundsFoliage.Season.SUMMER_SPRING

func create_slope(first_tile: Vector2i, uphill: Vector2i, lower: int, tile_count: int) -> void:
	# Each rising tile gets one complete stair asset, stacked along +X.
	var mesh_instance: MeshInstance3D = RAMP_VISUAL.instantiate()
	var stone_finish := stair_stone_finish_enabled and stair_seams_enabled
	mesh_instance.mesh = StairStoneVisuals.mesh(tile_count,stair_seams_enabled,stair_moss_active()) if stone_finish else ModularDungeonVisuals.ramp_mesh(tile_count, stair_seams_enabled)
	mesh_instance.basis = Basis(Vector3.UP, -atan2(float(uphill.y), float(uphill.x)))
	var origin := grid_to_world(first_tile, lower) - Vector3(uphill.x, 0, uphill.y) * TILE_SIZE / 2.0
	origin.y += FLOOR_THICKNESS / 2.0
	mesh_instance.position = origin
	add_child(mesh_instance)
	var covered: Array[Vector2i] = []
	for index in range(tile_count):
		covered.append(first_tile + uphill * index)
	register_fog_visual(mesh_instance, covered, false, true)
	fog_visuals.back()["stair_finish"] = stone_finish
	ModularDungeonVisuals.tread_fraction(0, 1)


func get_ramp_visual_offset(tile: Vector2i) -> Vector3:
	# Stepped art is decorative: actor roots retain linear logical heights.
	if dungeon_data.legacy_ramp and dungeon_data.get_tile(tile) == DungeonData.TileType.RAMP:
		return Vector3.UP * maxf(0.0, (ModularDungeonVisuals.tread_fraction(0, 1) - 0.5) * ELEVATION_HEIGHT)
	if not dungeon_data.ramp_tiles.has(tile): return Vector3.ZERO
	var difference := ModularDungeonVisuals.tread_fraction(0, 1) - 0.5
	return Vector3.UP * maxf(0.0, difference * ELEVATION_HEIGHT / 3.0)


func create_stairs_tile(grid_position: Vector2i) -> void:
	if solid_exit_stairs_enabled:
		# A real opening in this tile's presentation lets the treads extend
		# below the floor. Logical walkability/elevation remain unchanged.
		_create_exit_stairs_surround(grid_position)
		# Keep a complete ordinary floor while this room is concealed. Swap
		# it with the cut surround; never expose the hole through fog of war.
		for index in range(ModularDungeonVisuals.FLOOR.get_surface_count()):
			create_asset_surface(grid_position, ModularDungeonVisuals.surface_mesh(ModularDungeonVisuals.FLOOR, index), 0.0, false)
			fog_visuals.back()["exit_stairs_cover"] = true
		var solid := MeshInstance3D.new()
		solid.name = "SolidExitStairs"
		solid.mesh = EXIT_STAIRS.mesh()
		solid.position = grid_to_world(grid_position, dungeon_data.get_elevation(grid_position)) + Vector3.UP * (FLOOR_THICKNESS / 2.0 + 0.003)
		solid.set_meta("geometry_purpose", "stairs_art")
		solid.set_meta("geometry_owner", grid_position)
		add_child(solid)
		register_fog_visual(solid, [grid_position], true, true)
		return
	create_floor_tile(grid_position)
	var marker := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(TILE_SIZE * 0.6, 0.025, TILE_SIZE * 0.6)
	marker.mesh = box
	marker.position = grid_to_world(grid_position, dungeon_data.get_elevation(grid_position)) + Vector3(0, 0.025, 0)
	add_child(marker)
	register_fog_visual(marker, [grid_position], true)
	var illustration: Node3D = STAIRS_VISUAL.instantiate()
	illustration.set_meta("geometry_purpose", "stairs_art")
	illustration.set_meta("geometry_owner", grid_position)
	illustration.position = Vector3(0, box.size.y / 2.0 + 0.005, box.size.z / 2.0)
	illustration.scale = Vector3.ONE * TILE_SIZE
	marker.add_child(illustration)


func _create_exit_stairs_surround(tile: Vector2i) -> void:
	var surround: ArrayMesh = EXIT_STAIRS.surround()
	for index in range(surround.get_surface_count()):
		create_asset_surface(tile, ModularDungeonVisuals.surface_mesh(surround, index), 0.0, false)
		fog_visuals.back()["exit_stairs_surround"] = true

func register_fog_visual(mesh: MeshInstance3D, covered: Array[Vector2i], stairs: bool = false, asset: bool = false, wall: bool = false) -> void:
	var tile: Vector2i = covered[0]
	var room := dungeon_data.get_room_id(tile)
	var terrain_candidate := room >= 0 or dungeon_data.get_tile(tile) in [DungeonData.TileType.CORRIDOR, DungeonData.TileType.RAMP] or dungeon_data.reserved_transitions.has(tile)
	var candidate := terrain_candidate
	var materials: Array = []
	if asset:
		for index in range(mesh.mesh.get_surface_count()):
			var source := mesh.mesh.surface_get_material(index)
			var albedo: Color = source.albedo_color if source is StandardMaterial3D else Color.WHITE
			if wall:
				albedo = ModularDungeonVisuals.WALL_COLOR
			elif not stairs and dungeon_data.get_tile(tile) in [DungeonData.TileType.FLOOR, DungeonData.TileType.CORRIDOR, DungeonData.TileType.STAIRS]:
				albedo = ModularDungeonVisuals.FLOOR_COLOR
			materials.append(ModularDungeonVisuals.materials(source, dim_material.albedo_color, other_elevation_material.albedo_color, albedo))
	fog_visuals.append({"mesh": mesh, "tiles": covered, "stairs": stairs, "room": room, "candidate": candidate or wall, "occluded": false, "fog_visible": true, "asset": asset, "wall": wall, "filler": false, "materials": materials, "fog_state": 0})
	var purpose := "wall" if wall else ("stairs_marker" if stairs else ("ramp" if dungeon_data.get_tile(tile) == DungeonData.TileType.RAMP else "floor"))
	fog_visuals.back()["purpose"] = purpose
	fog_visuals.back()["owner"] = tile
	mesh.set_meta("geometry_purpose", purpose)
	mesh.set_meta("geometry_owner", tile)


func apply_fog(reference_elevation: int = 0) -> void:
	_terrain_occlusion.invalidate()
	_occlusion_context.clear()
	var current_room := dungeon_data.get_room_id(_fog_player_tile())
	for visual in fog_visuals:
		var bright := false
		for tile: Vector2i in visual.tiles:
			if dungeon_data.is_bright(tile):
				bright = true
				break
		var filler: bool = visual.get("filler", false)
		if filler: bright = visual.fill_distance == 1 and dungeon_data.is_bright(visual.fill_owner)
		var tile: Vector2i = visual.tiles[0]
		var elevation_shaded: bool = filler or visual.room >= 0 or dungeon_data.get_tile(tile) == DungeonData.TileType.CORRIDOR
		var elevation: int = visual.fill_elevation if filler else dungeon_data.get_elevation(tile)
		var shadow_state := 2 if elevation_shaded and elevation != reference_elevation else 1
		var stairs_revealed: bool = bright and (visual.room < 0 or (current_room >= 0 and visual.room == current_room))
		var fog_visible: bool = stairs_revealed if visual.stairs or visual.get("exit_stairs_surround", false) else true
		if visual.get("exit_stairs_cover", false): fog_visible = not stairs_revealed
		var state := 0 if bright else shadow_state
		var rounded: bool = bright and not (current_room >= 0 and visual.room == current_room)
		var changed: bool = not visual.has("binding_key") or visual.fog_state != state or visual.fog_visible != fog_visible or visual.get("round_light", false) != rounded or visual.get("round_shadow", 1) != shadow_state
		visual.fog_visible = fog_visible
		visual.fog_state = state
		visual["round_light"] = rounded
		visual["round_shadow"] = shadow_state
		var expected_visible: bool = fog_visible and (visual.wall or filler or visual.get("round_occluded", false) or not visual.occluded)
		if changed or visual.mesh.visible != expected_visible:
			apply_occlusion_state(visual)
			_apply_rounded_wall(visual)
	if is_instance_valid(cave_background):
		cave_background.apply_fog(dungeon_data, reference_elevation, dim_material.albedo_color, other_elevation_material.albedo_color)
	if is_instance_valid(out_of_bounds_scenery):
		out_of_bounds_scenery.apply_shade(dim_material.albedo_color if reference_elevation == 0 else other_elevation_material.albedo_color)


func _fog_player_tile() -> Vector2i:
	return dungeon_data.visibility_origin

func update_visibility_center(position: Vector3) -> void:
	if position.is_equal_approx(_visibility_center): return
	_visibility_center = position
	_visibility_materials.update_center(position)

func _apply_rounded_wall(visual: Dictionary) -> void:
	var mesh: MeshInstance3D = visual.mesh
	var fade: bool = visual.get("round_occluded", false)
	var rounded: bool = visual.get("round_light", false) and DisplayServer.get_name() != "headless"
	var base_materials: Array = [normal_material, dim_material, other_elevation_material]
	var count: int = visual.materials.size() if visual.asset else 1
	var wall: bool = visual.wall or visual.get("filler", false)
	var stone_floor: bool = visual.get("stone_floor", false)
	# Reuse the final approach's stone mapping for every Drapion wall/fill,
	# including distant authored caps. Outer fill matches Floor 6's fixed stone
	# palette; walkable floors and room walls retain their existing fog behavior.
	if _arena_stone_surround and wall:
		for states: Array in visual.materials:
			for state_index in range(states.size()):
				var source: StandardMaterial3D = states[state_index]
				if source.has_meta("arena_stone"): continue
				var id := "%d:%s" % [source.get_instance_id(),visual.get("filler",false)]
				if not _arena_stone_materials.has(id):
					var copy := FinalCorridorEnvironment.stone_material(source)
					if visual.get("filler",false): copy.albedo_color = ModularDungeonVisuals.WALL_COLOR
					copy.set_meta("arena_stone", true)
					_arena_stone_materials[id] = copy
				states[state_index] = _arena_stone_materials[id]
	var pixel_kind := 0
	if pixel_environment_enabled and not stone_floor:
		if visual.get("purpose", "") == EnvironmentGeometryPlan.BRIDGE_RAIL or (not visual.tiles.is_empty() and EnvironmentGeometryPlan.any_bridge_tile(dungeon_data,visual.tiles[0]) and visual.get("plan_id", "").is_empty()):
			pixel_kind = 4
		elif not visual.get("plan_id", "").is_empty() and visual.materials[0][0].has_meta("rock_vertex_tint"):
			pixel_kind = 3
	var grain_axis: Vector3 = visual.get("bridge_grain_axis",Vector3.RIGHT)
	var key: Array = [grain_axis, pixel_kind, stone_floor, visual.fog_state, rounded, visual.get("round_shadow", 1), fade, obstructing_wall_opacity]
	if visual.get("binding_key", []) == key:
		if fade: mesh.transparency = 0.0
		return
	visual["binding_key"] = key
	for index in range(count):
		var states: Array = visual.materials[index] if visual.asset else base_materials
		var source: StandardMaterial3D = states[visual.fog_state]
		var shadow: StandardMaterial3D = states[visual.get("round_shadow", 1)] if rounded else source
		var material: Material = source
		# Rock vertex tint must use the same colour path in lit rooms and fog.
		if visual.get("stair_finish",false):
			material = _visibility_materials.get_stair_material(source,shadow,rounded,fade,obstructing_wall_opacity if wall else 0.0,index == 0)
		elif pixel_kind > 0:
			material = _visibility_materials.get_pixel_material(source,shadow,rounded,fade,obstructing_wall_opacity if wall else 0.0,pixel_kind,grain_axis)
		elif stone_floor or rounded or fade or source.has_meta("rock_vertex_tint"):
			material = _visibility_materials.get_material(source, shadow, rounded, fade, obstructing_wall_opacity if wall else 0.0, stone_floor)
		if visual.asset:
			mesh.material_override = null
			if mesh.get_surface_override_material(index) != material: mesh.set_surface_override_material(index, material)
		elif mesh.material_override != material: mesh.material_override = material
	if fade: mesh.transparency = 0.0


func update_occlusion(camera: Camera3D, player_tile: Vector2i, sprite_points: Array[Vector3], neighborhood: bool = false) -> void:
	if dungeon_data == null:
		return
	if neighborhood:
		if not _using_player_occlusion:
			for visual in fog_visuals:
				visual.occluded = false
				visual.round_occluded = false
				apply_occlusion_state(visual)
				_apply_rounded_wall(visual)
			_terrain_occlusion.active.clear()
			_terrain_occlusion.invalidate()
		_using_player_occlusion = true
		for visual in _terrain_occlusion.update(camera, player_tile, sprite_points, dungeon_data):
			apply_occlusion_state(visual)
			_apply_rounded_wall(visual)
		return
	_using_player_occlusion = false
	# Coalesce identical requests within a frame, never across animation frames.
	# Copy points when storing: callers may reuse/mutate their input array.
	var frame := Engine.get_process_frames()
	var context: Array = [camera.get_instance_id(), camera.get_camera_transform(),
		camera.get_camera_projection(), camera.get_viewport().get_visible_rect(),
		global_transform, player_tile, obstructing_wall_opacity, sprite_points, neighborhood]
	if _occlusion_frame == frame and _occlusion_context == context:
		return
	_occlusion_frame = frame
	_occlusion_context = context
	_occlusion_context[7] = sprite_points.duplicate()
	var player_room := dungeon_data.get_room_id(player_tile)
	var ray_origins: Array[Vector3] = []
	for target in sprite_points:
		ray_origins.append(camera.project_ray_origin(camera.unproject_position(target)))
	for visual in fog_visuals:
		var mesh: MeshInstance3D = visual.mesh
		visual.occluded = false
		visual.round_occluded = false
		var tile: Vector2i = visual.tiles[0]
		# A slope extends above its stored lower elevation. Buffers retain their
		# own flat heights and remain independently hideable.
		var top_elevation := float(dungeon_data.get_elevation(tile))
		if dungeon_data.get_tile(tile) == DungeonData.TileType.RAMP:
			top_elevation += 1.0
		var higher_terrain := top_elevation > dungeon_data.surface_elevation(player_tile)
		var own_room: bool = player_room >= 0 and visual.room == player_room
		var fade_visual: bool = visual.wall or visual.get("filler", false)
		var foreground := true
		if fade_visual:
			var center := mesh.global_transform * mesh.get_aabb().get_center()
			var player_world := get_entity_world_position(player_tile)
			var toward_camera := camera.global_position - player_world
			toward_camera.y = 0.0
			# Rear walls stay solid even when the billboard leans behind the feet.
			foreground = (center - player_world).dot(toward_camera) > 0.001
			if visual.get("filler", false):
				# Distant filler outside the viewing stripe cannot cover the sprite.
				var side := Vector3(-toward_camera.z, 0, toward_camera.x).normalized()
				foreground = foreground and absf((center - player_world).dot(side)) <= TILE_SIZE * 2.0
		var eligible: bool = foreground and visual.candidate and (higher_terrain or fade_visual) and (not own_room or fade_visual) and (not visual.tiles.has(player_tile) or fade_visual) and visual.fog_visible
		if eligible:
			# Transform the segment into the mesh's local frame. This tests its
			# actual oriented bounds rather than an inflated world-space AABB.
			var inverse := mesh.global_transform.affine_inverse()
			var bounds := mesh.get_aabb()
			var blocked_samples := 0
			for index in range(sprite_points.size()):
				if bounds.intersects_segment(inverse * ray_origins[index], inverse * sprite_points[index]) != null:
					blocked_samples += 1
			visual.occluded = blocked_samples > sprite_points.size() * (1.0 - OCCLUSION_CLEAR_FRACTION)
		apply_occlusion_state(visual)
		_apply_rounded_wall(visual)

func apply_occlusion_state(visual: Dictionary) -> void:
	var mesh: MeshInstance3D = visual.mesh
	var fade_visual: bool = visual.wall or visual.get("filler", false) or visual.get("round_occluded", false)
	mesh.visible = visual.fog_visible and (fade_visual or not visual.occluded)
	mesh.transparency = 1.0 - obstructing_wall_opacity if fade_visual and visual.occluded else 0.0
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if fade_visual and visual.occluded else GeometryInstance3D.SHADOW_CASTING_SETTING_ON


func get_rear_wall_visual_offset(camera: Camera3D, tile: Vector2i, points: Array[Vector3]) -> Vector3:
	# Billboards lean behind their feet. Move only the visual along the view ray
	# when it intersects a nearby rear wall, allowing that wall to stay opaque.
	var player_world := get_entity_world_position(tile)
	var direction := (camera.global_position - player_world).normalized()
	var horizontal := Vector3(direction.x, 0, direction.z)
	var distance := 0.0
	for visual in fog_visuals:
		if not visual.wall and not visual.get("filler", false): continue
		var delta: Vector2i = visual.tiles[0] - tile
		if absi(delta.x) + absi(delta.y) > 1: continue
		var mesh: MeshInstance3D = visual.mesh
		var bounds := mesh.get_aabb()
		var center := mesh.global_transform * bounds.get_center()
		if (center - player_world).dot(horizontal) >= 0.0: continue
		var inverse := mesh.global_transform.affine_inverse()
		for point in points:
			var hit = bounds.intersects_segment(inverse * (point + direction * TILE_SIZE * 2.0), inverse * point)
			if hit != null:
				distance = maxf(distance, (mesh.global_transform * Vector3(hit) - point).dot(direction) + 0.005)
	return direction * distance


func grid_to_world(grid_position: Vector2i, elevation: int = 0) -> Vector3:
	return Vector3(
		grid_position.x * TILE_SIZE,
		elevation * ELEVATION_HEIGHT,
		grid_position.y * TILE_SIZE
	)

func get_entity_world_position(grid_position: Vector2i) -> Vector3:
	var world_position := grid_to_world(grid_position)
	# Before the first floor exists (the first loading-screen frames), per-frame
	# visuals may still ask; they are hidden behind the loading screen.
	if dungeon_data == null: return world_position
	world_position.y = dungeon_data.surface_elevation(grid_position) * ELEVATION_HEIGHT

	# Characters/entities stand on the top surface of the floor,
	# not at the center of the floor mesh.
	world_position.y += FLOOR_THICKNESS / 2.0

	return world_position
