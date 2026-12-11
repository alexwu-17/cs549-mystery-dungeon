# Presentation demonstrations

The current pathfinding recording is `videos/pathfinding-alternating.mp4` (2026-12-10); `videos/pathfinding.mp4` preserves the previous pursuit policy. The generation recording is `videos/generation.mp4`. The MP4s are silent, 1920×1080 H.264 videos. The 3D generation recording uses Godot Compatibility and its trees and background differ visibly from Forward+ gameplay.

## Pathfinding

Run `res://scenes/demos/pathfinding_presentation.tscn`. Space starts/pauses, R restarts, and +/− change speed. Seed 549 uses the production spawn draw (four distinct rooms and a fifth random eligible tile), then relocates the additional room-2 enemy to tile (42, 8) in room 3 for this presentation. The other four spawns and all spawn RNG draws are preserved; gameplay spawning is unchanged. Local flow refresh and movement-selection methods remain production routines. Tile labels are cached terrain distances and may be stale away from the player. Odd enemy phases use preferred-move odds of 100% below 25, 80% at 25-39, 70% at 40-49, 60% at 50-59 and 50% at 60+. Even phases always use the existing preferred step; this is bounded pursuit, not a new exact search. Failed probability rolls below 40 wait instead of wandering; at 40+ wandering remains possible. The header identifies the next phase.

The player follows the six-room route, stops whenever an enemy is adjacent and defeats one enemy in two turns. The player has infinite health for this presentation. With two or fewer enemies the tile numbers disappear and colored lines show each enemy's exact occupancy-aware BFS path; enemies use the production exact BFS movement routine. When all enemies are defeated, `EnemyRepopulation` uses the Demo scene's configured empty-turn delay and spawn selection. The run ends when the player reaches the marked stairs in room 6; repopulation occurs only if its timer expires before then.

The player and enemies are schematic markers, and combat damage and attack animations are simplified for the presentation.

## Generation

Run `res://scenes/demos/generation_presentation.tscn`. The scene observes the real seed-549 standard generator: candidate acceptance/rejection, layout retries, elevations, room carving, completed connections and spawn placement. It invokes the staged 3D dungeon renderer on the same `DungeonData`, using the playable Demo's lighting settings. It then switches to the gameplay camera's 35-degree pitch and perspective field of view, moved back to frame the map. The staged view shows renderer milestones, not every individual mesh placement. The overview includes the playable Chimchar and sunlight atmosphere, but deliberately leaves the whole layout visible and does not instantiate encounter actors. It is therefore a presentation view rather than an exact gameplay capture.

The generation observer remains unset during normal gameplay.

To reproduce the alternating recording (Godot Movie Maker, followed by FFmpeg):

```powershell
godot --path . --rendering-method gl_compatibility --resolution 1920x1080 --write-movie .godot/pathfinding-alternating.avi --fixed-fps 30 res://scenes/demos/pathfinding_presentation.tscn -- --record-demo
ffmpeg -i .godot/pathfinding-alternating.avi -an -c:v libx264 -crf 18 -pix_fmt yuv420p -movflags +faststart presentation/videos/pathfinding-alternating.mp4
```

The 2026-12-10 capture uses installed Godot 4.7.2 Compatibility. The final state is held for two seconds after reaching the stairs. It is a schematic simulation, not a gameplay performance measurement.
