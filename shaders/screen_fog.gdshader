shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec3 mist_color : source_color = vec3(0.65, 0.70, 0.73);
uniform float opacity = 0.102;
uniform float seasonal_opacity_scale = 1.0;
// Nonnegative values freeze cloud motion for focused rendering checks.
uniform float preview_time = -1.0;

float cloud_hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float cloud_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(cloud_hash(cell), cloud_hash(cell + vec2(1.0, 0.0)), f.x),
		mix(cloud_hash(cell + vec2(0.0, 1.0)), cloud_hash(cell + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec3 scene = textureLod(scene_color, SCREEN_UV, 0.0).rgb;
	float brightness = dot(scene, vec3(0.2126, 0.7152, 0.0722));
	// Broad, smoothly edged patches translate together across the view. There
	// is no uniform haze beneath them, fine grain, depth or tile sampling.
	float cloud_time = preview_time < 0.0 ? TIME : preview_time;
	vec2 p = SCREEN_UV / SCREEN_PIXEL_SIZE * SCREEN_PIXEL_SIZE.y;
	// Stretch patches across the view and advect only from left to right.
	p = (p - vec2(0.0625, 0.0) * cloud_time) * vec2(1.5, 4.5);
	float shape = cloud_noise(p + vec2(11.3, 7.1)) * 0.75
		+ cloud_noise(p * 1.9 + vec2(3.7, 19.2)) * 0.25;
	float cloud = smoothstep(0.38, 0.72, shape);
	float strength = mix(1.8, 0.06, smoothstep(0.15, 0.80, brightness));
	// Half the preceding 1.5 strength, even at the densest cloud centre.
	COLOR = vec4(mist_color, clamp(opacity * seasonal_opacity_scale * strength * 0.75 * cloud, 0.0, 1.0));
}
