shader_type spatial;
render_mode cull_disabled;
// Frozen pond surface for winter floors: clear blue-grey ice with soft frost
// patches. Opaque; `shade` follows the
// terrain's fog shade (OutOfBoundsFoliage.apply_shade).

uniform vec3 ice_color : source_color = vec3(0.36, 0.51, 0.61);
uniform vec3 frost_color : source_color = vec3(0.88, 0.93, 0.97);
// Set from DungeonRenderer's "Frozen ponds" Inspector settings.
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

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_position.xz;
	float frost_center = 1.0 - frost_amount;
	float frost = frost_strength * smoothstep(frost_center - 0.175, frost_center + 0.175, value_noise(p * 1.7) * 0.65 + value_noise(p * 5.3) * 0.35);
	vec3 color = mix(ice_color, frost_color, frost);
	ALBEDO = color * shade;
	ROUGHNESS = mix(0.12, 0.6, frost);
	SPECULAR = 0.6;
	// Flat ice faces the sky from either side of the pond mesh.
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
