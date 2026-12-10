# Presentation demonstrations

The revised recordings are `videos/pathfinding-revised.mp4` and `videos/generation-revised.mp4`. The older AVI files show earlier versions. The MP4s are silent, 1920×1080 H.264 videos. The 3D generation recording uses Godot Compatibility and its trees and background differ visibly from Forward+ gameplay.

## Pathfinding

Run `res://scenes/demos/pathfinding_presentation.tscn`. Space starts/pauses, R restarts, and +/− change speed. Seed 549 uses the production spawn placement (four distinct rooms and a fifth random eligible tile), local flow refresh and movement-selection methods. Tile labels are cached terrain distances and may be stale away from the player.

The player follows the six-room route, stops whenever an enemy is adjacent and defeats one enemy in two turns. The player has infinite health for this presentation. With two or fewer enemies the tile numbers disappear and colored lines show each enemy's exact occupancy-aware BFS path; enemies use the production exact BFS movement routine. When all enemies are defeated, `EnemyRepopulation` uses the Demo scene's configured empty-turn delay and spawn selection. The run ends when the player reaches the marked stairs in room 6; repopulation occurs only if its timer expires before then.

The player and enemies are schematic markers, and combat damage and attack animations are simplified for the presentation.

## Generation

Run `res://scenes/demos/generation_presentation.tscn`. The scene observes the real seed-549 standard generator: candidate acceptance/rejection, layout retries, elevations, room carving, completed connections and spawn placement. It invokes the staged 3D dungeon renderer on the same `DungeonData`, using the playable Demo's lighting settings. It then switches to the gameplay camera's 35-degree pitch and perspective field of view, moved back to frame the map. The staged view shows renderer milestones, not every individual mesh placement. The overview includes the playable Chimchar and sunlight atmosphere, but deliberately leaves the whole layout visible and does not instantiate encounter actors. It is therefore a presentation view rather than an exact gameplay capture.

The generation observer remains unset during normal gameplay.
