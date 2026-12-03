# Local-flow normal-render playtest

For the current accepted implementation, see [pathfinding](pathfinding.md). This historical comparison uses retired algorithms preserved only in offline test fixtures; it is not the current gameplay strategy.

Historical experiment/report. Current production pursuit odds and initial spawn counts are in [CURRENT_STATE](CURRENT_STATE.md); these recorded policies/results were not re-simulated for the accepted-state cleanup.

On 2026-11-24, `tests/profile_local_flow_playtest.gd` ran ten generated Demo floors with seeds 5492026–5492035. It used Godot 4.7.2 Forward+ via Metal on an Apple M1 Pro, with a 1920×1080 root viewport. Godot 4.4.1 was not available. This is an automated normal-render exercise, not a human playthrough or a baseline comparison against BFS.

Each floor had 45 warmup frames followed by 12 seconds of sampled frames. A script chose legal least-visited movement steps, attacked adjacent enemies, and allowed real player/enemy presentation and turn completion; it did not force-complete actions. Five enemies spawned on each floor. To control the workload, the player was Chimchar, enemies were the default Stunky scene (the enemy spawn table was disabled), Ember was installed at full PP, respawning was disabled, and the player was invincible. The exercise produced 467 movement actions and 44 attacks in total. Some enemies remained at the end of the fixed sample, so it did not complete all encounters.

Frame intervals use elapsed wall time between process-frame callbacks. The GPU timing query returned zero in this run, so no GPU-time conclusions are available. The metrics include rendering, gameplay and machine scheduling; they do not isolate pathfinding. A frame above 16.667 ms exceeds a 60 FPS frame-time budget, even though the game was not explicitly capped at 60 FPS. The test did not capture frame intervals during floor setup or warmup.

| Seed | Frames | Mean ms | p95 ms | Max ms | Frames >16.667 ms | Moves | Attacks |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 5492026 | 1476 | 8.13 | 11.09 | 1002.86 | 45 | 46 | 4 |
| 5492027 | 1650 | 7.27 | 9.77 | 31.09 | 45 | 47 | 5 |
| 5492028 | 1680 | 7.15 | 9.24 | 27.12 | 32 | 43 | 5 |
| 5492029 | 1654 | 7.26 | 9.24 | 28.51 | 48 | 51 | 4 |
| 5492030 | 1645 | 7.30 | 10.84 | 31.47 | 45 | 52 | 4 |
| 5492031 | 1477 | 8.13 | 11.50 | 31.86 | 30 | 37 | 5 |
| 5492032 | 1427 | 8.41 | 11.97 | 23.20 | 26 | 44 | 5 |
| 5492033 | 1349 | 8.90 | 11.99 | 1006.77 | 36 | 52 | 3 |
| 5492034 | 1672 | 7.18 | 9.91 | 31.65 | 33 | 51 | 5 |
| 5492035 | 1452 | 8.27 | 11.39 | 1008.86 | 34 | 44 | 4 |

All ten samples completed without script errors. Across 15,482 frames, the frame-weighted mean was 7.75 ms; 374 frames (2.42%) exceeded 16.667 ms. Each floor's p95 was 9.24–11.99 ms. Three floors had a roughly one-second maximum frame interval. The source of those spikes is unknown; these measurements do not establish whether they came from pathfinding, rendering, asset loading, operating-system scheduling, or another cause. They prevent a claim of stable sustained 60 FPS. The remaining seven floors also had maximum frame intervals of 23–32 ms.

[Raw per-floor results](local_flow_render_playtest_results.json) are included. Run with a real GPU and display using `godot --path . --script tests/profile_local_flow_playtest.gd`; the script rejects the headless renderer and writes its raw result to `/tmp/dungeon-local-flow-playtest.json`. A paired BFS-versus-local-flow render run, longer sessions, GPU profiling and manual visual verification remain outstanding.
