shader_type canvas_item;
// Wind gusts over beach floors (screen overlay, like the winter snowfall): now
// and then a few thin white curly wind strokes drift across the scene, are
// drawn on from the tail, curl at the head, then wipe away and fade. Each stroke
// is a gently wavy line ending in an inward spiral, with one or two shorter
// lines alongside, as in hand-drawn wind doodles. Sizes are in "1080p pixels";
// `scroll` (from Snowfall) anchors them to the world.
#include "res://shaders/beach_wind.gdshaderinc"

uniform float frequency = 1.0;
uniform float strength = 1.0;
uniform vec2 scroll = vec2(0.0);
const vec2 CELL = vec2(1150.0, 720.0);
const float HALF_WIDTH = 2.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Distance to a wavy line from x0 to x1 (gust space: +x toward the head).
float line_distance(vec2 g, float x0, float x1, float y0, float amp, float len) {
	float x = clamp(g.x, x0, x1);
	float y = y0 + amp * sin(3.14159 * x / len);
	return length(vec2(g.x - x, g.y - y));
}

// Distance to the spiral curl that starts at the head (0, 0) and winds inward
// above it; `turns` of a turn, shrinking to `inner` of its radius.
float curl_distance(vec2 g, float r, float turns, float inner) {
	vec2 c = vec2(0.0, -r);
	vec2 d = g - c;
	float rho = length(d);
	float a = mod(1.5708 - atan(d.y, d.x), 6.2832);
	float span = 6.2832 * turns;
	float best = 1e4;
	for (int k = 0; k < 2; k++) {
		float along = a + 6.2832 * float(k);
		if (along > span) break;
		best = min(best, abs(rho - r * (1.0 - (1.0 - inner) * along / span)));
	}
	return best;
}

void fragment() {
	vec2 pixel = FRAGCOORD.xy * 1080.0 * SCREEN_PIXEL_SIZE.y - scroll;
	vec2 cell = floor(pixel / CELL);
	vec2 local = pixel - cell * CELL;
	float ink = 0.0;
	float rim = 0.0;
	for (int ch = 0; ch < 2; ch++) {
		vec2 gust = wind_gust(TIME, frequency, float(ch));
		float env = wind_envelope(gust.y);
		if (env <= 0.0) continue;
		vec2 id = cell * 7.0 + vec2(gust.x * 13.0, float(ch) * 29.0);
		if (hash(id) < 0.45) continue; // many gusts skip a stretch of sky
		float side = hash(id + 1.7) < 0.5 ? -1.0 : 1.0;
		float len = mix(330.0, 470.0, hash(id + 2.3));
		float r = mix(25.0, 38.0, hash(id + 3.1));
		float amp = mix(-15.0, 15.0, hash(id + 4.9));
		float drift = 170.0;
		// Head position in the cell, leaving room for the tail, curl and drift.
		vec2 head = vec2(mix(len + 40.0, CELL.x - r - drift - 40.0, hash(id + 5.3)), mix(90.0, CELL.y - 70.0, hash(id + 6.7)));
		vec2 g = local - head;
		g.x = g.x * side - drift * gust.y;
		// Drawn on from the tail, then wiped away from the tail.
		float shown_to = -len + (len + 1.0) * smoothstep(0.0, 0.4, gust.y);
		float shown_from = -len + len * smoothstep(0.55, 0.95, gust.y);
		float d = 1e4;
		if (g.x < shown_to && g.x > shown_from) {
			d = min(d, line_distance(g, -len, 0.0, 0.0, amp, len));
			d = min(d, line_distance(g, -0.62 * len, -0.12 * len, 17.0, amp * 0.6, len));
			if (hash(id + 8.1) < 0.6) d = min(d, line_distance(g, -0.48 * len, -0.22 * len, -17.0, amp * 0.6, len));
		}
		if (shown_to >= 0.0) d = min(d, curl_distance(g, r, mix(1.25, 1.7, hash(id + 9.9)), 0.28));
		ink = max(ink, env * (1.0 - smoothstep(HALF_WIDTH - 0.6, HALF_WIDTH + 0.6, d)));
		// A faint blue-grey edge keeps the white strokes readable on pale sand.
		rim = max(rim, env * (1.0 - smoothstep(HALF_WIDTH + 0.8, HALF_WIDTH + 2.0, d)));
	}
	float a = clamp(strength, 0.0, 1.0);
	vec4 edge = vec4(0.35, 0.45, 0.6, rim * 0.28 * a);
	COLOR = mix(edge, vec4(1.0, 1.0, 1.0, 0.9 * a), ink);
}
