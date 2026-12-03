# Exact cached pursuit versus approximate local pursuit

Measured 2026-12-03. This report accompanies the requested pathfinding milestone; it does not replace earlier historical measurements.

Superseded implementation choice: the user retained bounded local pursuit and requested departing-strip refresh instead. Exact pursuit is optional, not the default. See [the current local-refresh report](targeted_local_pursuit_comparison.md). The numbers below remain the recorded exact-versus-original experiment.

## Behavior and rollback

The exact method tested here rebuilds the terrain distance field when the player changes tile, when topology changes, or when the floor changes. It reuses that field while the target is unchanged. Each enemy checks its preferred terrain-shortest route against live occupancy and uses occupancy-aware BFS when blocked. With two or fewer living enemies, the existing direct BFS rule still applies. The distance-based 100%/60%/20% pursuit policy, turn order and gameplay rules are unchanged. Accurate distances can change which pursuit band applies compared with a stale field.

Historical exact-flow and cache implementations now live only in `tests/fixtures/pathfinding/` for the offline benchmark. Runtime strategy toggles have been removed; see [current pathfinding](pathfinding.md).

## Experiment

- Ten standard generated floors, seeds 5492026 through 5492035; five generated enemies each; no fallback layouts. Each pair uses identical initial terrain, elevations and spawn positions. All three workloads reuse the same generated map per seed.
- Stationary trial follows the older local-pursuit experiment: pure preferred movement, up to 100 phases, stopping at the first phase with no enemy movement. Enemies adjacent to the player hold their position as if attacking.
- Moving trials run 100 phases and apply the current distance-based pursuit probabilities. The player attempts to move every fourth phase or every phase, choosing a least-visited legal neighbor with seeded tie-breaking. Stairs and occupied tiles are excluded. This is scripted exploration, not optimal evasion.
- Sequential enemy order is shuffled with seed 82731; route tie-breaking uses 9173; enemy movement seeds are 61000 through 61004. Independent RNG streams prevent one method from changing the other method's action-order draws.
- One warmup and six timed repetitions per method/case, alternating method order. Replays assert identical trajectories within each method. Repetitions are repeated states, not independent maps.
- Methods run independently after their identical initial conditions. Enemy positions, subsequent legal player moves and routes can diverge. These are paired scenario simulations, not identical-occupancy snapshot timings. Actual player moves and full trajectories are retained in the raw data.
- Timing includes only distance-field queries/builds, preferred-step selection and pursuit pacing. Generation, player routing, occupancy updates, shuffling, truth-field construction, reference BFS validation and output are outside the measured intervals. Timer and test instrumentation overhead remain. No rendering, combat damage, species moves, death, respawn or animation is simulated. Five enemies remain alive, so the last-two-enemy override is covered separately by focused validation.
- Every exact field is checked against a fresh whole-floor BFS field every phase. Every exact preferred step is checked against occupancy-aware BFS before optional pursuit pacing. Every actual move is checked for traversal legality and live occupancy. Pursuit must not consume generation RNG.

Engine: **4.7.2-stable (official)**, headless; OS: **Windows**; CPU: **AMD Ryzen 7 5800X3D 8-Core Processor**. Godot 4.4.1 and GPU gameplay timing are unverified. Wall-clock timings are host-dependent, not an FPS measurement.

## Summary

Exact pursuit had higher mean pathfinding cost in all 30 map/workload pairs. It eliminated sampled stale distances, which affected 29.0% and 44.4% of local-field entries in the two moving workloads. This is a distance-correctness refinement, not a measured speed improvement. Stationary local pursuit reached four simultaneous adjacent enemies on all ten maps; exact pursuit did so on eight within the 100-phase limit. Moving-trial final adjacency averaged 2.0 versus 2.1 and 1.8 versus 2.0 (local versus exact), but the independently evolving player routes prevent a universal chase-quality claim.

Times below are arithmetic means of the ten per-map mean phase costs. The p95 column is the largest per-map p95 in that workload, not a pooled percentile. L = earlier local method; E = exact cached method.

| Workload | Mean phase ms L / E | Worst map p95 ms L / E | Moves L / E | Final adjacent L / E | Enemy-adjacent phases L / E | Stale field entries L / E |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Stationary; preferred pursuit only | 0.239 / 3.008 | 2.247 / 7.278 | 174.6 / 136.1 | 4.0 / 3.8 | 112.1 / 150.4 | 0.0% / 0.0% |
| Move attempt every fourth phase; production pacing | 0.437 / 5.208 | 2.537 / 11.274 | 157.8 / 90.2 | 2.0 / 2.1 | 171.8 / 173.3 | 29.0% / 0.0% |
| Move attempt every phase; production pacing | 0.613 / 5.590 | 2.455 / 13.250 | 207.6 / 122.1 | 1.8 / 2.0 | 144.8 / 163.0 | 44.4% / 0.0% |

An enemy-adjacent phase counts one enemy adjacent to the current player at the end of one phase; four adjacent enemies for ten phases gives 40. Final adjacency in moving trials is only the final snapshot, not a win/loss measure. The stationary player has at most four cardinal attack positions. Stale-entry percentages compare stored values with freshly computed terrain distances across all reachable tiles and phases; this includes finite but incorrect values and missing entries.

| Workload | Phases L / E | Total search ms/run L / E | Player moves L / E | Waits with an available BFS route L / E | Full field builds L / E | Fallback BFS calls L / E |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Stationary; preferred pursuit only | 56.9 / 75.6 | 13.43 / 237.79 | 0.0 / 0.0 | 0.3 / 0.0 | 6.2 / 1.0 | 0.0 / 194.6 |
| Move attempt every fourth phase; production pacing | 100.0 / 100.0 | 43.66 / 520.77 | 10.5 / 9.1 | 58.9 / 26.9 | 10.0 / 10.1 | 0.0 / 278.9 |
| Move attempt every phase; production pacing | 100.0 / 100.0 | 61.33 / 559.05 | 51.1 / 38.1 | 67.1 / 32.8 | 10.0 / 39.1 | 0.0 / 273.1 |

Waits with an available route exclude enemies already adjacent. In moving trials they can include a legitimate pacing wait, not just a pathfinding stall. Preferred-only stationary waits are more directly comparable. Total run cost in the stationary experiment includes unequal numbers of phases; per-phase timing and chase outcomes must be read together.

## Per-map outcomes

### Stationary; preferred pursuit only

| Seed | Phase ms L / E | Phases L / E | Moves L / E | Final adjacent L / E | First four adjacent phase L / E | Player moves L / E |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 5492026 | 0.282 / 3.648 | 51 / 88 | 205 / 181 | 4 / 4 | 49 / 87 | 0 / 0 |
| 5492027 | 0.299 / 3.830 | 41 / 53 | 134 / 124 | 4 / 4 | 40 / 52 | 0 / 0 |
| 5492028 | 0.189 / 1.283 | 28 / 28 | 60 / 52 | 4 / 4 | 27 / 27 | 0 / 0 |
| 5492029 | 0.244 / 2.163 | 51 / 87 | 187 / 159 | 4 / 4 | 50 / 86 | 0 / 0 |
| 5492030 | 0.250 / 3.203 | 94 / 100 | 305 / 182 | 4 / 3 | 93 / -1 | 0 / 0 |
| 5492031 | 0.157 / 1.896 | 75 / 52 | 144 / 93 | 4 / 4 | 38 / 51 | 0 / 0 |
| 5492032 | 0.214 / 3.203 | 64 / 93 | 181 / 162 | 4 / 4 | 63 / 92 | 0 / 0 |
| 5492033 | 0.230 / 3.053 | 70 / 100 | 221 / 124 | 4 / 3 | 67 / -1 | 0 / 0 |
| 5492034 | 0.268 / 3.739 | 46 / 68 | 129 / 107 | 4 / 4 | 45 / 67 | 0 / 0 |
| 5492035 | 0.254 / 4.062 | 49 / 87 | 180 / 177 | 4 / 4 | 48 / 86 | 0 / 0 |

### Move attempt every fourth phase; production pacing

| Seed | Phase ms L / E | Phases L / E | Moves L / E | Final adjacent L / E | First four adjacent phase L / E | Player moves L / E |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 5492026 | 0.701 / 7.522 | 100 / 100 | 183 / 167 | 1 / 2 | -1 / -1 | 24 / 18 |
| 5492027 | 0.543 / 6.413 | 100 / 100 | 193 / 79 | 2 / 2 | -1 / -1 | 8 / 8 |
| 5492028 | 0.485 / 2.624 | 100 / 100 | 86 / 41 | 3 / 3 | -1 / -1 | 4 / 3 |
| 5492029 | 0.328 / 2.522 | 100 / 100 | 178 / 162 | 1 / 2 | -1 / -1 | 24 / 18 |
| 5492030 | 0.247 / 6.248 | 100 / 100 | 176 / 132 | 2 / 2 | -1 / -1 | 6 / 10 |
| 5492031 | 0.359 / 4.794 | 100 / 100 | 141 / 51 | 2 / 2 | -1 / -1 | 4 / 4 |
| 5492032 | 0.252 / 4.879 | 100 / 100 | 209 / 70 | 3 / 2 | -1 / -1 | 12 / 7 |
| 5492033 | 0.455 / 5.938 | 100 / 100 | 137 / 93 | 2 / 2 | -1 / -1 | 11 / 11 |
| 5492034 | 0.741 / 5.273 | 100 / 100 | 107 / 32 | 2 / 2 | -1 / -1 | 4 / 4 |
| 5492035 | 0.256 / 5.866 | 100 / 100 | 168 / 75 | 2 / 2 | -1 / -1 | 8 / 8 |

### Move attempt every phase; production pacing

| Seed | Phase ms L / E | Phases L / E | Moves L / E | Final adjacent L / E | First four adjacent phase L / E | Player moves L / E |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 5492026 | 0.709 / 8.038 | 100 / 100 | 278 / 259 | 1 / 1 | -1 / -1 | 99 / 99 |
| 5492027 | 0.729 / 6.895 | 100 / 100 | 223 / 101 | 2 / 2 | -1 / -1 | 35 / 28 |
| 5492028 | 1.152 / 2.741 | 100 / 100 | 123 / 98 | 2 / 3 | -1 / -1 | 23 / 19 |
| 5492029 | 0.418 / 3.383 | 100 / 100 | 283 / 194 | 1 / 2 | -1 / -1 | 99 / 57 |
| 5492030 | 0.436 / 6.153 | 100 / 100 | 318 / 97 | 2 / 2 | -1 / -1 | 99 / 27 |
| 5492031 | 0.744 / 3.713 | 100 / 100 | 148 / 122 | 2 / 2 | -1 / -1 | 23 / 28 |
| 5492032 | 0.375 / 5.104 | 100 / 100 | 190 / 96 | 2 / 2 | -1 / -1 | 20 / 29 |
| 5492033 | 0.539 / 6.548 | 100 / 100 | 181 / 99 | 2 / 2 | -1 / -1 | 42 / 33 |
| 5492034 | 0.716 / 6.441 | 100 / 100 | 129 / 60 | 2 / 2 | -1 / -1 | 22 / 24 |
| 5492035 | 0.315 / 6.891 | 100 / 100 | 203 / 95 | 2 / 2 | -1 / -1 | 49 / 37 |

A first-four phase of -1 means that four simultaneous adjacent enemies were not observed during the run. Per-enemy first-arrival phases, terminal true distances, paths, full-build/fallback counts, timing samples and replay hashes are in the [raw results](exact_local_pursuit_results.json).

## Interpretation

For a stationary target the local field is already current; differences there come from movement selection, route inspection and occupancy fallback rather than stale-distance removal. The exact method removes the inconsistent-distance problem by construction and in all sampled checks. It is not claimed to be a speed optimization over bounded local pursuit. Full route inspection and occupancy-aware fallback searches can add substantial work, particularly for an extra enemy unable to reach the player through occupied attack positions. Fresh terrain distances do not guarantee an available unoccupied route.

Compare moving-trial contact counts and outcomes alongside actual player movement: independently evolving occupancy changes which player moves succeed. These trials do not establish that either method always catches a moving player faster. The stationary case is closest to the earlier local-flow report, but uses the current generator/source and is freshly measured; historical numbers are not substituted.

## Reproduction and validation

```powershell
godot --headless --path . --script tests/compare_exact_local_pursuit.gd
godot --headless --path . --script tests/validate_pursuit_refresh.gd
```

The comparison prints a final PASS only after all 30 cases and their repeated replays pass and raw results are written. Focused owner checks also cover flow/cache topology invalidation, current local refresh integration, pursuit pacing, the last-two-enemy rule and sequential round lifecycle. Known host certificate/cache diagnostics are distinct from script/assertion failures. No exports, full suite or sustained frame-rate test was run.
