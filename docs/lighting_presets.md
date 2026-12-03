# Current lighting presets

Reviewed 2026-12-02 against `scripts/core/dungeon_lighting.gd`, scene overrides and `config/lighting/`. Existing lighting values and behavior are unchanged by cleanup. Historical tables are preserved in [AGENTS_CHECKPOINT_ARCHIVE](AGENTS_CHECKPOINT_ARCHIVE.md).

## Ownership and selection

`DungeonLighting` captures the original directional light, WorldEnvironment and camera attributes. Applying a preset first restores that captured baseline and uses a private duplicated environment, preserving resource and instance ownership. Presets do not change gameplay, camera placement, meshes or logical visibility. F4 cycles A -> B -> C -> D in development builds when `debug_switch_enabled` is true.

| Selection | Resource / behavior |
| --- | --- |
| A | Captured scene baseline; `config/lighting/baseline.tres` |
| B | `config/lighting/natural_sunlight.tres` |
| C | `config/lighting/atmospheric.tres` |
| D | `config/lighting/spring_hd2d.tres`, with seasonal/mood stand-ins |
| D on floor 1 | `config/lighting/morning_hd2d.tres` |
| D on floor 2 | `config/lighting/golden_hd2d.tres` |
| D on winter floors | `config/lighting/winter_hd2d.tres` |

The shared Main/Limit Testing scene uses the captured baseline by default; the Demo overrides selection to D. Main calls `set_floor_mood(mood, winter)` after floor rendering. Numeric sun, ambient, shadow, glow, adjustment, far-blur and fog settings live in these resources; do not copy older tables back over them. Spiritomb's `SpiritombRoomStyle` temporarily supplies its own purple-lit camera environment and suppresses the normal sun/shafts, then restores ownership on teardown.

## Atmospheric effects

Spring/winter depth fog remains disabled in the accepted resources. `ScreenFog` supplies drifting horizontal cloud patches, separate from logical fog-of-war and scene lighting. `SunlightAtmosphere` supplies room mesh shafts with upward ends beyond the gameplay view. The obsolete volumetric shaft comparison/environment clone has been removed; the lighting preset controller retains its normal reversible environments and debug selections because they are live features.

See [sunlight_atmosphere](sunlight_atmosphere.md) and [CURRENT_STATE](CURRENT_STATE.md) for cloud phase multipliers, room ownership and focused checks. Never treat past timing tables as sustained 60 FPS certification.
