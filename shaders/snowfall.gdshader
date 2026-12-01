shader_type canvas_item;
// Light screen-space snowfall for winter floors (Snowfall): three depth layers
// of small, soft, round flakes in varied sizes that drift down with a gentle
// sway. Each layer is a grid of cells; a share of cells (`density`) holds one
// flake that stays inside its cell, so no flake is ever cut off. Flakes have a
// pale blue-grey edge and a faint shadow so they still read over white snow.
// Sizes are in "1080p pixels", so every resolution shows the same snow.
// The flakes are anchored to the world: as the camera follows the player, the
// snow scrolls with the scene instead of staying fixed to the screen.

uniform float density = 1.0;     // multiplies how many cells hold a flake
uniform float speed = 2.0;       // multiplies fall speed
uniform float size = 1.0;        // multiplies flake radius
uniform float opacity = 0.8;
uniform vec4 flake_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.78, 0.84, 0.93, 1.0);
uniform float shadow_strength = 0.28;
// How far the scene has scrolled on screen (1080p pixels), from Snowfall: the
// snow scrolls with the world, near layers a little more than far ones.
uniform vec2 scroll = vec2(0.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// One layer: returns (coverage, inner) at this pixel. Cell size and fall speed
// in pixels, base flake share, radius range.
vec2 flakes(vec2 pixel, float cell, float fall, float share, float r_min, float r_max, float salt) {
	vec2 moved = pixel - vec2(0.0, TIME * fall * speed);
	vec2 id = floor(moved / cell);
	vec2 local = moved - id * cell;
	float pick = hash(id + salt);
	if (pick > share * density) return vec2(0.0);
	float r = mix(r_min, r_max, hash(id + salt + 3.7)) * size;
	// Flake centre plus a slow side-to-side sway, kept inside the cell.
	float room = max(cell * 0.5 - r - 2.0, 0.0);
	vec2 centre = vec2(cell * 0.5) + (vec2(hash(id + salt + 1.3), hash(id + salt + 2.9)) - 0.5) * room;
	centre.x += sin(TIME * mix(0.5, 1.1, hash(id + salt + 5.1)) + pick * 40.0) * min(room * 0.45, 16.0);
	float d = length(local - centre);
	// Soft powdery disc; `inner` is 1 in the middle and 0 at the rim.
	return vec2(1.0 - smoothstep(r * 0.55, r, d), 1.0 - smoothstep(0.0, r * 0.8, d));
}

vec2 snow(vec2 pixel) {
	vec2 a = flakes(pixel - scroll * 0.85, 80.0, 28.0, 0.06, 3.2, 5.0, 11.0) * vec2(0.75, 1.0);
	vec2 b = flakes(pixel - scroll, 112.0, 44.0, 0.1, 4.6, 7.4, 23.0) * vec2(0.9, 1.0);
	vec2 c = flakes(pixel - scroll * 1.2, 160.0, 64.0, 0.14, 6.6, 11.0, 37.0);
	vec2 best = a.x > b.x ? a : b;
	return best.x > c.x ? best : c;
}

void fragment() {
	vec2 pixel = FRAGCOORD.xy * 1080.0 * SCREEN_PIXEL_SIZE.y;
	vec2 flake = snow(pixel);
	// Faint shadow just below-right of each flake.
	float shadow = snow(pixel - vec2(1.5, 2.5)).x * shadow_strength * (1.0 - flake.x);
	vec3 color = mix(edge_color.rgb, flake_color.rgb, flake.y);
	float alpha = flake.x * opacity;
	COLOR = vec4(mix(vec3(0.25, 0.3, 0.4), color, alpha / max(alpha + shadow, 0.001)), max(alpha, shadow));
}
