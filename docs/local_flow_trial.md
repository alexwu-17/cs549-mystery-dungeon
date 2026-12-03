# Local flow-map pursuit trial

Historical experiment/report. Current production pursuit odds and initial spawn counts are in [CURRENT_STATE](CURRENT_STATE.md); these recorded policies/results were not re-simulated for the accepted-state cleanup.

Historical original-local trial. The original implementation is frozen in `tests/fixtures/pathfinding/original_local_flow.gd` for these offline experiments. Current gameplay uses targeted nearby/departing-tile refresh, with no strategy toggles. See [current pathfinding](pathfinding.md) and [the final comparison](targeted_final_30_comparison.md).

The field is built from the player's tile, refreshed within the 5×5 square around the player when they move, and rebuilt after ten enemy phases or immediately on dungeon/topology change. Tiles outside the local square can retain old distances until the full rebuild. Each enemy searches at most 64 nearby tiles for a reachable, unoccupied tile with a lower recorded flow distance, takes the first step, and avoids an immediate reversal. If no improving tile is found it waits, even when other legal moves exist. The search respects authoritative traversal and tutorial room bounds. No full-floor BFS fallback is used in this mode.

Run `godot --headless --path . --script tests/compare_local_pursuit.gd`. The test generates ten standard floors, seeds 5492026–5492035, each with five generated spawns and a stationary player. It simulates independently shuffled sequential pursuit against the old per-enemy BFS, with the same random-order seed 82731. Enemies reaching a cardinally adjacent tile remain there, as if attacking; combat, damage, moving players and animation are not simulated. A run stops after a complete phase with no movement, or after 100 phases. The first no-movement phase is included in the count. Timings are a single headless run of pathfinding work summed across all phases, not repeated samples or frame times; different strategies may run different numbers of phases.

| Seed | BFS phases | BFS adjacent | Local phases | Local adjacent | Local fifth-enemy distance |
| ---: | ---: | ---: | ---: | ---: | ---: |
| 5492026 | 100 (limit) | 3 | 52 | 4 | 2 |
| 5492027 | 75 | 4 | 50 | 4 | 2 |
| 5492028 | 34 | 4 | 28 | 4 | 2 |
| 5492029 | 100 (limit) | 3 | 52 | 4 | 2 |
| 5492030 | 45 | 4 | 81 | 4 | 2 |
| 5492031 | 74 | 4 | 37 | 4 | 2 |
| 5492032 | 92 | 4 | 60 | 4 | 2 |
| 5492033 | 81 | 4 | 71 | 4 | 2 |
| 5492034 | 74 | 4 | 62 | 4 | 2 |
| 5492035 | 78 | 4 | 47 | 4 | 2 |

Across these cases, BFS stopped or timed out after a mean 75.3 phases, with 3.8 enemies adjacent on average. Local flow stopped after a mean 54 phases, with four adjacent in every case. Four is the maximum number of cardinally adjacent tiles. The fifth local-flow enemy stopped at terrain distance two in all ten cases, but it still had legal movement options: it waited because no acceptable improving step was found, not because it was physically trapped. Local flow's mean last arrival among the four adjacent enemies was 45.6 phases. BFS achieved four adjacent enemies in eight cases, with a mean last arrival of 68.1 phases in those eight; the other two hit the 100-phase limit with only three adjacent.

Total sampled pathfinding work averaged 169.0 ms per BFS run and 8.6 ms per local-flow run, but these are single observations with unequal phase counts and different paths. They are indicative only, not a reliable speedup or FPS measurement. The local strategy made 169.1 total moves on average versus BFS's 136.8; fewer phases does not mean fewer total moves. [Raw paths and per-enemy arrival rounds](local_pursuit_results.json) document the outcomes. Player movement and the quality of stale distance fields remain unverified in actual gameplay. Current test environment was Godot 4.7.2 headless, not 4.4.1.
