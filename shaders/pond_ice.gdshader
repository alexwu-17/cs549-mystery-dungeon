shader_type spatial;
render_mode cull_disabled;
// Frozen pond surface for winter floors: clear blue-grey ice with soft frost
// patches and thin white cracks along cell edges. Opaque; `shade` follows the
// terrain's fog shade (OutOfBoundsFoliage.apply_shade).

uniform vec3 ice_color : source_color = vec3(0.36, 0.51, 0.61);
uniform vec3 frost_color : source_color = vec3(0.88, 0.93, 0.97);
uniform vec3 crack_color : source_color = vec3(0.96, 0.98, 1.0);
// Set from DungeonRenderer's "Frozen ponds" Inspector settings.
uniform float crack_scale = 1.4;        // higher: smaller ice plates, more cracks
uniform float crack_width = 0.02;       // line thickness
uniform float crack_amount = 0.45;      // 0 no cracks .. 1 every plate edge
uniform float crack_patch_scale = 0.9;  // lower: larger cracked/uncracked areas
uniform float crack_strength = 0.75;    // how strongly cracks show their color
uniform float frost_amount = 0.33;      // 0 clear ice .. 1 frost everywhere
uniform float frost_strength = 0.7;     // how white the frost gets
uniform vec3 shade : source_color = vec3(1.0);
varying vec3 world_position;

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + vec2(1, 0)).x, f.x), mix(hash2(i + vec2(0, 1)).x, hash2(i + vec2(1, 1)).x, f.x), f.y);
}

// Distance to the nearest edge between Voronoi cells (crack lines).
float crack_distance(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 nearest_offset = vec2(0.0);
	vec2 nearest = vec2(0.0);
	float best = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 cell = vec2(float(x), float(y));
		vec2 r = cell + hash2(i + cell) - f;
		float d = dot(r, r);
		if (d < best) { best = d; nearest = r; nearest_offset = cell; }
	}
	float edge = 8.0;
	for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++) {
		vec2 cell = nearest_offset + vec2(float(x), float(y));
		vec2 r = cell + hash2(i + cell) - f;
		if (dot(nearest - r, nearest - r) > 0.0001) edge = min(edge, dot(0.5 * (nearest + r), normalize(r - nearest)));
	}
	return edge;
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	float frost_center = 1.0 - frost_amount;
	float frost = frost_strength * smoothstep(frost_center - 0.175, frost_center + 0.175, value_noise(p * 1.7) * 0.65 + value_noise(p * 5.3) * 0.35);
	// Thin cracks on larger cells, shown only where a noise mask allows, so
	// they break off instead of tiling the whole surface.
	float crack_center = 1.0 - crack_amount;
	float crack = (1.0 - smoothstep(0.0, crack_width, crack_distance(p * crack_scale))) * smoothstep(crack_center - 0.15, crack_center + 0.15, value_noise(p * crack_patch_scale + 7.3));
	vec3 color = mix(ice_color, frost_color, frost);
	color = mix(color, crack_color, crack * crack_strength);
	ALBEDO = color * shade;
	ROUGHNESS = mix(0.12, 0.6, max(frost, crack));
	SPECULAR = 0.6;
	// Flat ice faces the sky from either side of the pond mesh.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
