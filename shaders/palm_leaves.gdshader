shader_type spatial;
render_mode cull_disabled;
// Palm leaves on beach floors: the leaf texture (alpha cut-out) with a small
// sway while a wind gust blows (timing shared with wind_gusts). `shade`
// follows the terrain's fog shade.
#include "res://shaders/beach_wind.gdshaderinc"

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 shade : source_color = vec3(1.0);
uniform float wind_frequency = 1.0;
uniform float wind_strength = 1.0;
uniform vec3 wind_dir = vec3(1.0, 0.0, 0.3);

void vertex() {
	float gust = wind_strength * wind_now(TIME, wind_frequency);
	if (gust > 0.0) {
		vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
		float bend = clamp(VERTEX.y / 5.0, 0.0, 1.0);
		float flutter = sin(TIME * 7.0 + origin.x * 1.7 + origin.z * 1.3 + VERTEX.x * 2.0);
		// World-space push (the same way for every palm), in model units.
		vec3 push = normalize(wind_dir) * gust * bend * (0.3 + 0.08 * flutter);
		VERTEX += mat3(inverse(MODEL_MATRIX)) * push * length(MODEL_MATRIX[0].xyz);
		VERTEX.y += gust * bend * 0.05 * flutter;
	}
}

void fragment() {
	vec4 c = texture(albedo_tex, UV);
	ALBEDO = c.rgb * shade;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.9;
}
