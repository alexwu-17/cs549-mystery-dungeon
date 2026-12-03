# Retired experiment: restricted departing-strip refresh

**Removed from the implementation.** This report records the rejected method and its regression. The current replacement searches beyond the region to calculate real distances before writing local values; see [targeted local refresh](targeted_local_pursuit_comparison.md). The old `--departed` benchmark option is rejected; this method has no runtime toggle. The retained original 5x5 rollback is a different, earlier policy.

Measured 2026-12-03, after the user clarified that bounded local pursuit should remain active. This supersedes the default choice in the [exact-pursuit experiment](exact_local_pursuit_comparison.md).

## Implementation and toggles

The default retains distant cached distances and the existing bounded 64-visited-tile enemy search. On a one-tile move, the field refreshes the union of the old and new 5x5 regions: 30 positions for cardinal movement, 34 for diagonal movement. The union is exact, not the enclosing 6x6 rectangle. The five departing positions are erased and recomputed in the same local BFS as the new square. Wall/void positions count toward the position budget but do not receive distances.

The full field still rebuilds on the existing ten-enemy-phase cadence or immediately when the floor/topology changes. A target jump larger than one tile also rebuilds, preventing an unbounded union scan. Stationary targets require no local refresh. These are terrain distances; occupancy is still checked separately during each sequential enemy action.

| Main setting | Default | Effect |
| --- | --- | --- |
| `enemy_local_flow_enabled` | `true` | Bounded local pursuit; disabling selects the optional exact cached/BFS implementation |
| `enemy_refresh_departed_tiles_enabled` | `true` | New square plus departing strip; disabling restores the original new-square-only update |
| `enemy_flow_cache_enabled` | `true` | Controls caching only in the optional exact mode |

Changing the departing-strip setting invalidates the field once, avoiding mixing update policies. Pursuit probabilities, the last-two-enemies direct-BFS rule, occupancy, turn order, generation RNG and combat rules are unchanged. The new local mode does not perform per-enemy full-floor BFS fallback while more than two enemies remain.

This remains an approximation. A shortest route can leave the refresh region and return, so local distances are not guaranteed to match global BFS. A refreshed tile unreachable within the union loses its old entry instead of retaining a false finite gradient. Enemies lacking useful local guidance may wait until subsequent updates/full rebuilding. Farther cached values can still be stale; this change is not a global consistency guarantee.

## Paired experiment

Ten standard 42x32 maps, seeds 5492026 through 5492035, five generated enemies per map, no fallback layouts. Both methods use identical initial maps and spawns. One warmup and six alternating-order timed repetitions per method and workload; every repeat must replay the same trajectory within its method. Three workloads:

- Stationary player: preferred pursuit only, stops on the first no-movement phase or after 100 phases, matching the earlier local-pursuit experiment.
- Moving every fourth phase: 100 phases with the unchanged production distance-based pursuit pacing.
- Moving every phase: the same 100-phase setup with more frequent player move attempts.

Player navigation chooses least-visited legal neighbors with seeded tie-breaking and excludes occupied tiles and the floor exit. Enemy order uses seed 82731, player tie-breaking 9173 and enemy movement seeds 61000 through 61004. Enemies already adjacent hold position as if attacking. Combat damage, moves, death, respawn, rendering and animation are excluded; five enemies remain alive.

Both methods call the same `local_flow_step` and `distant_step` implementations. Only the field refresh policy differs. All movement is checked against traversal and live sequential occupancy; no per-enemy exact BFS fallback is permitted in this comparison. Fresh full fields and reference BFS searches are used for diagnostics outside measured intervals. Within-method repeats are deterministic; stationary trajectories must also match across methods. Moving trajectories and subsequent legal player moves may diverge between methods.

Pathfinding timers include field queries and movement selection, not player routing, occupancy updates, validation or generation. An additional **refresh-only** benchmark replays the exact same original-local player target history into both update policies, with no enemy searches in the timer. It verifies regenerated map hashes before replay, uses one warmup and six alternating repetitions, and isolates the extra update cost from changes in enemy positions and player routes.

Engine: **4.7.2-stable (official)**, headless; CPU: **AMD Ryzen 7 5800X3D 8-Core Processor**, Windows. These are host-dependent wall-clock measurements. Godot 4.4.1, GPU gameplay performance and sustained FPS are unverified.

## Timing

Values are arithmetic means of ten per-map phase means. Original = new 5x5 square only; union = new square plus departing strip. The worst p95 is the largest per-map phase p95, not a pooled percentile.

| Workload | Total pathfinding ms/phase original / union | Worst map p95 ms original / union | Identical-goal refresh-only ms/phase original / union |
| --- | ---: | ---: | ---: |
| Stationary, preferred pursuit | 0.225 / 0.228 | 2.361 / 2.191 | 0.1625 / 0.1589 |
| Move attempt every fourth phase | 0.381 / 0.375 | 2.297 / 2.024 | 0.1600 / 0.1595 |
| Move attempt every phase | 0.531 / 0.529 | 2.451 / 2.554 | 0.1750 / 0.1822 |

Stationary refresh does not change the algorithmic work, so differences there reflect timing noise. Refresh-only means include initial and periodic full rebuilds, as well as cache-hit phases; they are not costs of updating a single tile. Total pathfinding in moving trials includes independently evolving actor states, so it cannot alone isolate the cost of the additional five positions.

## Departing-edge diagnostics

At each player move, compare reachable tiles in the previous square but outside the new square against fresh global distances. Incorrect entries include missing values; wrong finite values exclude missing entries. A missing value prevents use of an old lure but can cause an enemy to wait. Percentages aggregate the sampled departing tiles across all ten maps and phases, not the whole dungeon.

| Workload | Wrong finite departing values original / union | Missing departing values original / union | Globally stale/missing field values original / union |
| --- | ---: | ---: | ---: |
| Move attempt every fourth phase | 85.8% / 0.0% | 0.3% / 0.6% | 29.0% / 28.7% |
| Move attempt every phase | 85.9% / 0.0% | 5.3% / 5.2% | 44.4% / 41.8% |

## Chase outcomes

These are means per map. Four is the maximum simultaneous cardinal adjacency for a stationary player. An enemy-adjacent phase counts one adjacent enemy for one phase. Waits with an available BFS route exclude adjacent enemies; in paced trials some waits are intentional policy choices, not pathfinding failures.

| Workload | Phases original / union | Moves original / union | Final adjacent original / union | Enemy-adjacent phases original / union | Waits with route original / union | Player moves original / union |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Stationary, preferred pursuit | 56.9 / 56.9 | 174.6 / 174.6 | 4.0 / 4.0 | 112.1 / 112.1 | 0.3 / 0.3 | 0.0 / 0.0 |
| Move attempt every fourth phase | 100.0 / 100.0 | 157.8 / 157.8 | 2.0 / 2.0 | 171.8 / 171.8 | 58.9 / 58.9 | 10.5 / 10.5 |
| Move attempt every phase | 100.0 / 100.0 | 207.6 / 206.0 | 1.8 / 1.7 | 144.8 / 141.3 | 67.1 / 67.4 | 51.1 / 50.2 |

## Turns to first contact

First arrival means the first recorded enemy phase in which an enemy becomes cardinally adjacent to the player, not entering the player's occupied tile. Phase zero includes enemies initially adjacent. Compare the same enemy identities that arrived in both methods; do not treat non-arrivals (-1) as zero or silently pool different arriving cohorts.

| Workload | Enemies arriving in both methods | Mean first-arrival phase original / union | Arrivals by 100 phases original / union |
| --- | ---: | ---: | ---: |
| Stationary, preferred pursuit | 40 | 29.85 / 29.85 | 40 / 40 |
| Move attempt every fourth phase | 21 | 13.71 / 13.71 | 21 / 21 |
| Move attempt every phase | 22 | 19.95 / 22.14 | 22 / 23 |

Among the 22 matched frequent-movement arrivals, one enemy arrived earlier, three later and eighteen at the same phase. The union method produced one additional arrival not present in the original method. Its mean over its own 23 arrivals was 21.74 phases; that is a different cohort from the matched comparison. Stationary first-four simultaneous adjacency averaged 52 phases in both methods. These measurements do not show faster average contact. Independently evolving player routes also prevent attributing moving-case arrival differences solely to enemy navigation.

Diagnostic replay of the largest delay (seed 5492030, first enemy, every-phase movement) identified a concrete regression: on phase 12, tile (4,7) left the player's previous region when the player moved from (6,5) to (6,4). Its global distance was 7, but it was unreachable inside the refresh union, so its entry was erased. `local_flow_step` immediately waits when its starting tile has no recorded distance. The enemy consequently waited on phases 12 through 20 until the periodic full rebuild on phase 21. Original pursuit retained a stale value of 6 and continued moving, reaching adjacency on phase 19; the union version first arrived on phase 58. The player's paths did not diverge until phase 52, so route divergence does not explain the initial missed arrival. This is a demonstrated invalidation/waiting weakness, not merely timing noise or different player navigation. The 39-phase arrival difference also includes later pursuit after the initial nine waiting phases.

## Per-map results

| Seed | Workload | Pathfinding ms/phase original / union | Moves original / union | Final adjacent original / union | Full builds original / union |
| ---: | --- | ---: | ---: | ---: | ---: |
| 5492026 | stationary_preferred | 0.275 / 0.291 | 205 / 205 | 4 / 4 | 6 / 6 |
| 5492026 | move_every_4 | 0.558 / 0.567 | 183 / 183 | 1 / 1 | 10 / 10 |
| 5492026 | move_every_1 | 0.748 / 0.750 | 278 / 278 | 1 / 1 | 10 / 10 |
| 5492027 | stationary_preferred | 0.297 / 0.313 | 134 / 134 | 4 / 4 | 5 / 5 |
| 5492027 | move_every_4 | 0.611 / 0.506 | 193 / 193 | 2 / 2 | 10 / 10 |
| 5492027 | move_every_1 | 0.587 / 0.511 | 223 / 215 | 2 / 2 | 10 / 10 |
| 5492028 | stationary_preferred | 0.177 / 0.184 | 60 / 60 | 4 / 4 | 3 / 3 |
| 5492028 | move_every_4 | 0.422 / 0.433 | 86 / 86 | 3 / 3 | 10 / 10 |
| 5492028 | move_every_1 | 1.016 / 0.993 | 123 / 125 | 2 / 2 | 10 / 10 |
| 5492029 | stationary_preferred | 0.182 / 0.188 | 187 / 187 | 4 / 4 | 6 / 6 |
| 5492029 | move_every_4 | 0.268 / 0.271 | 178 / 178 | 1 / 1 | 10 / 10 |
| 5492029 | move_every_1 | 0.387 / 0.402 | 283 / 283 | 1 / 1 | 10 / 10 |
| 5492030 | stationary_preferred | 0.291 / 0.288 | 305 / 305 | 4 / 4 | 10 / 10 |
| 5492030 | move_every_4 | 0.228 / 0.236 | 176 / 176 | 2 / 2 | 10 / 10 |
| 5492030 | move_every_1 | 0.347 / 0.333 | 318 / 314 | 2 / 1 | 10 / 10 |
| 5492031 | stationary_preferred | 0.151 / 0.152 | 144 / 144 | 4 / 4 | 8 / 8 |
| 5492031 | move_every_4 | 0.258 / 0.254 | 141 / 141 | 2 / 2 | 10 / 10 |
| 5492031 | move_every_1 | 0.624 / 0.637 | 148 / 148 | 2 / 2 | 10 / 10 |
| 5492032 | stationary_preferred | 0.192 / 0.203 | 181 / 181 | 4 / 4 | 7 / 7 |
| 5492032 | move_every_4 | 0.192 / 0.194 | 209 / 209 | 3 / 3 | 10 / 10 |
| 5492032 | move_every_1 | 0.282 / 0.290 | 190 / 190 | 2 / 2 | 10 / 10 |
| 5492033 | stationary_preferred | 0.219 / 0.201 | 221 / 221 | 4 / 4 | 7 / 7 |
| 5492033 | move_every_4 | 0.413 / 0.394 | 137 / 137 | 2 / 2 | 10 / 10 |
| 5492033 | move_every_1 | 0.424 / 0.441 | 181 / 181 | 2 / 2 | 10 / 10 |
| 5492034 | stationary_preferred | 0.265 / 0.258 | 129 / 129 | 4 / 4 | 5 / 5 |
| 5492034 | move_every_4 | 0.635 / 0.671 | 107 / 107 | 2 / 2 | 10 / 10 |
| 5492034 | move_every_1 | 0.643 / 0.678 | 129 / 123 | 2 / 2 | 10 / 10 |
| 5492035 | stationary_preferred | 0.203 / 0.197 | 180 / 180 | 4 / 4 | 5 / 5 |
| 5492035 | move_every_4 | 0.224 / 0.228 | 168 / 168 | 2 / 2 | 10 / 10 |
| 5492035 | move_every_1 | 0.254 / 0.255 | 203 / 203 | 2 / 2 | 10 / 10 |

## Artifacts and reproduction

[Paired pursuit raw results](departed_local_pursuit_results.json) retain per-enemy arrivals, paths, terminal true distances, waits, build counts, local refresh budgets, six timing repetitions and deterministic replay hashes. [Identical-goal refresh-only timings](departed_refresh_timing_results.json) retain the paired field-query samples.

```powershell
godot --headless --path . --script tests/compare_exact_local_pursuit.gd -- --departed
godot --headless --path . --script tests/benchmark_local_refresh.gd
godot --headless --path . --script tests/validate_local_enemy_flow.gd
godot --headless --path . --script tests/validate_pursuit_refresh_toggle.gd
```

The first command writes pursuit results; the refresh-only benchmark consumes those target histories and must run afterward. The older exact-versus-local experiment remains separately reproducible by omitting `--departed`. Historical local fixtures explicitly disable departing-strip refresh so their workload definitions remain stable.

Focused checks cover 30/34-position union budgets, all four cardinal directions, diagonal movement, stationary caching, departing-edge correction on open terrain, distant-value retention, wall-detour invalidation, target jumps, periodic/topology invalidation, inherited-mode defaults, both rollback options, unchanged RNG, pursuit pacing and sequential rounds. Known certificate/cache diagnostics are separate from script/assertion failures. No full suite, export or sustained frame-rate claim is made.
