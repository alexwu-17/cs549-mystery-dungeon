# Final 30-map local-pursuit comparison

Final set: seeds **5492026-5492055**, five enemies per map, three workloads. The original ten-map batch is retained and combined with twenty additional maps. No maps were dropped or replaced based on outcomes.

## Methods

Original: cached distant values, new-square-only 5x5 refresh, periodic full rebuild, bounded local enemy search. Targeted: same enemy movement selection and periodic rebuilding, but BFS may explore outside the old/new 5x5 union to obtain real distances before writing only the requested local values. The faulty restricted-union implementation is removed and is not one of these methods.

### Evolving encounters

The existing experiment is extended unchanged: stationary preferred pursuit stops on a no-movement phase or after 100 phases; moving workloads run 100 phases and attempt player movement every fourth phase or every phase. Player navigation uses least-visited legal neighbors and avoids occupied cells. Enemy order and movement RNG are seeded independently. Within a pair the initial map, positions, seeds and rules match, but later player routes can diverge with occupancy. These trials measure complete simulated encounters, not pursuit against an identical moving target.

One warmup and six alternating-order timing repetitions per method/case; replays must reproduce the same outcomes. Timers include field queries and enemy step selection, excluding generation, player routing, occupancy updates, shuffling, correctness checks, combat, animations and rendering. The repetitions are repeated states, not additional independent maps. Raw results include hashes, full trajectories, arrivals and timing samples.

### Identical-target first contact

A separate test generates one terrain-valid player route per map/workload without consulting enemies, then gives exactly that route to both methods. Each has five live sequentially moving enemies. A trial stops at the first cardinal contact, before it could force the player through an occupied tile. This ensures identical player-route prefixes and legal occupancy. It measures the first encounter, not how long all five enemies take to surround a continuously moving player. Initial adjacency is phase zero. No contact by phase 100 is censored. Each deterministic trial is replayed to verify the result.

### Identical-target field-query timing

Replay the original method's player position history into both field policies. No enemy searches are timed. One warmup and six alternating repetitions per method/case. The same map hashes are verified when regenerating floors. This isolates update work from different chase trajectories. Initial and periodic full rebuilds, cache hits and local queries are all included.

Engine: **4.7.2-stable (official)**, headless; CPU: **AMD Ryzen 7 5800X3D 8-Core Processor**, Windows. Existing-ten and additional-twenty timings were collected in separate batches on the same engine/host; comparisons remain paired within map. Godot 4.4.1 and GPU frame-rate performance are unverified.

## Pathfinding cost

Times are equal-weight means of 30 per-map means. Delta intervals are paired-map bootstrap 95% intervals (10,000 resamples, fixed seed 20261203), not independent-phase intervals. They describe variability in this selected finite set; they are not proof about every dungeon or a full-game FPS claim.

| Workload | Mean phase ms original / targeted | Targeted-minus-original ms: 95% interval | Identical-target field-query ms original / targeted |
| --- | ---: | --- | ---: |
| Stationary | 0.219 / 0.219 | [-0.0033, +0.0043] | 0.1647 / 0.1661 |
| Move every fourth phase | 0.421 / 0.451 | [+0.0023, +0.0626] | 0.1544 / 0.1714 |
| Move every phase | 0.488 / 0.577 | [+0.0528, +0.1313] | 0.1749 / 0.2350 |

## Controlled first-contact turns

To retain censored trials, the primary summary caps no-contact trials at 100 phases. Contact counts are shown separately. Positive differences mean targeted pursuit took longer; zero does not imply identical paths. Faster/slower/tied counts compare capped per-map outcomes.

| Workload | Capped first-contact turns original / targeted | Mean delta and 95% paired-map interval | Contact count original / targeted | Targeted faster / slower / tied |
| --- | ---: | --- | ---: | --- |
| Stationary | 7.07 / 7.07 | +0.00 [+0.00, +0.00] | 30 / 30 | 0 / 0 / 30 |
| Move every fourth phase | 8.60 / 8.60 | +0.00 [+0.00, +0.00] | 29 / 29 | 0 / 0 / 30 |
| Move every phase | 11.20 / 11.03 | -0.17 [-0.50, +0.00] | 29 / 29 | 1 / 0 / 29 |

## All-enemy arrivals in evolving encounters

These match enemy identities that arrived under both methods. Counts expose omitted non-arrivals; there are 150 possible arrivals per workload. Moving player routes can differ, so this is a secondary descriptive comparison. Positive differences are not isolated causal evidence against an identical player route.

| Workload | Matched enemies | Mean arrival turns original / targeted | Total arrivals original / targeted | Earlier / later / same among matched |
| --- | ---: | ---: | ---: | --- |
| Stationary | 119 | 29.39 / 29.39 | 119 / 119 | 0 / 0 / 119 |
| Move every fourth phase | 60 | 12.85 / 12.80 | 63 / 62 | 2 / 1 / 57 |
| Move every phase | 67 | 18.46 / 17.75 | 70 / 71 | 6 / 5 / 56 |

## Additional encounter outcomes

Means per map. Waits with an available BFS route exclude adjacent enemies but can include deliberate pursuit-pacing waits. Final adjacency is only the terminal snapshot. Four cardinal attack positions are available.

| Workload | Moves original / targeted | Final adjacent original / targeted | Waits with route original / targeted | Player moves original / targeted |
| --- | ---: | ---: | ---: | ---: |
| Stationary | 181.5 / 181.5 | 3.97 / 3.97 | 0.3 / 0.3 | 0.0 / 0.0 |
| Move every fourth phase | 165.6 / 160.3 | 2.00 / 2.03 | 60.4 / 58.8 | 11.8 / 11.4 |
| Move every phase | 207.6 / 205.8 | 1.97 / 1.87 | 56.1 / 57.6 | 49.7 / 48.6 |

## Controlled first contact by map

-1 means no contact within 100 phases. Original / targeted pairs use identical predetermined routes up to the shorter observed prefix.

| Seed | Stationary | Every fourth phase | Every phase |
| ---: | ---: | ---: | ---: |
| 5492026 | 26 / 26 | 31 / 31 | 29 / 29 |
| 5492027 | 10 / 10 | 9 / 9 | 13 / 13 |
| 5492028 | 0 / 0 | 0 / 0 | 0 / 0 |
| 5492029 | 1 / 1 | 1 / 1 | 1 / 1 |
| 5492030 | 16 / 16 | 15 / 15 | 19 / 19 |
| 5492031 | 1 / 1 | 1 / 1 | 1 / 1 |
| 5492032 | 1 / 1 | 1 / 1 | 1 / 1 |
| 5492033 | 4 / 4 | 4 / 4 | 14 / 14 |
| 5492034 | 4 / 4 | 4 / 4 | 12 / 12 |
| 5492035 | 18 / 18 | 15 / 15 | 19 / 19 |
| 5492036 | 2 / 2 | 2 / 2 | 2 / 2 |
| 5492037 | 2 / 2 | 2 / 2 | 4 / 4 |
| 5492038 | 0 / 0 | 0 / 0 | 0 / 0 |
| 5492039 | 1 / 1 | 1 / 1 | 1 / 1 |
| 5492040 | 1 / 1 | 1 / 1 | 1 / 1 |
| 5492041 | 3 / 3 | 3 / 3 | 14 / 9 |
| 5492042 | 1 / 1 | 1 / 1 | 1 / 1 |
| 5492043 | 4 / 4 | 4 / 4 | 9 / 9 |
| 5492044 | 2 / 2 | 2 / 2 | 2 / 2 |
| 5492045 | 4 / 4 | 4 / 4 | 3 / 3 |
| 5492046 | 12 / 12 | 13 / 13 | 12 / 12 |
| 5492047 | 12 / 12 | 13 / 13 | 12 / 12 |
| 5492048 | 4 / 4 | 4 / 4 | 14 / 14 |
| 5492049 | 2 / 2 | 2 / 2 | 10 / 10 |
| 5492050 | 55 / 55 | -1 / -1 | -1 / -1 |
| 5492051 | 9 / 9 | 8 / 8 | 12 / 12 |
| 5492052 | 0 / 0 | 0 / 0 | 0 / 0 |
| 5492053 | 2 / 2 | 2 / 2 | 2 / 2 |
| 5492054 | 5 / 5 | 6 / 6 | 14 / 14 |
| 5492055 | 10 / 10 | 9 / 9 | 14 / 14 |

## Final interpretation and accepted implementation

The targeted method costs more CPU in the moving workloads. It did not produce slower controlled first contact on any map: stationary and every-fourth-phase trials tied on all 30, while every-phase trials tied on 29 maps and improved by five turns on seed 5492041. The resulting mean first-contact difference is only 0.17 phase, with a bootstrap interval reaching zero; this is not evidence of a universal pursuit improvement. Secondary all-enemy arrival averages also do not show the earlier ten-map slowdown after aggregation, but those target routes may diverge.

Targeted local refresh is the sole standard gameplay implementation. All strategy and rollback toggles have been removed after acceptance. Frozen original-local and exact-route implementations live only under tests/fixtures/pathfinding/ to reproduce historical comparisons; gameplay does not reference them. The restricted-union implementation is removed. Across the 90 controlled map/workload pairs, 89 tied and one improved, with none later. This supports an edge-case guidance fix, not a general speedup or optimality claim. See [current pathfinding](pathfinding.md). This is the final 30-map set; no additional seeds were selected after inspecting results.

## Artifacts and reproduction

- [Aggregated 30-map encounter data](targeted_local_final_30_results.json), with references to both input batches.
- [Aggregated paired field timings](targeted_refresh_final_30_results.json).
- [Identical-route first-contact data](targeted_fixed_route_30_results.json).
- [Summary metrics and paired-map intervals](targeted_final_30_summary.json).

```powershell
godot --headless --path . --script tests/compare_exact_local_pursuit.gd -- --targeted --seed-start=5492036 --maps=20 --output=res://docs/targeted_local_additional_20_results.json
godot --headless --path . --script tests/benchmark_local_refresh.gd -- --input=res://docs/targeted_local_additional_20_results.json --output=res://docs/targeted_refresh_additional_20_results.json
godot --headless --path . --script tests/compare_fixed_target_pursuit.gd
python tools/build_final_pursuit_report.py
```

The original ten-map input files are preserved. Each batch requires its final PASS and no script/assertion failures. Correctness checks cover reachable refresh targets, the repaired 39-turn case, legal sequential occupancy, deterministic replays and unchanged generation RNG. Fixed-route trials also check identical target prefixes and map identity. Host certificate/cache diagnostics are separate from test failures. No full suite, exports or sustained FPS test was run.
