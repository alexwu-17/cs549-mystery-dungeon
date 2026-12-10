extends Control
const Factory = preload("res://scripts/dungeon/test_dungeon_factory.gd")
const CELL := 21.0
const MAP_ORIGIN := Vector2(520,185)
var events: Array[Dictionary] = []
var current := {}
var floor_data: DungeonData
var title := "GENERATING A FLOOR  •  SEED 549"
var detail := "Preparing the generation trace"
var show_map := true
var view: SubViewportContainer
var renderer: DungeonRenderer
var recording := false
var render_success := false

func _ready() -> void:
 recording = "--record-demo" in OS.get_cmdline_user_args()
 Factory.generation_observer = record_event
 Factory.rng.seed = 549
 floor_data = Factory.create_configured_dungeon(load("res://config/standard_generation.tres"), 1)
 Factory.generation_observer = Callable()
 play.call_deferred()

func record_event(event: String, data: DungeonData, extra: Dictionary) -> void:
 events.append({"event": event, "extra": extra.duplicate(true), "rooms": data.rooms.duplicate(), "heights": data.room_elevations.duplicate(), "tiles": data.tiles.duplicate(), "elevations": data.elevations.duplicate(), "connections": data.connections.duplicate(), "player": data.player_spawn, "stairs": data.stairs_position, "spawns": data.enemy_spawns.duplicate()})

func play() -> void:
 for event in events:
  current = event
  var name: String = event.event
  var extra: Dictionary = event.extra
  match name:
   "layout_start": detail = "New layout attempt: target %d rooms" % extra.desired
   "room_accepted": detail = "Accepted room %d (placement attempt %d)" % [event.rooms.size(), extra.attempt]
   "room_rejected": detail = "Rejected overlapping room (placement attempt %d)" % extra.attempt
   "elevations": detail = "Assign room elevations"
   "rooms_carved": detail = "Carve room tiles into the grid"
   "connection": detail = "Route connection %d → %d, including elevation transitions" % [extra.from+1, extra.to+1]
   "connection_failed": detail = "Connection failed; reject this layout"
   "rejected_layout": detail = "Layout %d rejected; retry with a new layout" % extra.attempt
   "accepted": detail = "Layout %d accepted: validate, then place stairs and enemies" % extra.attempt
  queue_redraw()
  var delay := 0.08 if name == "room_rejected" else 0.65
  if name in ["accepted", "rejected_layout", "connection_failed"]: delay = 1.2
  await get_tree().create_timer(delay).timeout
 detail = "Accepted 2D dungeon data becomes 3D geometry"
 queue_redraw()
 await get_tree().create_timer(2.0).timeout
 await build_3d()
 detail = "Finished 3D floor • gameplay camera angle, zoomed out" if render_success else "3D renderer failed; inspect the output log"
 queue_redraw()
 await get_tree().create_timer(5.0).timeout
 if recording: get_tree().quit()

func build_3d() -> void:
 show_map = false
 view = SubViewportContainer.new()
 view.position = Vector2(300,200)
 view.size = Vector2(1320,700)
 view.stretch = true
 add_child(view)
 var viewport := SubViewport.new()
 viewport.size = Vector2i(1320,700)
 viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
 view.add_child(viewport)
 var world := preload("res://scripts/demos/generation_world.gd").new()
 viewport.add_child(world)
 # Pull scene-authored nodes and Demo overrides from the playable scene.
 var template: Node = (load("res://scenes/main/demo_main.tscn") as PackedScene).instantiate()
 for node_name in ["DirectionalLight3D", "WorldEnvironment", "LightingPresets"]:
  var node: Node = template.get_node(node_name)
  template.remove_child(node)
  node.owner = null
  world.add_child(node)
 var lighting: DungeonLighting = world.get_node("LightingPresets")
 lighting.debug_switch_enabled = false
 template.free()
 var camera := Camera3D.new()
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 camera.size = 44
 camera.position = Vector3(20.5,60,15.5)
 camera.rotation_degrees = Vector3(-90,0,0)
 world.add_child(camera)
 world.presentation_camera = camera
 camera.current = true
 renderer = DungeonRenderer.new()
 renderer.name = "DungeonRenderer"
 world.add_child(renderer)
 world.dungeon_renderer = renderer
 detail = "Building tile meshes and structural geometry"
 queue_redraw()
 await get_tree().create_timer(1.0).timeout
 render_success = await renderer.render_dungeon_staged(floor_data, false, on_render_stage)
 if not render_success:
  detail = "3D renderer reported a failure"
  queue_redraw()
  return
 lighting.set_floor_mood(renderer.floor_mood(), renderer.floor_season() == OutOfBoundsFoliage.Season.WINTER)
 var player: Node3D = (load("res://scenes/player/player.tscn") as PackedScene).instantiate()
 player.set("gameplay_enabled", false)
 world.add_child(player)
 player.setup(floor_data.player_spawn, floor_data, renderer)
 world.player = player
 floor_data.update_fog(floor_data.player_spawn)
 world.dungeon = floor_data
 var sunlight: Node3D = (load("res://scenes/effects/sunlight_atmosphere.tscn") as PackedScene).instantiate()
 world.add_child(sunlight)
 detail = "Turn to the gameplay camera angle • zoomed out to show the floor"
 queue_redraw()
 await get_tree().create_timer(1.5).timeout
 # The gameplay camera uses a 35° pitch and a 23.1285° perspective FOV.
 # Increase distance only, so the fixed perspective frames the full layout.
 camera.projection = Camera3D.PROJECTION_PERSPECTIVE
 camera.fov = 23.128519
 camera.far = 500
 var target := Vector3(20.5, 0, 15.5)
 var distance := 145.0
 var pitch := deg_to_rad(35.0)
 camera.position = target + Vector3(0, 107.5, 0)
 camera.rotation_degrees = Vector3(-90,0,0)
 var turn := create_tween().set_parallel(true)
 turn.tween_property(camera, "position", target + Vector3(0, sin(pitch), cos(pitch)) * distance, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 turn.tween_property(camera, "rotation_degrees", Vector3(-35,0,0), 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 await turn.finished
 queue_redraw()

func on_render_stage(label: String, _fraction: float) -> void:
 if not label.is_empty():
  detail = "3D renderer: " + label
  queue_redraw()
 await get_tree().create_timer(1.3).timeout

func _draw() -> void:
 var font := ThemeDB.fallback_font
 draw_rect(Rect2(Vector2.ZERO, size), Color("101827"))
 draw_string(font, Vector2(520,105), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color.WHITE)
 draw_string(font, Vector2(520,140), detail, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("c5d4e8"))
 if not show_map or current.is_empty(): return
 for y in range(32):
  for x in range(42):
   var tile := Vector2i(x,y)
   var pos := MAP_ORIGIN + Vector2(tile)*CELL
   draw_rect(Rect2(pos, Vector2(CELL-1,CELL-1)), Color("1c2a3c"))
 for tile: Vector2i in current.tiles:
  var pos := MAP_ORIGIN + Vector2(tile)*CELL
  var type: int = current.tiles[tile]
  var h: int = current.elevations.get(tile,0)
  var color := Color("6ca8b8") if h == 0 else Color("d9aa66")
  if type == DungeonData.TileType.CORRIDOR: color = color.darkened(0.23)
  if type == DungeonData.TileType.RAMP: color = Color("d26e65")
  draw_rect(Rect2(pos, Vector2(CELL-1,CELL-1)), color)
 if current.tiles.is_empty():
  for i in range(current.rooms.size()):
   var room: Rect2i = current.rooms[i]
   var color := Color("6ca8b8") if current.heights.is_empty() or current.heights[i] == 0 else Color("d9aa66")
   draw_rect(Rect2(MAP_ORIGIN+Vector2(room.position)*CELL, Vector2(room.size)*CELL-Vector2.ONE), color)
 if current.event == "room_rejected":
  var room: Rect2i = current.extra.candidate
  draw_rect(Rect2(MAP_ORIGIN+Vector2(room.position)*CELL, Vector2(room.size)*CELL), Color(1,0.3,0.3,0.65), false, 3)
 if current.event == "accepted":
  draw_circle(MAP_ORIGIN+Vector2(current.player)*CELL+Vector2(10,10), 7, Color("98ffba"))
  draw_circle(MAP_ORIGIN+Vector2(current.stairs)*CELL+Vector2(10,10), 7, Color("ffffff"))
  for spawn: Vector2i in current.spawns: draw_circle(MAP_ORIGIN+Vector2(spawn)*CELL+Vector2(10,10), 7, Color("ff746a"))
 draw_string(font, Vector2(520,900), "Blue: lower level   •   gold: upper level   •   red: ramps   •   green: player   •   white: stairs", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("c5d4e8"))
