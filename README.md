# CS549 Mystery Dungeon

A turn-based 2.5D Pokemon dungeon crawler for Rutgers CS549, built with **Godot 4.4.1** and GDScript. Authoritative 2D grid gameplay is presented with native Pokemon sprites, 3D terrain, seasonal lighting and pixel-inspired environmental materials.

## Play

1. Open `project.godot` in Godot **4.4.1** and allow resource imports to finish.
2. Press **F5** to launch the starter/tutorial menu.
3. Choose Chimchar, Piplup or Turtwig and start the Demo.

The accepted Demo has six floors: two summer exploration floors, two winter exploration floors, Drapion's arena on floor 5, and a final approach/four-Pokemon encounter/Spiritomb fight on floor 6. Floors 1-2 start with five regular enemies; floors 3-4 start with seven. Layout generation, turn-based combat, PP/status effects, peaceful recovery and enemy repopulation are implemented.

Desktop **Forward+** is the reference renderer. There are no external runtime GDScript dependencies or runtime AI services. Python tools are optional offline asset/report helpers.

## Controls

| Input | Action |
| --- | --- |
| WASD or arrow keys | Move / face according to the current movement state |
| Shift | Hold position while changing facing |
| Space | Basic attack |
| U / I / O / P | Use move slots 1-4 |
| J | Wait; holding uses the existing accelerated wait behavior |
| Enter / Space | Acknowledge dialogue or learned moves when prompted |
| R | Restart / return through the existing starter-selection flow |
| F3 | Toggle performance display |
| F4 | Cycle development lighting presets |

Successful movement, attacks and waits advance turns; blocked movement does not. Stairs advance floors through the existing prompt/loading flow. Move unlocks and encounter prompts explain progression in-game.

## Visuals and loading

Exploration includes rocky elevated rooms, cohesive stone stairs, plank bridges, crisp material detail, summer flora and winter snow. Morning/golden-hour/winter lighting and seasonal motes are preserved. Broad horizontal cloud fog drifts left-to-right over the scene, more visible over dark areas, below the HUD. Gameplay fog-of-war and camera occlusion are separate systems.

The loading screen uses running Pikachu at twice the original GIF speed, with repaired white eye details, a progress bar and floor caption. Staged generation/rendering and one prepared exploration floor reduce visible stalls. First-use imports and hardware still affect load time.

## Other modes and exports

`scenes/main/main.tscn` supports Infinite mode; `scenes/main/limit_testing_main.tscn` supports configured benchmark runs. They share the core gameplay scene. See [game modes and exports](docs/game_modes_and_exports.md) for entry points and current export caveats. Do not overwrite desktop rendering settings to attempt a Web export; existing exported artifacts are not proof of the latest source behavior.

## Development

Read [AGENTS.md](AGENTS.md) and [current project state](docs/CURRENT_STATE.md) before changing code. The current gameplay and graphics are accepted; balancing or redesign requires new user direction.

`DungeonData` owns the grid/elevations/traversal and discovery. `Main` owns round/floor lifecycle and occupancy. `DungeonRenderer` and presentation helpers draw that state without changing gameplay or generation RNG. Legacy class names `Skeleton` and `Minotaur` are still active regular-enemy/Drapion code.

Enemy pursuit shares a cached distance field with targeted nearby/departing-tile refresh. See [pathfinding](docs/pathfinding.md) for the accepted implementation and final 30-map edge-case comparison. Gameplay has no pathfinding strategy toggles.

Run only focused checks relevant to a change; see [tests/README.md](tests/README.md). Do not automatically run the full suite. Historical checkpoint reports and test totals are not current guarantees. The target is 60 FPS at 1920x1080; sustained performance and exports need their own measurements.

Asset provenance and prior cleanup records are preserved under `third_party/`, relevant asset directories and `docs/`. Original supplied art, licenses, historical reports and benchmark fixtures are retained.
