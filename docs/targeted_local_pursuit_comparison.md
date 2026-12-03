# Targeted local distance refresh

Initial ten-map results. The [final 30-map report](targeted_final_30_comparison.md) aggregates this batch with twenty additional maps and adds controlled identical-route first-contact tests. Use that report for the final comparison and default decision.

Measured 2026-12-03. Current replacement for the [rejected restricted-union experiment](departed_local_pursuit_comparison.md). The restricted-union implementation has been removed, not retained as a toggle.

## What changed

Keep the original bounded enemy search and distant cached values. When the player moves, request the union of the old and new 5x5 regions: 30 positions for cardinal movement, 34 for diagonal movement. Run one BFS outward from the new player position, allowing it to leave that region and follow real routes around walls. Stop when all requested reachable targets are found, or the reachable search is exhausted. Only requested local values are written back; distant cached values are untouched.

The number of values replaced is bounded, but the number of tiles explored is not restricted to 30/34. A winding detour or unreachable requested tile can require exploring the entire reachable floor. No per-enemy full-floor BFS is added to local pursuit. The existing ten-phase full rebuild, floor/topology invalidation, distance-based pursuit pacing, last-two-enemy exact rule and sequential occupancy handling remain. Stationary targets reuse their field. A target jump larger than one tile rebuilds rather than creating a large local write region.

Historical configuration flags from this initial trial have been removed. Current gameplay has one standard pursuit implementation; original and exact-route baselines are offline fixtures under `tests/fixtures/pathfinding/`. See [current pathfinding](pathfinding.md).

## Regression and correctness

The rejected method erased enemy tile (4,7) on turn 12 of seed 5492030 because its route to player (6,4) left the local box. That caused nine waiting phases and delayed first contact from turn 19 to 58. The replacement obtains distance 7 through the real detour, moves immediately to (3,7), and restores first contact on turn 19 in a deterministic replay. The raw new comparison must also assert that original and replacement first-arrival phases for this enemy are both 19.

Unit checks exercise wall detours beyond the refresh box, all cardinal directions, a diagonal move, 30/34 write budgets, distant-value retention, disconnected tiles, cache lifecycle, periodic/topology rebuilding and the concrete waiting regression. The simulation checks every freshly requested reachable tile against whole-floor BFS. It checks legal sequential moves, deterministic repeated replays and unchanged generation RNG. Full distance fields remain approximate outside the refreshed region; correct local numbers do not guarantee globally optimal or faster pursuit.

## Experiment

Ten standard 42x32 maps (seeds 5492026 through 5492035), five generated enemies each, no fallback layouts. One warmup and six alternating-order timed repetitions per method/case. The same maps and initial positions are used for original and targeted methods. Both use identical bounded local movement code; only refresh differs.

- Stationary player: preferred movement only, stops at the first no-movement phase or at 100 phases, matching the older local-pursuit experiment.
- Every-fourth-phase and every-phase player move attempts: 100 phases, unchanged production distance-based pursuit pacing.
- Player chooses a least-visited legal unoccupied neighbor with seeded tie-breaking; stairs excluded. Enemy action-order seed 82731, player tie-break seed 9173, movement seeds 61000 through 61004. Occupancy changes sequentially. Adjacent enemies hold position as if attacking.
- No combat damage, species moves, death, respawn, animation or rendering is simulated. Five enemies remain alive; the last-two rule is validated separately.
- Within-method repeats must reproduce the same result. Stationary trajectories must match across methods. Moving trials evolve independently: different enemy positions can change subsequent player routes, so these are paired scenarios, not identical-target chase measurements.
- Timers include field queries and enemy movement selection. Generation, player decisions, occupancy updates, shuffling, reference BFS checks and output are outside measured intervals.
- A second timing experiment replays identical original-local player histories into both field-update methods, with no enemy searches in the timer. It uses the same ten map hashes, one warmup and six alternating repetitions, isolating update cost from divergent chase states.

Engine: **4.7.2-stable (official)**, headless; CPU: **AMD Ryzen 7 5800X3D 8-Core Processor**, Windows. Wall-clock timings are host-dependent. Godot 4.4.1, GPU frame times and sustained FPS remain unverified.

## Performance

Means are equal-weight averages of ten per-map phase means. Worst p95 is the largest individual map p95, not a pooled percentile. Refresh-only numbers include cache hits and periodic/initial full rebuilds, not just moving phases.

| Workload | Pathfinding ms/phase original / targeted | Worst map p95 ms original / targeted | Identical-target field-query ms/phase original / targeted |
| --- | ---: | ---: | ---: |
| Stationary, preferred pursuit | 0.215 / 0.211 | 1.843 / 1.876 | 0.1779 / 0.1795 |
| Move attempt every fourth phase | 0.382 / 0.389 | 2.330 / 2.187 | 0.1560 / 0.1687 |
| Move attempt every phase | 0.517 / 0.566 | 2.101 / 2.289 | 0.1776 / 0.2336 |

Stationary methods perform the same field work; small timing differences there are noise. Update cost can grow with detour length. Timings are pathfinding costs, not frame times.

## Turns to first contact

Arrival means first cardinal adjacency, including phase zero for initially adjacent enemies. Non-arrivals are -1, not zero. Matched means below compare the same enemy identities arriving in both methods; arrival counts show those excluded. All methods have 50 potential arrivals per workload.

| Workload | Matched enemies | Mean first arrival original / targeted | Total arrivals original / targeted | Earlier / later / same among matched |
| --- | ---: | ---: | ---: | --- |
| Stationary, preferred pursuit | 40 | 29.85 / 29.85 | 40 / 40 | 0 / 0 / 40 |
| Move attempt every fourth phase | 21 | 13.71 / 13.71 | 21 / 21 | 0 / 0 / 21 |
| Move attempt every phase | 22 | 19.95 / 20.50 | 22 / 23 | 0 / 2 / 20 |

The moving player may follow different routes after occupancy diverges. Matched arrival means are descriptive outcomes, not proof of faster pursuit against an identical trajectory. Repeated timing runs do not provide independent additional chase outcomes.

## Additional outcomes

| Workload | Moves original / targeted | Final adjacent original / targeted | Enemy-adjacent phases original / targeted | Waits with an available route original / targeted | Player moves original / targeted |
| --- | ---: | ---: | ---: | ---: | ---: |
| Stationary, preferred pursuit | 174.6 / 174.6 | 4.0 / 4.0 | 112.1 / 112.1 | 0.3 / 0.3 | 0.0 / 0.0 |
| Move attempt every fourth phase | 157.8 / 157.8 | 2.0 / 2.0 | 171.8 / 171.8 | 58.9 / 58.9 | 10.5 / 10.5 |
| Move attempt every phase | 207.6 / 205.4 | 1.8 / 1.8 | 144.8 / 145.8 | 67.1 / 66.1 | 51.1 / 49.6 |

An enemy-adjacent phase counts one enemy adjacent for one phase. Four is the maximum simultaneous stationary adjacency. Waits with a BFS route exclude adjacent enemies but may include intentional pacing waits in moving trials.

## Departing-edge distances

| Workload | Wrong finite departing values original / targeted | Missing departing values original / targeted | Global stale/missing values original / targeted |
| --- | ---: | ---: | ---: |
| Move attempt every fourth phase | 85.8% / 0.0% | 0.3% / 0.0% | 29.0% / 28.7% |
| Move attempt every phase | 85.9% / 0.0% | 5.3% / 0.0% | 44.4% / 42.2% |

Percentages compare fields with freshly computed global terrain distances. Departing-edge percentages aggregate reachable tiles just outside the new square but inside the previous square at movement phases. Global percentages include farther cached values that intentionally remain approximate.

## Per-map results

| Seed | Workload | Mean pathfinding ms original / targeted | First-arrival phases by enemy original / targeted | Final adjacent original / targeted | Largest local BFS visited set |
| ---: | --- | ---: | --- | ---: | ---: |
| 5492026 | stationary_preferred | 0.267 / 0.266 | [-1, 26, 39, 41, 49] / [-1, 26, 39, 41, 49] | 4 / 4 | 0 |
| 5492026 | move_every_4 | 0.678 / 0.643 | [-1, 31, -1, -1, -1] / [-1, 31, -1, -1, -1] | 1 / 1 | 37 |
| 5492026 | move_every_1 | 0.632 / 0.791 | [-1, 29, -1, -1, -1] / [-1, 29, -1, -1, -1] | 1 / 1 | 350 |
| 5492027 | stationary_preferred | 0.247 / 0.239 | [10, 23, 21, -1, 40] / [10, 23, 21, -1, 40] | 4 / 4 | 0 |
| 5492027 | move_every_4 | 0.462 / 0.470 | [9, 25, 21, -1, -1] / [9, 25, 21, -1, -1] | 2 / 2 | 287 |
| 5492027 | move_every_1 | 0.593 / 0.586 | [13, 21, 20, -1, -1] / [13, 26, 27, -1, -1] | 2 / 2 | 287 |
| 5492028 | stationary_preferred | 0.204 / 0.204 | [5, 27, -1, 2, 0] / [5, 27, -1, 2, 0] | 4 / 4 | 0 |
| 5492028 | move_every_4 | 0.409 / 0.401 | [5, -1, -1, 2, 0] / [5, -1, -1, 2, 0] | 3 / 3 | 38 |
| 5492028 | move_every_1 | 1.011 / 0.939 | [-1, 20, -1, 2, 0] / [13, 20, -1, 2, 0] | 2 / 2 | 34 |
| 5492029 | stationary_preferred | 0.191 / 0.191 | [50, 48, 1, 39, -1] / [50, 48, 1, 39, -1] | 4 / 4 | 0 |
| 5492029 | move_every_4 | 0.296 / 0.318 | [-1, -1, 1, -1, -1] / [-1, -1, 1, -1, -1] | 1 / 1 | 44 |
| 5492029 | move_every_1 | 0.345 / 0.428 | [98, -1, 1, -1, -1] / [98, -1, 1, -1, -1] | 1 / 1 | 44 |
| 5492030 | stationary_preferred | 0.214 / 0.223 | [16, -1, 26, 82, 93] / [16, -1, 26, 82, 93] | 4 / 4 | 0 |
| 5492030 | move_every_4 | 0.237 / 0.231 | [15, -1, 23, -1, -1] / [15, -1, 23, -1, -1] | 2 / 2 | 29 |
| 5492030 | move_every_1 | 0.354 / 0.464 | [19, -1, 55, -1, -1] / [19, -1, 55, -1, -1] | 2 / 2 | 146 |
| 5492031 | stationary_preferred | 0.158 / 0.155 | [3, 38, -1, 28, 1] / [3, 38, -1, 28, 1] | 4 / 4 | 0 |
| 5492031 | move_every_4 | 0.277 / 0.277 | [3, -1, -1, -1, 1] / [3, -1, -1, -1, 1] | 2 / 2 | 34 |
| 5492031 | move_every_1 | 0.678 / 0.705 | [-1, -1, -1, 17, 1] / [-1, -1, -1, 17, 1] | 2 / 2 | 34 |
| 5492032 | stationary_preferred | 0.225 / 0.212 | [20, -1, 34, 1, 63] / [20, -1, 34, 1, 63] | 4 / 4 | 0 |
| 5492032 | move_every_4 | 0.202 / 0.202 | [28, -1, 37, 1, -1] / [28, -1, 37, 1, -1] | 3 / 3 | 30 |
| 5492032 | move_every_1 | 0.282 / 0.299 | [19, -1, -1, 1, -1] / [19, -1, -1, 1, -1] | 2 / 2 | 30 |
| 5492033 | stationary_preferred | 0.206 / 0.197 | [20, 4, 61, -1, 67] / [20, 4, 61, -1, 67] | 4 / 4 | 0 |
| 5492033 | move_every_4 | 0.429 / 0.427 | [25, 4, -1, -1, -1] / [25, 4, -1, -1, -1] | 2 / 2 | 38 |
| 5492033 | move_every_1 | 0.435 / 0.509 | [24, 14, -1, -1, -1] / [24, 14, -1, -1, -1] | 2 / 2 | 113 |
| 5492034 | stationary_preferred | 0.225 / 0.230 | [4, 45, -1, 21, 14] / [4, 45, -1, 21, 14] | 4 / 4 | 0 |
| 5492034 | move_every_4 | 0.618 / 0.635 | [4, -1, -1, -1, 18] / [4, -1, -1, -1, 18] | 2 / 2 | 29 |
| 5492034 | move_every_1 | 0.599 / 0.624 | [12, -1, -1, 15, 14] / [12, -1, -1, 15, 14] | 2 / 2 | 29 |
| 5492035 | stationary_preferred | 0.215 / 0.196 | [-1, 18, 42, 24, 48] / [-1, 18, 42, 24, 48] | 4 / 4 | 0 |
| 5492035 | move_every_4 | 0.217 / 0.289 | [-1, 15, -1, 20, -1] / [-1, 15, -1, 20, -1] | 2 / 2 | 346 |
| 5492035 | move_every_1 | 0.239 / 0.316 | [-1, 19, -1, 25, -1] / [-1, 19, -1, 25, -1] | 2 / 2 | 346 |

The visited-set size counts scratch distances discovered by a local refresh, excluding periodic full builds. It can exceed the 30-position write region. Cardinal movement is used in the simulations; diagonal write budgets are checked by the unit test.

## Reproduction and artifacts

[Raw pursuit data](targeted_local_pursuit_results.json) include six timing repetitions, per-enemy arrivals and paths, player histories, waits, cache-build counts and exploration/write budgets. [Identical-target field timings](targeted_refresh_timing_results.json) contain the paired query samples. The rejected method's [historical report](departed_local_pursuit_comparison.md) is retained as evidence; its algorithm and benchmark option were removed.

```powershell
godot --headless --path . --script tests/compare_exact_local_pursuit.gd -- --targeted
godot --headless --path . --script tests/benchmark_local_refresh.gd
godot --headless --path . --script tests/validate_local_enemy_flow.gd
godot --headless --path . --script tests/validate_pursuit_refresh.gd
```

Run pursuit first: the refresh-only timing reads its original-player target histories. Historical comparisons instantiate frozen original-local fixtures directly. Known host certificate/cache diagnostics are separate from script/assertion failures. Focused tests also check shared flow, pacing, the last-two rule and sequential-round lifecycle. No full suite or export was run.
