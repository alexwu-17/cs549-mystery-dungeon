# Failing validation tests (2026-12-01)

Historical results for the listed commits, not a test run of the accepted 2026-12-02 baseline. See [CURRENT_STATE](CURRENT_STATE.md); no full suite was rerun during cleanup.

This page lists the validation scripts that fail on `main` and on
`merge-background-main`, what each failure looks like, why it fails (or why we
suspect it does) and what to investigate to fix it. It is a hand-off note: no
test or game code was changed to produce it.

## Summary

- Godot 4.4.1 headless, full suite:
  - `main` (fe471ec): **52 / 86 pass**, 34 fail.
  - `merge-background-main` (merge 9ff98ab): **56 / 90 pass**, the same 34 fail.
    The merge added 4 passing background tests and no new failures.
- Almost every failure is a test that still describes the game **before** the
  Assignment 6 commits on `main`. The game changed on purpose; the tests were
  not updated. Only a few need a closer look to rule out a real bug (marked
  *Suspected* below).
- The background and terrain tests (out-of-bounds scenery, foliage, stones,
  bridges, lighting, sunlight) all pass.

Run the suite from the project folder (replace the Godot path with yours):

```bash
python tests/run_validations.py --godot "C:\path\to\Godot_v4.4.1-stable_win64.exe" --suite full --timeout 300
```

A test counts as passing only if it prints a line starting with `PASS:` and has
no `SCRIPT ERROR`, `Assertion failed` or `Parse Error` in its log. Logs are
written to `.godot/validation/<test>.log`. A failed assertion makes a headless
test hang until the timeout, so a slow failure is normal.

### What changed on `main` (the causes below refer to these)

Commits since the Assignment 5 baseline (`e652712`), newest first: fe471ec,
cbd0a88, c6e2e43, ef09b5e, 497d94c, 9510748, a259b07, fd541a8, c67e691, 38fe671,
2f188cd.

| Change | Where |
|---|---|
| **Stairs prompt**: stepping on the stairs now asks "go down?" and waits for an answer (`StairsPrompt`, `player.transition_locked` stays on until chosen) | `scripts/core/main.gd` |
| **Move-learned acknowledgement**: after "MOVE LEARNED: Ember" the game waits for the player to acknowledge (`awaiting_move_ack`) | `scripts/core/main.gd` |
| **Stats rebalanced**: e.g. Chimchar HP 76 -> 90, Sp. Atk 38 -> 45 (Def/Sp. Def changed too); Drapion Attack 50 -> 25 and a new move, Dance | `config/species/*.tres` (497d94c, fe471ec) |
| **More enemies**: `standard_generation.tres` `skeleton_limit` 3 -> 5 | `config/standard_generation.tres` |
| **Longer Demo**: 6 floors, Drapion on Floor 5 (`DRAPION_FLOOR`), final floor 6 with Spiritomb (`DEMO_FINAL_FLOOR`) | `scripts/core/game_mode_config.gd` (9510748, ef09b5e) |
| **Tutorial first**: the starter menu now opens on a tutorial choice (`show_tutorial_choice()`) | `scripts/ui/demo_start.gd` (c6e2e43, cbd0a88) |
| **Occlusion**: wall fading starts when more than **40%** of the player sprite is blocked (was 25%); selection frozen per tile | `scripts/dungeon/terrain_occlusion.gd` (a259b07) |
| **Stairs sprite**: `alpha_cut` 2 -> 0, `render_priority = -10` | `scenes/environment/` (a259b07 or later) |

**Confirmed** = the log and the code show the cause. **Suspected** = the cause
fits the evidence but has not been traced line by line.

---

## Group 1: the new stairs prompt and move acknowledgement (13 tests)

Tests walk onto the stairs, or learn Ember, and then expect the game to carry
on by itself. It now waits for the player, so the next step never happens.

**Shared fix to investigate:** add helpers to `tests/round_test_helper.gd` that
answer the stairs prompt ("yes") and acknowledge a learned move, and call them
from `complete_introduction()` (or right after a test reaches the stairs).
Most tests in this group should then pass without further edits. If a test is
about the prompt itself, give it its own assertions instead.

### validate_combat
- **What fails:** `round_test_helper.gd:85` (`complete_introduction`): the player is still `transition_locked` after the helper's five steps. The log ends with `STAIRS REACHED`.
- **Cause (Confirmed):** reaching the stairs now opens the stairs prompt; nobody answers it, so the next floor never loads and the lock stays on.
- **Fix to investigate:** answer the prompt in the helper (shared fix above).

### validate_hud
- **What fails:** same as validate_combat (`round_test_helper.gd:85` after `STAIRS REACHED`).
- **Cause (Confirmed):** stairs prompt left unanswered.
- **Fix to investigate:** shared fix.

### validate_modes
- **What fails:** same (`round_test_helper.gd:85` after `STAIRS REACHED`). This test also walks the floor sequence per mode.
- **Cause (Confirmed):** stairs prompt left unanswered. After that, its floor expectations also need checking against the 6-floor Demo (`DRAPION_FLOOR` 5, final floor 6).
- **Fix to investigate:** shared fix, then re-check its floor loop.

### validate_damage_numbers, validate_invincibility, validate_music, validate_starter_selection, validate_status_moves
- **What fails:** `round_test_helper.gd:85`: still `transition_locked` after the helper's steps. The logs do **not** show the stairs. They fail after combat or a restart (`start_new_run()`) in the middle of the test.
- **Cause (Suspected):** something new keeps the lock on during the floor introduction that the helper does not advance. The helper only fast-forwards the introduction tween and Drapion's demonstration timer. Candidates are the move-learned acknowledgement, the final-floor sequence (`final_floor_sequence` in `main.gd`) or a longer introduction chain.
- **Fix to investigate:** print what holds `player.transition_locked` when the helper gives up (`awaiting_move_ack`, `stairs_prompt`, `final_floor_sequence`, the introduction tween), then teach the helper to complete that step.

### validate_projectile_impact, validate_ramp_projectiles, validate_upper_air_projectiles
- **What fails:** `assert(main.player.use_move(2))` (lines 55, 54 and 55). The logs end with `MOVE LEARNED: Ember`.
- **Cause (Confirmed by log, Suspected in detail):** right after learning Ember the game waits for the acknowledgement, so using the move is refused.
- **Fix to investigate:** acknowledge the learned move before `use_move(2)` (shared helper). Then confirm Ember still lands in slot index 2.

### validate_floor_introduction
- **What fails:** line 61: `assert(main.dungeon == previous and is_equal_approx(intro.background.modulate.a, 0.5))` during a floor change.
- **Cause (Suspected):** the floor change now goes through the stairs prompt and a reworked introduction, so the fade is not at the point the test expects. The test also moves to `DRAPION_FLOOR - 1`; check it against the 6-floor Demo.
- **Fix to investigate:** answer the prompt first, then step through the new introduction and update the fade checkpoints.

### validate_boss
- **What fails:** line 168: `assert(main.victory and not main.game_over and boss.state == Minotaur.State.DEAD)` after defeating the boss.
- **Cause (Suspected):** Drapion is now on Floor 5 and the Demo ends on Floor 6 (Spiritomb), so beating Drapion no longer means victory. Drapion's stats and moves also changed.
- **Fix to investigate:** decide what the test should assert after Drapion: stairs to Floor 6 open, not `victory`. Move the victory check to the Spiritomb fight.

---

## Group 2: stats, moves and messages changed (12 tests)

These tests check exact numbers or messages from the Assignment 5 balance.
**First confirm with the team which new values are intended**, then update the
expected numbers. Each test usually has a small table of expected values near
the top.

### validate_battle_state
- **What fails:** line 19: `assert(second.health.current == 76 and second.remaining_pp == [28, 27] and ...)`.
- **Cause (Confirmed):** Chimchar's HP is now 90 (was 76); PP of its moves may also have changed.
- **Fix to investigate:** read the expected HP and PP from the species and move resources instead of hard-coding 76 and [28, 27].

### validate_pokemon_moves
- **What fails:** line 38: `assert(PokemonDamage.basic_damage(attacker, defender) == BASIC_DAMAGE[index])`.
- **Cause (Confirmed):** starter and Stunky stats changed, so basic-attack damage changed.
- **Fix to investigate:** recompute the `BASIC_DAMAGE` table (and any move-damage tables in the same file) with the new stats.

### validate_projectile_moves
- **What fails:** line 40: `assert(PokemonDamage.move_damage(attacker, stunky, move) == STUNKY_DAMAGE[index])`.
- **Cause (Confirmed):** new Sp. Atk values (e.g. Chimchar 45) change Ember, Bubble and Razor Leaf damage. Line 39 (`attacker.moves.size() == 2`) passed, so the move lists are as expected.
- **Fix to investigate:** recompute `STUNKY_DAMAGE`.

### validate_attack_leap
- **What fails:** line 73: `assert(player.health.current == player_hp - enemy_damage and enemy.attack_leap.active)`.
- **Cause (Suspected):** the expected damage is computed, so the numbers themselves are not the issue. More likely the enemy now uses a different move or attack timing (new moves, flow-map pathfinding), or the leap is no longer active at this point.
- **Fix to investigate:** print the actual HP, the expected damage and `attack_leap.active` at line 73 to see which half fails.

### validate_status_duration
- **What fails:** line 83: `main.dialogue.history[1]` does not exist (only one line was logged after "Chimchar used Scratch.").
- **Cause (Suspected):** the damage message ("Stunky took 36 damage.") is no longer logged right after the move. It may be worded differently, logged later, or the damage changed with the new stats (36 is the old value).
- **Fix to investigate:** print `dialogue.history` at that point; update the expected message and damage number.

### validate_dialogue
- **What fails:** line 16: `assert(dialogue.text.scroll_active == false and dialogue.visible_lines == 3)`.
- **Cause (Suspected):** the dialogue box layout changed (number of visible lines or scrolling), probably with the tutorial or stairs prompt UI.
- **Fix to investigate:** check `CombatDialogue` settings on `main` and update the expected line count if the change was intended.

### validate_encounter_species
- **What fails:** line 91: `history[-2]` out of bounds (fewer than two messages logged); it expected "Feebas used Splash.".
- **Cause (Suspected):** the encounter roster or the enemies' moves changed (Pikachu and Bidoof were added to spawns in fe471ec), or the first message now comes later.
- **Fix to investigate:** print `main.dialogue.history` and the spawned species at that point; update the expected species and messages.

### validate_drapion_moves
- **What fails:** line 44: `assert(SPECIES.attack == 50 and SPECIES.defense == 43 and ...)`.
- **Cause (Confirmed):** Drapion's Attack is now 25 (was 50), and its moves now include Dance as well as X-Scissor.
- **Fix to investigate:** update the expected stats; extend the move-policy checks for Dance if Dance is chosen by the same policy.

### validate_drapion_swing
- **What fails:** line 54: after the Hurt animation, `assert(visual.action == "Charge")`.
- **Cause (Suspected):** Drapion's attack cycle changed with the new move set, so after being hurt it no longer returns to its Charge pose in this situation.
- **Fix to investigate:** check what Drapion's visual returns to after Hurt on `main` and whether that is intended; update the test.

### validate_character_sprites
- **What fails:** line 55: `assert(main.game_over and main.player.health.current == 0 and ...)` after Drapion attacks.
- **Cause (Suspected):** the test set the player up to be knocked out by one Drapion hit; with Drapion's Attack halved (50 -> 25) and Chimchar's HP raised, the player survives.
- **Fix to investigate:** set the player's HP low enough for the hit, or compute the damage instead of relying on a one-hit knockout.

### validate_enemy_defeat
- **What fails:** line 99: `assert(not boss.visible and visual.defeat_completed and main.hud.get_node("Screen/GameOver").visible)`.
- **Cause (Suspected):** like validate_boss: defeating Drapion no longer ends the Demo (Floor 6 follows), so the end screen does not appear.
- **Fix to investigate:** expect the stairs or the next floor after Drapion instead of the end screen; test the end screen with the final boss.

### validate_pokemon_sprites
- **What fails:** line 34: `assert(visual.clips.size() == expected[species].size())`.
- **Cause (Suspected):** sprite profiles now map more animation clips (a259b07 "added and heavily modified moves, sprites").
- **Fix to investigate:** compare `visual.clips` with the test's `expected` table for the species that fails and add the new clips.

---

## Group 3: more enemies per floor (2 tests)

### validate_floors
- **What fails:** line 24: `assert(dungeon.enemy_spawns.size() == 3)`.
- **Cause (Confirmed):** `config/standard_generation.tres` now has `skeleton_limit = 5`.
- **Fix to investigate:** compare against the configured `skeleton_limit` instead of 3. A small room set may still place fewer, so use `<=` if needed.

### validate_repopulation
- **What fails:** line 113: `assert(main.enemies.size() == 3 and main.repopulation.empty_turns == 0)` after a new run.
- **Cause (Confirmed):** same, floors now start with up to 5 enemies.
- **Fix to investigate:** expect the configured count.

---

## Group 4: test setup problems, not game problems (4 tests)

### validate_cave_background, validate_environment_geometry, validate_terraces
- **What fails:** `assert(file != null)` right after `FileAccess.open("res://.godot/quality_diagnostics/<name>.json", FileAccess.WRITE)` (lines 136, 177 and 181).
- **Cause (Confirmed):** the tests write a report into `.godot/quality_diagnostics/`, but nothing creates that folder. It only exists on a machine that created it earlier, so the tests fail on a fresh checkout. The geometry checks before that line all pass.
- **Fix to investigate:** create the folder first, e.g. `DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.godot/quality_diagnostics"))` before opening the file. These are background/terrain tests and can be fixed independently.

### validate_species_editor_save
- **What fails:** line 5: `Assertion failed: This regression must run in editor mode`.
- **Cause (Confirmed):** by design the test only runs inside the editor (`--editor`), and the headless runner starts every `validate_*.gd` without it.
- **Fix to investigate:** skip it in `tests/run_validations.py` (or rename it so the runner's `validate_*.gd` pattern does not pick it up) and document how to run it in `tests/README.md`.

---

## Group 5: single cases (3 tests)

### validate_stairs_visual
- **What fails:** line 20: `assert(sprite.alpha_cut == SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS and not sprite.shaded)`.
- **Cause (Confirmed):** the stairs sprite now uses `alpha_cut = 0` (disabled, was 2 = opaque prepass) and `render_priority = -10`.
- **Fix to investigate:** if the new settings are intended (likely, to fix how the stairs draw against other sprites), update the expected values. Otherwise restore the old ones.

### validate_spiritomb_moves
- **What fails:** line 7: `assert(menu.choices.size() == 3)` right after the start menu is added.
- **Cause (Confirmed):** the menu now opens on the tutorial choice (`show_tutorial_choice()` in `_ready`), so the three starter buttons are not built yet when the test checks.
- **Fix to investigate:** move past the tutorial choice first (pick "no tutorial"), or build the Spiritomb fixture without the menu, as the test's own comment suggests.

### validate_terrain_visibility
- **What fails:** line 48: `assert(helper.stats.blocked == 2 and helper.active.size() == 1)` with a partially blocked set of sprite samples.
- **Cause (Confirmed):** a259b07 raised the wall-fade trigger from more than 25% to more than **40%** of the player sprite blocked, and froze the decision per logical tile. The test's partial sample set was built for 25%.
- **Fix to investigate:** if 40% is the intended threshold (the commit says it fixed long-standing occlusion bugs), rebuild the test's partial case so it blocks just over 40%, and add a just-under-40% case that must not fade.

---

## Not failing, for reference

These used to fail on the merge branch and were fixed in the merge commit:
`validate_out_of_bounds_foliage` (new floor seasons, winter content, `PASS:`
output) and `validate_upper_floor_variation` (bridge plank decks are now
cached). See `AGENTS.md`, "Background and environment".
