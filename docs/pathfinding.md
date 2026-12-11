# Enemy pathfinding

The targeted local distance refresh was finalized on 2026-12-03; the alternating enemy-phase pursuit policy was added on 2026-12-10. Standard pursuit uses cached distant values. Gameplay has no pathfinding strategy toggles. Original and exact-route comparison implementations exist only in offline test fixtures.

## Shared distances and local refresh

Pathfinding uses `DungeonData` tile coordinates and `can_traverse()`. Walls, elevation changes and directional stairs therefore follow the same rules as gameplay movement; the rendered meshes and physics do not supply another navigation graph.

The initial field is built by BFS outward from the player's tile. Each reachable tile receives a terrain distance to that player position. Enemies share the field rather than each rebuilding the same terrain search.

When the player moves, refresh the union of the old and new 5x5 regions: 30 positions for a one-tile cardinal move and 34 for a diagonal move. BFS is allowed to explore outside that region, following routes around walls until every reachable requested tile has a replacement distance. Only the requested local values are written back. Farther cached values remain untouched.

The write region is small, but the search is not guaranteed to visit only 30 or 34 tiles. Long detours can require exploring much of the floor. A reachable local tile must not become unknown simply because its route leaves the box. Only a genuinely unreachable tile loses its entry after the search exhausts the reachable graph.

A full field rebuild still occurs on the ten-enemy-phase cadence, immediately when the floor or topology changes, and on a target jump larger than one tile. A stationary player does not require a local refresh. Distant values can remain approximate until a full rebuild.

## Enemy movement and occupancy

With more than two living enemies, each enemy searches at most 64 nearby tiles for an unoccupied tile with a lower recorded distance, then takes the first step toward it. It avoids immediately reversing its preceding move. If it finds no acceptable improving route, it waits. Local distances are refreshed accurately, but the complete cached field and bounded movement remain approximate; this does not guarantee globally shortest pursuit.

Enemies act sequentially in shuffled order. Occupancy is updated after each action, so later enemies use the current positions of earlier enemies. Occupancy is checked during movement selection, separately from the terrain distance field.

As of 2026-12-10, a shared floor-local enemy-phase counter alternates probability pursuit (odd phases) and guaranteed preferred pursuit (even phases). It resets on floor load; cancelled actions before the enemy phase do not advance it. Guaranteed phases reuse the existing bounded preferred step without extra searches or movement RNG draws. Attacks retain their existing priority. The probability phases use:

| Recorded terrain distance | Chance of choosing the preferred step |
| --- | ---: |
| Below 25 | 100% |
| 25-39 | 80% |
| 40-49 | 70% |
| 50-59 | 60% |
| 60 or more | 50% |

On a failed probability roll below distance 40, the enemy stays in place without drawing a wandering alternative. At distance 40 and above, failed rolls still choose a valid wandering alternative or wait if none exists.

With two or fewer known living enemies, movement instead uses exact occupancy-aware BFS and bypasses those random pursuit penalties. Main still requests the shared field when regular enemies exist; the two-enemy rule changes movement selection, not field construction. The negative unknown-count sentinel does not enable this override. The no-field BFS fallback remains for standalone fixtures and callers without a shared field.

## Why refresh the departing strip?

The original local policy left tiles immediately outside the new 5x5 square with old values. The accepted version also refreshes the strip that was just close to the player, preventing those nearby stale numbers from misleading pursuit.

A rejected prototype erased that strip but restricted its replacement search to the local region. A reachable tile behind a detour could lose its number, causing an enemy to wait for a full rebuild. That implementation is removed. The accepted version follows the real route before replacing the distance. Its concrete regression test restores first contact from turn 58 to turn 19, matching the original method in that case.

## Local-refresh evidence and presentation wording

The [final 30-map comparison](targeted_final_30_comparison.md) compares the original and targeted local-refresh methods, not the later alternating-phase policy. It covers five enemies on each standard map, with stationary, every-fourth-phase and every-phase moving-target workloads. Controlled first-contact tests use identical player-route prefixes and stop at contact to maintain legal occupancy. The later policy changes distance thresholds, probability rolls and phase-based selection while retaining the same local-refresh and bounded-search mechanisms. These changes add little decision work per enemy, so the earlier comparison remains relevant to the cost and behavior of the local-refresh mechanism. However, the new policy was not measured in that comparison: different movement decisions can change encounter trajectories and subsequent workload, so the earlier timing and first-contact results are not measurements of the new policy.

- Stationary: all 30 maps tied.
- Movement every fourth phase: all 30 maps tied.
- Movement every phase: 29 tied; one reached contact five turns earlier; none was later.

Across those 90 controlled map/workload pairs, 89 matched and one improved. This supports describing the change as an **edge-case guidance fix**. It does not establish a universal pursuit improvement or an optimal refresh radius. The frequent-movement controlled capped mean changed from 11.20 to 11.03 turns; the paired-map interval reaches zero.

The measured frequent-movement pathfinding cost rose from 0.488 to 0.577 ms per enemy phase. These are Godot 4.7.2 headless timings, not GPU frame times or a sustained-FPS guarantee. Godot 4.4.1 was not measured. The independently evolving encounter trials also recorded all-enemy arrivals, but different player routes limit their use as controlled evidence.

Suggested presentation wording:

> We share a distance field between enemies, cache distant values, and refresh the tiles around the moving player plus those that just left that area. The refresh follows real routes around obstacles, even when those routes leave the local box. In our final 30-map tests, controlled pursuit usually matched the original method and improved in one edge case, with no later first contacts. We treat this as a correctness refinement rather than a general speedup.

## Validation and historical comparisons

`validate_local_enemy_flow.gd` checks refresh distances, detours, write budgets, distant caching, invalidation and the repaired waiting regression. `validate_pursuit_refresh.gd` checks integration in all inherited modes. `validate_distant_pursuit.gd` and `validate_sequential_rounds.gd` cover pursuit pacing, the last-two rule and turn lifecycle.

The original local policy, exact cached flow and exact-route adapter are frozen under `tests/fixtures/pathfinding/` for reproducible historical comparisons. Gameplay scripts do not reference them. The retired restricted-union policy has no fixture or selectable mode. Historical reports retain their original measurements and are not descriptions of the current game.
