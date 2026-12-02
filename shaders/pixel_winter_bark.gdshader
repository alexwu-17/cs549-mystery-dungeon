shader_type spatial;
#include "res://shaders/pixel_asset_detail.gdshaderinc"
uniform vec3 pixel_bark_base = vec3(0.05415,0.04728,0.05288);
// Existing winter snow coverage over reusable pixel bark plates.
uniform vec3 snow_color : source_color = vec3(0.95, 0.96, 0.98);
uniform vec3 shade : source_color = vec3(1.0);
uniform float snow_amount = 1.0;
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
	vec3 world_normal = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float noise = value_noise(world_position * 9.0) * 0.6 + value_noise(world_position * 23.0) * 0.4;
	// Snow settles from about 30 degrees off vertical; the noise feathers the edge.
	float snow = snow_amount * smoothstep(0.15, 0.55, world_normal.y + (noise - 0.5) * 0.45);
	vec3 base = pixel_bark_base * pixel_asset_detail(world_position,world_normal,vec3(1.0,0.0,0.0));

	ALBEDO = mix(base, snow_color * mix(0.93, 1.0, noise), snow) * shade;
	ROUGHNESS = mix(0.92, 0.8, snow);
	SPECULAR = mix(0.3, 0.2, snow);
}
