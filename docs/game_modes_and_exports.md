# Game modes and exports

Current source reference, reviewed 2026-12-02. See [CURRENT_STATE](CURRENT_STATE.md) for the accepted baseline.

## Entry points

| Entry | Purpose |
| --- | --- |
| `scenes/ui/demo_start.tscn` | Default F5/project startup; tutorial and starter selection, then Demo |
| `scenes/main/demo_main.tscn` | Six-floor Demo; direct execution redirects through the starter menu |
| `scenes/main/main.tscn` | Shared gameplay scene, Infinite mode by default |
| `scenes/main/limit_testing_main.tscn` | Configured benchmark mode |
| `scenes/main/no_enemies_spawn.tscn` | Developer Demo variant without regular enemies/respawns |
| `scenes/main/winter_floor_test.tscn` | Developer variant starting on floor 3 |
| `scenes/main/T-junction.tscn` | Developer bridge-junction starting fixture |

Demo floors 1-4 are procedural exploration, floor 5 is Drapion's authored diamond arena, and floor 6 is the authored approach/diamond/four-enemy encounter followed by Spiritomb's 9x9 square arena. `GameModeConfig.DEMO_FINAL_FLOOR` is 6 and `DRAPION_FLOOR` is 5. Infinite/Limit Testing do not inherit the Demo floor cap. R and direct-scene startup retain the existing mode/configuration/selection behavior.

Old Minotaur boss descriptions referred to placeholder art/mechanics; the current Drapion implementation still uses `Minotaur` as its class name. It is live gameplay code.

## Configuration

`config/standard_generation.tres` controls ordinary generation. Limit Testing uses its separate `DungeonGenerationConfig`; do not tune it by changing normal Demo settings. Explicit elevation fixtures and legacy three-level generation remain supported and tested. Layout retry/fallback, validation bounds, enemy caps and invincibility settings retain their current resource/script behavior.

## Export settings

`project.godot` defaults to the Demo starter menu. Its `demo_build` feature override also uses that menu; `limit_testing_build` selects the Limit Testing entry. Do not put both features in one export. Infinite can be run directly in-editor; the current default export is not Infinite. Inspect `export_presets.cfg` for the actual included paths/features/output before exporting.

Use Godot 4.4.1 export templates matching the target engine. Preserve Pokemon `AnimData.xml` files and runtime source dependencies; presets include sprite XML explicitly. Desktop Forward+ is the reference renderer. Web needs a compatible renderer/platform setup and separate verification; the checked-in Web/desktop presets and older `docs/index.*` outputs have not been rebuilt or certified by the cleanup audit. Do not silently change desktop rendering to make Web work.

No exports or generated site artifacts were regenerated during documentation cleanup.
