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
// Currents: a dense, low-contrast network of small curly strokes over the
// whole sea (as in Stardew Valley's water), slowly churning. The strokes are
// the edges of small cells whose shape is bent by a moving swirl.
uniform float current_spacing = 0.21; // swirl size in world units (tiles)
uniform float current_speed = 0.35;
uniform float current_strength = 0.55;
varying vec3 wp;

float ground(vec2 xz) {
	vec2 uv = (xz - height_origin) / height_size;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return sea_level - 3.0;
	return texture(height_tex, uv).r;
}

vec2 hash2(vec2 p) {
	return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453);
}

// Distance from p to the nearest edge between cells (0 on an edge), with the
// cell points slowly circling so the pattern churns in place.
float cell_edge(vec2 p, float t) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 cell = vec2(float(x), float(y));
		vec2 h = hash2(i + cell);
		vec2 point = cell + 0.5 + 0.38 * sin(t + 6.2832 * h);
		float d = length(point - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return d2 - d1;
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
	// Currents: contour lines of a smooth swirling field (layered, warped sine
	// waves) give curly, looping strokes of even width; a second slow field
	// breaks them into separate squiggles.
	vec2 p = wp.xz / current_spacing;
	float t = TIME * current_speed;
	vec2 q = p + 0.55 * vec2(sin(p.y * 0.73 + t), cos(p.x * 0.67 - t * 0.8));
	float field = sin(q.x * 1.1 + sin(q.y * 0.9 + t * 0.6) * 1.6)
		+ sin(q.y * 1.2 + sin(q.x * 0.8 - t * 0.5) * 1.6)
		+ 0.5 * sin((q.x + q.y) * 1.7 + t * 0.4);
	float v = field * 1.15;
	float stroke = 1.0 - step(0.09, abs(fract(v + 0.5) - 0.5));
	stroke *= step(-0.2, sin(q.x * 0.47 + q.y * 0.61 + 1.3) + sin(q.y * 0.39 - q.x * 0.31));
	color = mix(color, min(color * 1.22 + 0.03, vec3(1.0)), stroke * current_strength);
	color = mix(color, foam_color, clamp(edge + second, 0.0, 1.0));
	ALBEDO = color * mix(shade, vec3(1.0), 0.55);
	ROUGHNESS = 0.3;
	SPECULAR = 0.35;
}
