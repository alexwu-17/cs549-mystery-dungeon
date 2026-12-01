shader_type canvas_item;
// Summer floor particles over the screen, world-anchored like the snowfall:
// mode 0 = pollen (small soft cream specks drifting slowly sideways and up,
// bobbing), mode 1 = fireflies (warm yellow-green dots with a soft glow that
// wander in small loops and slowly blink on and off). One flake per grid cell
// at most, kept inside its cell. Sizes in "1080p pixels".

uniform int mode = 0;
uniform float density = 1.0;
uniform float opacity = 0.85;
uniform vec2 scroll = vec2(0.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Returns (core, glow) for one layer of cells.
vec2 layer(vec2 pixel, float cell, float share, vec2 drift, float r_min, float r_max, float salt) {
	vec2 moved = pixel - TIME * drift;
	vec2 id = floor(moved / cell);
	vec2 local = moved - id * cell;
	float pick = hash(id + salt);
	if (pick > share * density) return vec2(0.0);
	float r = mix(r_min, r_max, hash(id + salt + 3.7));
	float glow_r = mode == 1 ? r * 4.0 : r;
	float room = max(cell * 0.5 - glow_r - 2.0, 0.0);
	vec2 centre = vec2(cell * 0.5) + (vec2(hash(id + salt + 1.3), hash(id + salt + 2.9)) - 0.5) * room;
	float speed = mix(0.4, 0.9, hash(id + salt + 5.1));
	float phase = pick * 40.0;
	centre += vec2(sin(TIME * speed + phase), cos(TIME * speed * 1.3 + phase * 0.7)) * min(room * 0.45, mode == 1 ? 26.0 : 10.0);
	float d = length(local - centre);
	float core = 1.0 - smoothstep(r * 0.5, r, d);
	float glow = mode == 1 ? (1.0 - smoothstep(r, glow_r, d)) * 0.35 : 0.0;
	if (mode == 1) {
		// Slow blink: mostly lit, dimming out now and then.
		float blink = smoothstep(-0.2, 0.6, sin(TIME * mix(0.6, 1.4, hash(id + salt + 7.3)) + phase));
		core *= blink;
		glow *= blink;
	}
	return vec2(core, glow);
}

void fragment() {
	vec2 pixel = FRAGCOORD.xy * 1080.0 * SCREEN_PIXEL_SIZE.y - scroll;
	vec2 a;
	vec2 b;
	vec3 tint;
	if (mode == 1) {
		a = layer(pixel, 170.0, 0.16, vec2(6.0, -3.0), 2.6, 3.6, 11.0);
		b = layer(pixel, 230.0, 0.14, vec2(-5.0, -4.0), 3.2, 4.4, 23.0);
		tint = vec3(1.0, 0.93, 0.5);
	} else {
		a = layer(pixel, 120.0, 0.09, vec2(18.0, -7.0), 1.6, 2.6, 11.0);
		b = layer(pixel, 170.0, 0.08, vec2(24.0, -10.0), 2.2, 3.4, 23.0);
		tint = vec3(1.0, 0.97, 0.84);
	}
	vec2 m = max(a, b);
	float alpha = max(m.x, m.y) * opacity;
	vec3 color = mix(tint * 0.95, vec3(1.0, 1.0, 0.92), m.x);
	COLOR = vec4(color, alpha);
}
