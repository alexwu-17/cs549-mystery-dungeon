# Pathfinding comparison on ten generated floors

For the current accepted implementation, see [pathfinding](pathfinding.md). This historical comparison uses retired algorithms preserved only in offline test fixtures; it is not the current gameplay strategy.

Historical experiment/report. Current production pursuit odds and initial spawn counts are in [CURRENT_STATE](CURRENT_STATE.md); these recorded policies/results were not re-simulated for the accepted-state cleanup.

## Result

The cached flow map was fastest on average when the player moved every fourth turn, but it did not consistently outperform per-enemy BFS. When the player attempted to move every turn, BFS was fastest on average. These measurements do not establish a universally best implementation or an overall game frame-rate improvement.

| Workload | Enemies | BFS mean | Flow mean | Cached flow mean | Cache vs BFS | Cache vs flow | Cache faster than BFS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Move every fourth phase | 3 | 1.891 ms | 2.301 ms | 1.468 ms | 22.4% faster | 36.2% faster | 6/10 floors |
| Move every fourth phase | 4 | 2.562 ms | 2.904 ms | 2.070 ms | 19.2% faster | 28.7% faster | 6/10 floors |
| Move every fourth phase | 5 | 3.038 ms | 3.674 ms | 2.813 ms | 7.4% faster | 23.4% faster | 4/10 floors |
| Attempt move every phase | 3 | 1.956 ms | 2.387 ms | 2.326 ms | 18.9% slower | 2.6% faster | 2/10 floors |
| Attempt move every phase | 4 | 2.596 ms | 2.907 ms | 2.878 ms | 10.9% slower | 1.0% faster | 3/10 floors |
| Attempt move every phase | 5 | 3.149 ms | 3.647 ms | 3.615 ms | 14.8% slower | 0.9% faster | 2/10 floors |

Means are arithmetic averages of the ten per-floor means, in milliseconds per enemy phase. Percentages compare those averages. The player changed tile in 2–3 of the 15 possible transitions per floor in the first workload, and 7–15 in the second, depending on available legal moves. A cache hit requires the exact same player tile and topology; moving generally requires a full rebuild.

Across all three enemy counts, the first workload averages 2.497 ms BFS, 2.960 ms flow and 2.117 ms cached flow: cached flow is 15.2% faster than BFS and 28.5% faster than uncached flow, but beats BFS in only 16 of 30 floor/count cases. The second averages 2.567 ms, 2.980 ms and 2.940 ms: cached flow is 14.5% slower than BFS and 1.3% faster than uncached flow. The first workload's average of the 30 per-case p95 values is 2.991 ms BFS, 3.548 ms flow, and 3.369 ms cached; for the second it is 3.210 ms, 3.740 ms, and 3.680 ms. These are averages of individual p95s, not a pooled p95.

## Method

Reproduce with Godot 4.7.2:

```sh
godot --headless --path . --script tests/benchmark_generated_pathfinding.gd -- --multi
```

The benchmark uses the production default dungeon generation configuration and seeds 5492026 through 5492035, including the original seed and nine additional floors. All generated without fallback. They contain 6–9 rooms, 1–4 ramps and 247–425 recorded tiles. The original generator supplies five spawn positions; 3- and 4-enemy cases use its first 3 or 4 positions. The player starts at the generated spawn. Reproducible enemy shuffle uses independent seed 82731.

For each floor, count and workload, the fixture records 16 sequential enemy phases, using BFS to capture current player and enemy positions, shuffled order, and occupancy before each action. Both flow strategies are measured against those same snapshots and assert that every selected movement step matches BFS. Adjacent enemies remain in place as if attacking; no damage, death, attacks, or other gameplay systems are simulated. The movement schedule is prescribed rather than sampled from actual player sessions.

Each case has one warmup and six timed repetitions of the 16 phase snapshots per method, with rotated method order and a fresh cache per repetition. This produces 96 timing samples per method per floor/count/workload, but only 16 distinct states; repetitions are not independent levels or gameplay turns. Timings include the distance map build when applicable and all enemy movement decisions including fallback searches. They exclude rendering, animation, combat, data generation, and snapshot creation. They are wall-clock timings on the available machine and can vary with load. Godot 4.4.1 was not available for this run.

The [machine-readable results](pathfinding_ten_seed_results.json) contain all 60 cases, per-case means, medians and p95s, player goal changes, plus floor identities and tile/elevation hashes. Hashes do not include every ramp metadata field. The seed values identify the scenarios for this generator version; changes to the generator or engine may change the produced maps.

## Reporting language

> On ten seeded procedurally generated dungeon floors, a cached player-centered flow map with BFS fallback reduced average pathfinding time by 15.2% relative to per-enemy BFS for a scripted workload in which the player moved approximately once every four phases. In a workload where the player attempted to move every phase, the same cached method was 14.5% slower on average. The methods made identical movement decisions in the tested states. These are headless pathfinding measurements, not overall gameplay frame-rate measurements.

## Higher-enemy crossover trial

On the same ten seeds, `godot --headless --path . --script tests/benchmark_pathfinding_crossover.gd` generated each floor using the standard settings except `skeleton_limit = 20`, then tested the first 5, 10, 15 and 20 generated enemy positions. The first five positions and terrain follow the same seeded generator sequence as the earlier trial. These higher counts are stress cases, not established demo balance. The same two scripted player workloads, 16-phase snapshots and rotating sequential enemy order were used; each case uses one warmup and three alternating-order repetitions (48 measurements of 16 distinct states per method). All selected steps matched BFS. Results from Godot 4.7.2 headless, means averaged equally over the ten floor means:

| Workload | Enemies | BFS mean | Flow mean | Cached flow mean | Cache vs BFS | Cache faster than BFS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Move every fourth phase | 5 | 3.076 ms | 3.689 ms | 2.840 ms | 7.7% faster | 4/10 floors |
| Move every fourth phase | 10 | 5.906 ms | 7.001 ms | 6.212 ms | 5.2% slower | 3/10 floors |
| Move every fourth phase | 15 | 8.068 ms | 9.494 ms | 8.465 ms | 4.9% slower | 2/10 floors |
| Move every fourth phase | 20 | 9.715 ms | 11.088 ms | 10.209 ms | 5.1% slower | 1/10 floors |
| Attempt move every phase | 5 | 3.199 ms | 3.692 ms | 3.674 ms | 14.9% slower | 2/10 floors |
| Attempt move every phase | 10 | 6.117 ms | 7.370 ms | 7.071 ms | 15.6% slower | 1/10 floors |
| Attempt move every phase | 15 | 8.091 ms | 9.304 ms | 9.049 ms | 11.8% slower | 1/10 floors |
| Attempt move every phase | 20 | 10.013 ms | 11.338 ms | 11.076 ms | 10.6% slower | 1/10 floors |

No reliable crossover emerged through 20 enemies on these floors. The 5-enemy numbers differ slightly from the earlier trial because the benchmarks were rerun at a different time with fewer repetitions. Higher actor counts create different congestion and can change how often the player is able to move; 1–3 goal changes occurred in the first workload and 3–15 in the second. Runtime costs may include shared-map generation, route checks and per-enemy fallback BFS; fallback counts were not instrumented. These synthetic cases do not establish results for every map, a larger dungeon, or real gameplay. [Raw crossover results](pathfinding_crossover_results.json) contain every case.
