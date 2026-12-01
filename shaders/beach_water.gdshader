shader_type spatial;
render_mode cull_disabled;
// Sea around a beach floor: hard colour bands by depth (shallow turquoise to
// deep blue), and a waterline that slides up the sand and back (swash) with a
// foam edge. Depth comes from the out-of-bounds terrain's height grid. The sea
// level, swash amount and period must match the terrain shader's wet sand.

uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform vec2 height_origin;
uniform vec2 height_size;
uniform sampler2D macro_noise : filter_linear_mipmap, repeat_enable;
uniform float sea_level = 0.0;
uniform float swash_amp = 0.12;
uniform float swash_period = 3.5;
uniform vec3 shallow : source_color = vec3(0.5, 0.82, 0.8);
uniform vec3 teal : source_color = vec3(0.26, 0.64, 0.74);
uniform vec3 blue : source_color = vec3(0.16, 0.47, 0.7);
uniform vec3 deep : source_color = vec3(0.11, 0.34, 0.58);
uniform vec3 foam_color : source_color = vec3(0.95, 0.98, 1.0);
uniform vec3 band_depths = vec3(0.16, 0.5, 1.05);
uniform vec3 shade : source_color = vec3(1.0);
// Currents: thin, lighter wavy strokes in two crossing diagonal sets (as in
// Stardew Valley's water), drifting slowly. Spacing in world units.
uniform float current_spacing = 0.55;
uniform float current_speed = 0.08;
uniform float current_strength = 0.16;
varying vec3 wp;

float ground(vec2 xz) {
	vec2 uv = (xz - height_origin) / height_size;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return sea_level - 3.0;
	return texture(height_tex, uv).r;
}

// Seabed height averaged over about a tile, so the colour bands follow the
// broad shape of the shore instead of every small bump.
float smooth_ground(vec2 xz) {
	float r = 0.6;
	return (ground(xz) * 2.0 + ground(xz + vec2(r, 0.0)) + ground(xz - vec2(r, 0.0)) + ground(xz + vec2(0.0, r)) + ground(xz - vec2(0.0, r))
		+ ground(xz + vec2(r, r) * 0.7) + ground(xz - vec2(r, r) * 0.7) + ground(xz + vec2(r, -r) * 0.7) + ground(xz - vec2(r, -r) * 0.7)) / 10.0;
}

// Shared with the terrain shader: 0 (out) .. 1 (in), out of step along the coast.
float swash(vec2 xz, float lag) {
	float phase = texture(macro_noise, xz * 0.035).r * 6.2832;
	return 0.5 + 0.5 * sin(TIME * 6.2832 / swash_period + phase - lag);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float g = ground(wp.xz);
	float s = swash(wp.xz, 0.0);
	float depth = sea_level + swash_amp * s - g;
	if (depth < 0.0) discard;
	// Bands use the resting sea level over the smoothed seabed, with a gentle,
	// broad wobble so their edges curve without wiggling.
	float wobble = (texture(macro_noise, wp.xz * 0.05).g - 0.5) * 0.06;
	float d = sea_level - smooth_ground(wp.xz) + wobble;
	vec3 color = d < band_depths.x ? shallow : (d < band_depths.y ? teal : (d < band_depths.z ? blue : deep));
	// Foam: a bright leading edge on the sand, and a fainter line just behind it.
	float edge = 1.0 - step(0.025 + 0.02 * s, depth);
	float second = step(abs(depth - (0.09 + 0.05 * swash(wp.xz, 0.9))), 0.008) * 0.45;
	// Currents: two sets of wavy diagonal strokes drifting with the water. Each
	// stroke is a thin crisp line along one diagonal, bent by a sine along it.
	vec2 p = wp.xz / current_spacing;
	vec2 a = vec2(p.x + p.y, p.x - p.y) * 0.7071;
	float drift = TIME * current_speed / current_spacing;
	float wave1 = a.x + 0.22 * sin(a.y * 2.1 + drift * 1.3) + drift;
	float wave2 = a.y + 0.22 * sin(a.x * 2.1 - drift * 1.1) - drift * 0.7;
	// Short dashes rather than endless lines: a slow mask breaks each stroke up.
	float dash1 = step(0.45, fract(a.y * 0.35 + floor(wave1) * 0.37));
	float dash2 = step(0.45, fract(a.x * 0.35 + floor(wave2) * 0.53));
	float lines = max(step(0.93, fract(wave1)) * dash1, step(0.93, fract(wave2)) * dash2);
	color = mix(color, min(color * 1.35 + 0.05, vec3(1.0)), lines * current_strength / 0.16 * 0.5);
	color = mix(color, foam_color, clamp(edge + second, 0.0, 1.0));
	ALBEDO = color * mix(shade, vec3(1.0), 0.55);
	ROUGHNESS = 0.3;
	SPECULAR = 0.35;
}
