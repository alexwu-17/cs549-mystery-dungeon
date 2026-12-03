# Current combat balance reference

Snapshot reviewed 2026-12-02. **No balance values were changed by documentation/legacy cleanup.** Authored resources and scripts are authoritative; these are game-specific stats, not mainline base stats. Historical balance proposals have been preserved in [AGENTS_CHECKPOINT_ARCHIVE](AGENTS_CHECKPOINT_ARCHIVE.md).

## Authored species snapshot

Source: `config/species/*.tres`.

| Species | Level | HP | Attack | Defense | Sp. Atk | Sp. Def |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Bidoof | 10 | 48 | 17 | 17 | 17 | 17 |
| Budew | 10 | 34 | 19 | 12 | 19 | 12 |
| Chimchar | 20 | 90 | 39 | 33 | 45 | 35 |
| Drapion | 30 | 92 | 25 | 43 | 47 | 43 |
| Feebas | 10 | 48 | 19 | 19 | 19 | 19 |
| Gible | 10 | 62 | 21 | 17 | 21 | 17 |
| Glameow | 10 | 48 | 21 | 11 | 20 | 7 |
| Mankey | 10 | 41 | 21 | 15 | 16 | 15 |
| Pikachu | 10 | 98 | 21 | 23 | 21 | 18 |
| Piplup | 20 | 105 | 36 | 42 | 39 | 39 |
| Psyduck | 10 | 46 | 20 | 12 | 21 | 11 |
| Riolu | 10 | 48 | 19 | 19 | 19 | 19 |
| Spiritomb | 30 | 120 | 55 | 49 | 30 | 50 |
| Stunky | 10 | 42 | 21 | 18 | 20 | 22 |
| Tangela | 10 | 48 | 16 | 12 | 26 | 12 |
| Turtwig | 20 | 84 | 41 | 41 | 32 | 43 |
| Vulpix | 10 | 46 | 20 | 18 | 21 | 18 |

## Damage and moves

`PokemonDamage.raw_damage()` uses the existing deterministic logarithmic formula, with category-specific effective offense/defense, clamped logarithm/raw damage and one final modifier/rounding step. Basic attacks use power 1 and multiplier 0.5. Species-less test/fallback actors retain their explicit fallback damage. Status moves deal no direct damage through this helper.

Moves use authored type, category, power, PP and effects in `config/moves/`. STAB is 1.5 for matching species types. `scripts/combat/pokemon_type_chart.gd` supplies current type effectiveness, including resistances/immunities; effectiveness is no longer globally neutral. Leave current formulas, chart, resource values, move choice/PP and five-turn stat-stage logic unchanged unless requested.

Starters select their initial moves from their species resources. Their elemental move unlocks on floor 3 through the existing acknowledgment/input-lock flow. The Spiritomb transition teaches Recovery through the existing battle state. Main owns peaceful recovery, delayed respawning and turn cancellation. Enemy pursuit/spawn counts are documented in [CURRENT_STATE](CURRENT_STATE.md); historical simulation findings are separate from current tuning.

## Validation

Use the owning focused test for a requested future change (damage/moves/status/recovery/repopulation/type-chart/encounter), following [AGENTS](../AGENTS.md). Older fixture assumptions and full-suite totals are not a reason to rebalance the accepted game. No fresh full combat suite was run for this documentation update.
