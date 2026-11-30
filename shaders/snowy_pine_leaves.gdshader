shader_type spatial;
render_mode cull_disabled;
// Winter pine needles on the models' leaf cards. The pack's leaf texture is not
// in the project, so each card (UV v along the sprig, u across it) draws a
// procedural sprig: a stem with angled needles inside a tapered outline, cut
// out by alpha. Snow rests on upward-facing cards, as on the dead trees.

uniform vec3 needle_color : source_color = vec3(0.17, 0.3, 0.2);
uniform vec3 snow_color : source_color = vec3(0.95, 0.96, 0.98);
uniform vec3 shade : source_color = vec3(1.0);
uniform float snow_amount = 1.0;
uniform float needle_count = 24.0;
// Share of the needle cards carrying snow, in clumps (0 none, 1 all).
uniform float snow_cover = 0.4;
varying vec3 world_position;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float value_noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y);
	float b = mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y);
	return mix(a, b, f.z);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float across = abs(UV.x - 0.5);
	float along = UV.y;
	// Sprig outline: widest near the base, tapering to the tip.
	float half_width = 0.33 * smoothstep(0.0, 0.08, along) * (1.0 - 0.55 * along);
	// Needles slant toward the tip; thin gaps between them.
	float needle = fract(along * needle_count + across * 5.0);
	float needles = step(0.45, needle) * step(across, half_width);
	float stem = step(across, 0.025);
	ALPHA = max(needles, stem);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float noise = value_noise(world_position * 7.0);
	// Clumps of snow on upward-facing sprigs; the rest of the tree stays green.
	float clumps = value_noise(world_position * 2.2 + 3.1);
	float cover_edge = 1.0 - snow_cover;
	float snow = snow_amount * smoothstep(0.55, 0.85, world_normal.y) * smoothstep(cover_edge - 0.08, cover_edge + 0.08, clumps * 0.8 + noise * 0.2);
	// Needle tips are lighter, the stem darker.
	vec3 green = needle_color * mix(0.8, 1.15, across / max(half_width, 0.001));
	ALBEDO = mix(green, snow_color * mix(0.92, 1.0, noise), snow) * shade;
	ROUGHNESS = 0.9;
}
