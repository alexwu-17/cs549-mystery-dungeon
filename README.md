# CS549 Mystery Dungeon

## Installation and launch

The **Windows EXE** and **macOS ZIP** are submitted separately from this repository. Use the submitted build for your platform; Godot is not required to play these builds.

- **Windows Users:** Run the EXE to launch the game.
- **macOS Users:** Extract the ZIP archive and launch the application. Since the application is not notarized by Apple, macOS may block the initial launch. Navigate to System Settings → Privacy & Security → Open Anyway to authorize the application.

At launch, choose **Yes** for the playable Pikachu tutorial or **No** to go straight to starter selection. Choose **Chimchar, Piplup or Turtwig** to begin the Demo.

## Game overview

A turn-based 2.5D Pokemon dungeon crawler for Rutgers CS549, built with **Godot 4.4.1**, **GDScript** and the desktop **Forward+** renderer. Explore procedurally generated terrain, manage moves and PP, and fight through a six-floor adventure:

- **Floors 1-2:** Summer exploration, with morning and golden-hour lighting.
- **Floors 3-4:** Winter exploration; your starter's elemental move unlocks on floor 3.
- **Floor 5:** Drapion's arena.
- **Floor 6:** A final approach, a sealed four-Pokemon encounter and the Spiritomb battle. Recovery is taught before Spiritomb; victory unlocks the credits.

### Core pillars and technical details

- **Procedural exploration:** Standard exploration floors use a 42×32 tile map with 6-9 rooms, two elevations, directional stairs/ramps and connecting corridors. `DungeonData` owns topology, traversal, discovery and visibility; 3D scenery presents this grid without changing generation or movement rules.
- **Turn-based Pokemon combat:** Successful movement, attacks, waits and applicable moves advance sequential rounds. Enemies act in shuffled order with occupancy updated after each action. Combat includes facing, move PP, type effectiveness, same-type attack bonuses, temporary stat stages, peaceful recovery and delayed enemy repopulation. Walking into an enemy does not attack it.
- **Enemy navigation:** Enemies share a BFS distance field, refresh the union of the player's old/new nearby regions after movement, and cache distant values between periodic rebuilds. Bounded occupancy-aware searches select preferred steps; odd enemy phases use distance-based pursuit probabilities, while even phases always choose the preferred step. With two or fewer known living enemies, exact occupancy-aware BFS takes over. See [pathfinding](docs/pathfinding.md) for the algorithm and measurement limits.
- **2.5D presentation and atmosphere:** Native Pokemon sprites retain authored XML frame timing over 3D rocky terrain, stairs and plank bridges. Summer flora, winter snow, seasonal particles, cached sunlight shafts and drifting screen-space clouds establish each floor's mood. Gameplay fog-of-war and selective camera occlusion keep exploration readable; presentation does not own gameplay collision or navigation.
- **Floor transitions and encounter staging:** A running-Pikachu loading screen tracks staged generation, terrain and foliage work. One hidden exploration floor can be prepared in advance. Authored boss arenas, camera sequences, battle effects and music transitions lead into a credits sequence with project images and animated character parades.

## Demo controls

### Menus and prompts

| Input / button | Action |
| --- | --- |
| Click **Yes** / **No** | Play or skip the opening tutorial |
| Left / Right arrows, then Enter / Space | Select and activate a focused menu button |
| A / D or Left / Right arrows | Choose a starter on the selection screen |
| Click a starter's name, or Enter / Space | Start with the selected starter |
| Enter / Space (including keypad Enter for dialogue) | Advance tutorial dialogue or acknowledge a learned move |
| W / S or Up / Down arrows | Select Yes / No at the stairs prompt |
| Enter / Space / keypad Enter | Confirm the selected stairs option |
| Escape | Decline the stairs prompt; during credits, exit early to the opening menu |
| C | Play credits after the Spiritomb victory presentation completes |

Credits also return to the opening menu automatically when finished.

### Gameplay

| Input | Action |
| --- | --- |
| WASD or arrow keys | Move one tile; hold to repeat movement |
| Hold Shift + a movement key | Change facing without moving or spending a turn |
| Space | Basic attack in the facing direction |
| U / I / O / P | Use move slots 1 / 2 / 3 / 4 shown on the HUD, when available |
| J | Wait one turn; hold for accelerated waiting |
| R | Return to starter selection during the Demo; restart the tutorial when in the tutorial. Ignored during loading |
| F3 | Toggle the performance display |
| F4 | Cycle development lighting presets |

Blocked movement does not spend a turn. Step onto stairs and accept the prompt to advance; taking stairs skips the outgoing floor's enemy phase. Dialogue, loading and encounter sequences temporarily lock gameplay input.

## Run from source

1. Open `project.godot` in **Godot 4.4.1** and allow resource imports to finish.
2. Press **F5** to launch the tutorial/starter menu and Demo.

The reference renderer is desktop **Forward+**, with a target resolution of **1920×1080**. There are no external runtime GDScript dependencies or runtime AI services. Python tools are optional offline asset/report helpers.

## Other modes and development

`scenes/main/main.tscn` supports Infinite mode; `scenes/main/limit_testing_main.tscn` supports configured benchmark runs. These share the core gameplay implementation with Demo. See [game modes and exports](docs/game_modes_and_exports.md) for entry points and export notes.

Read [AGENTS.md](AGENTS.md) and [current project state](docs/CURRENT_STATE.md) before changing code. `Main` owns round/floor lifecycle and occupancy; `DungeonRenderer` and presentation helpers draw that state without changing gameplay or generation RNG. Legacy class names `Skeleton` and `Minotaur` remain active regular-enemy/Drapion implementations.

Use [focused checks](tests/README.md) relevant to each change. The target is 60 FPS at 1920×1080; sustained performance and exported builds require their own measurements. Asset provenance and licenses are retained under `third_party/`, relevant asset directories and `docs/`.
