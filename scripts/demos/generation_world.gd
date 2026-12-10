extends Node3D
## Minimal context consumed by the production sunlight atmosphere controller.
var dungeon: DungeonData
var dungeon_renderer: DungeonRenderer
var player: Node3D
var presentation_camera: Camera3D
var loading_floor := false
var game_mode := GameModeConfig.Mode.DEMO
var floor_number := 1
var use_elevation_test := false
