extends SceneTree
## After-run ground-truth geometry for report illustrations; never used for navigation.
func _initialize(): call_deferred("run")
func run():
 var raw = JSON.parse_string(FileAccess.get_file_as_string("res://docs/pursuit_simulation_raw.json"))
 var maps = []
 for entry in raw.maps:
  TestDungeonFactory.rng.seed = int(entry.seed)
  var data = TestDungeonFactory.create_test_dungeon(-1,Vector2i.ZERO,null,int(entry.floor))
  var cells = []
  for tile in data.tiles:
   if data.is_walkable(tile): cells.append([tile.x,tile.y,data.get_elevation(tile)])
  maps.append({"seed":int(entry.seed),"walkable":cells,"stairs":[data.stairs_position.x,data.stairs_position.y],"player":[data.player_spawn.x,data.player_spawn.y]})
 FileAccess.open("res://docs/reports/pursuit_map_geometry.json",FileAccess.WRITE).store_string(JSON.stringify(maps))
 print('PASS: after-run map geometry export for report illustrations')
 quit()
