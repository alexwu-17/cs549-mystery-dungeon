shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/pixel_asset_detail.gdshaderinc"
uniform sampler2D macro_noise : filter_linear_mipmap, repeat_enable;
uniform vec3 fog_shade : source_color = vec3(1.0);
uniform float snow_amount = 0.0;
uniform vec3 snow_color : source_color = vec3(0.95,0.96,0.98);
uniform vec3 rock_warm : source_color = vec3(0.50,0.47,0.43);
uniform vec3 rock_cool : source_color = vec3(0.46,0.47,0.48);
uniform vec3 rock_rust : source_color = vec3(0.47,0.37,0.29);
uniform float macro_scale = 0.045;
uniform float height_low = -1.9;
uniform float height_high = 0.6;
varying vec3 world_position;
varying vec3 world_normal;
varying vec4 instance_tint;
void vertex() {
 world_position = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
 world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
 instance_tint = COLOR;
}
void fragment() {
 vec2 macro = texture(macro_noise,world_position.xz*macro_scale).rg;
 vec2 fine = texture(macro_noise,world_position.zx*macro_scale*4.3+0.37).rg;
 float steep = 1.0-smoothstep(0.45,0.85,world_normal.y);
 vec3 color = mix(rock_cool,rock_warm,smoothstep(0.3,0.7,macro.x));
 color = mix(color,rock_rust,smoothstep(0.62,0.85,fine.x)*steep*0.55);
 float elevation = smoothstep(height_low,height_high,world_position.y);
 color *= mix(0.68,1.08,elevation);
 color *= pixel_asset_detail(world_position,world_normal,vec3(1.0,0.0,0.0));
 float snow = snow_amount*smoothstep(0.42,0.72,world_normal.y+(fine.x-0.5)*0.25+(macro.y-0.5)*0.15);
 color = mix(color,snow_color*mix(0.94,1.0,fine.y),snow);
 ALBEDO = color*mix(fog_shade,vec3(1.0),snow*0.6)*instance_tint.rgb;
 ROUGHNESS = mix(0.92,0.8,snow);
 SPECULAR = 0.2;
}
