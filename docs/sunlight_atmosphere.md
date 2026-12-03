# Sunlight and atmospheric clouds

Current source reference, reviewed 2026-12-02. Historical prototype measurements in the handoff/archive do not describe the current shader or certify frame rates.

## Room sunlight

`SunlightAtmosphere` owns one reused mesh/material for a primary shaft and up to two deterministic supporting shafts. Room/preset/floor changes rebuild cached placements; ordinary movement does not move the anchors. Source direction follows the current directional sun. Receiver/width selection and conservative visual-bound overhang rejection remain unchanged. Leaving the room hides the shaft. Spiritomb uses the off state for its custom lighting; normal presentation uses the mesh state.

Each shaft has two crossed ribbons with its existing lower taper and a constant-width upward continuation. Upper endpoints extend beyond a sphere containing the camera's far-plane corners plus full map span and margins. The shader fades only near the floor, so a player anywhere inside the room cannot inspect an upper origin/cutoff. All primary/supporting ribbons share one mesh surface/material: no extra lights, collision or per-shaft draw calls.

Default mesh intensity is 1.156; mesh opacity is 0.16 with the existing room-coverage adjustment. Gameplay fog/discovery does not change because of an airborne glow. Floor 6 room shafts remain disabled; corridor torches remain separate and active.

The unused volumetric comparison, FogVolume/material/shader, duplicated WorldEnvironment control and discovery-mask upload path have been removed. They were exercised by comparison tools/tests, never selected by shipped scenes. Off/mesh states remain because they are actively used by Spiritomb's room style and relevant captures.

## Screen fog

`ScreenFog` is a CanvasLayer 0 ColorRect beneath the HUD/loading overlays. `shaders/screen_fog.gdshader` uses one nearest-filtered scene-colour lookup and two broad smooth noise scales. Patches are stretched horizontally, contain clear gaps and drift strictly left-to-right at 0.0625 screen heights/second. They are more opaque over dark pixels and faint over bright pixels. No uniform haze, fine grain, blur, terrain-height fields, depth reads or discovery masks are used.

`SunlightAtmosphere.atmospheric_fog_enabled` toggles the overlay live. Base opacity is 0.102 with the shared 0.75 strength factor and cloud/luminance shaping. Winter floors 3?4 set `seasonal_opacity_scale` to 1.3; other floors reset it to 1.0. FinalFloorSequence separately overrides base opacity during floor 6: corridor 3? forest, sealed room 7.8?, four-enemy battle 0?, Spiritomb 3.9?. Teardown restores the captured base. See [CURRENT_STATE](CURRENT_STATE.md) for the phase table.

## Focused verification

- `tests/validate_sunlight_atmosphere.gd`: placement/cache stability, every-room-tile upper-end range, room exit concealment, overhang rejection, unchanged gameplay/RNG and lighting/floor lifecycle. Normal fixtures disable animated loading.
- `tests/validate_screen_fog.gd` with normal rendering: clear patches, reduced bright-area contribution, drift/frozen time, snow opacity ratio, HUD isolation, live opacity and exact on/off restoration.
- `tests/validate_final_encounter.gd` and `tests/validate_spiritomb_reveal.gd`: phase opacity alongside encounter cancellation/combat/reveal contracts.
- `tests/validate_arena_material_scope.gd`: floor-specific material and boss-room beam scopes.

One screen copy/canvas draw is used for fog. Beam ribbons share their existing draw; upward extension adds four triangles per shaft. The cleanup removes unused mask baking/uploads and hidden comparison nodes, but no fresh GPU or sustained 60 FPS result is claimed.
