shader_type spatial;
render_mode cull_disabled;
// Winter pine needles on the models' leaf cards: the pack's sprig texture
// (Leaf_Pine_C.png, cut out by its alpha) with clumps of snow resting on
// upward-facing sprigs, as on the dead trees.

uniform sampler2D leaf_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 snow_color : source_color = vec3(0.95, 0.96, 0.98);
uniform vec3 shade : source_color = vec3(1.0);
uniform float snow_amount = 1.0;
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
	vec4 leaf = texture(leaf_texture, UV);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float noise = value_noise(world_position * 7.0);
	// Clumps of snow on upward-facing sprigs; the rest of the tree stays green.
	float clumps = value_noise(world_position * 2.2 + 3.1);
	float cover_edge = 1.0 - snow_cover;
	float snow = snow_amount * smoothstep(0.55, 0.85, world_normal.y) * smoothstep(cover_edge - 0.08, cover_edge + 0.08, clumps * 0.8 + noise * 0.2);
	// Slight per-area shade variation so the cards do not read as one flat green.
	vec3 green = leaf.rgb * mix(0.85, 1.12, noise);
	ALBEDO = mix(green, snow_color * mix(0.92, 1.0, noise), snow) * shade;
	ROUGHNESS = 0.9;
}
