# Moving-player combat pursuit comparison

Historical experiment/report. Current production pursuit odds and initial spawn counts are in [CURRENT_STATE](CURRENT_STATE.md); these recorded policies/results were not re-simulated for the accepted-state cleanup.

Run `godot --headless --path . --script tests/compare_moving_combat_pursuit.gd`. This experiment compares original per-enemy BFS with the experimental 5×5 local flow strategy on the ten default-generated floors, seeds 5492026–5492035. Each has its five generated enemy positions. These are deterministic grid-level simulations, not recordings of actual Godot gameplay.

The player is Chimchar at its generated starting position. On each turn, if at least one enemy is cardinally adjacent, the player attacks, retaining the same adjacent target until it is defeated; otherwise the player moves to a legal, unoccupied least-visited neighboring tile, with deterministic seeded tie-breaking. The player does not step onto the stairs. If no legal move exists, that turn is a wait. Attacks and movement each consume a turn. Once all five enemies are defeated, the run stops; otherwise it stops after 400 turns.

All enemies use the current Stunky species stats and the existing damage formula. The player automatically faces the target and prioritizes Ember (20 PP), then Scratch (28 PP), then the basic attack. Since attacks are only chosen against adjacent targets, each Ember shot is in a legal unobstructed adjacent lane. In these fixtures Ember defeated every Stunky in one hit, so Scratch and basic were not exercised. Each surviving adjacent enemy is modeled as using Scratch, with the existing damage formula; enemy move selection, PP, ranged moves, stat effects and presentation are not simulated. Incoming damage is recorded, but the player is kept alive to complete the requested five encounters. Death and recovery are therefore not modeled.

After each player action, surviving enemies act in a seeded shuffled sequence, using the selected pursuit method and current occupancy. The player's route is generated separately in each simulation: since encounters and occupied tiles differ, the actual routes and subsequent random choices may diverge. These are equivalent policies and initial conditions, not identical player trajectories. An enemy's arrival turn is the first turn it is adjacent to the player (zero means already adjacent initially); defeat turns include the player's attack action. A projectile is not fired at distant enemies in this experiment because the specified combat trigger is adjacency.

| Seed | BFS last arrival | BFS all defeated | Local last arrival | Local all defeated |
| ---: | ---: | ---: | ---: | ---: |
| 5492026 | 95 | 96 | 50 | 51 |
| 5492027 | 103 | 104 | 44 | 45 |
| 5492028 | 30 | 31 | 32 | 33 |
| 5492029 | 91 | 92 | 55 | 57 |
| 5492030 | 117 | 118 | 78 | 79 |
| 5492031 | 68 | 69 | 34 | 36 |
| 5492032 | 64 | 65 | 40 | 41 |
| 5492033 | 103 | 104 | 68 | 69 |
| 5492034 | 103 | 104 | 55 | 56 |
| 5492035 | 78 | 79 | 47 | 48 |

Both methods completed all ten runs. Mean last arrival was 85.2 turns with BFS and 50.3 with local flow; mean all-defeated time was 86.2 and 51.5 turns respectively. Local flow completed sooner on nine floors; BFS was two turns faster on seed 5492028. Average player movement actions were 81.2 with BFS and 46.5 with local flow. Each run used five Ember attacks. The local method's shorter completion time is a property of this encounter policy and the paths chosen, not proof of faster or more consistent pursuit in all gameplay.

Single-run summed pathfinding times averaged 149.5 ms for BFS and 9.7 ms for local flow over the complete encounters. Runs had different numbers of turns and states, with no warmup or repeated timing, so these figures are descriptive only, not a controlled per-turn benchmark or an FPS claim. The player was not allowed to die, the species mix was fixed, and the player used an automated exploration policy. The 5×5 update can leave distant terrain distances stale for up to ten enemy phases; this experiment does not establish that all possible moving-player routes are safe or optimal. Godot 4.7.2 headless was used, not the project's target 4.4.1.

Per-enemy arrival/defeat turns, player movements, attacks, hypothetical incoming damage, full-map rebuild counts, and timings are recorded in [moving_combat_pursuit_results.json](moving_combat_pursuit_results.json).
