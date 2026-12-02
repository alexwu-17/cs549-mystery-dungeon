shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D coverage_mask : filter_linear, repeat_disable;
uniform sampler2D surface_field : filter_nearest, repeat_disable;
uniform vec2 mask_origin;
uniform vec2 mask_size;
uniform vec3 mist_color : source_color = vec3(0.65,0.70,0.73);
uniform float opacity = 0.102;
uniform float lowland_opacity_scale = 1.0;
uniform float preview_time = -1.0;
float hash(vec2 p) { return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453); }
float noise(vec2 p) {
 vec2 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void vertex() { POSITION = vec4(VERTEX.xy,0.0,1.0); }
void fragment() {
 float depth = texture(scene_depth,SCREEN_UV).r;
 if (depth <= 0.000001) { discard; } // Do not paint over sky/background.
 vec3 ndc = vec3(SCREEN_UV*2.0-1.0,depth);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
 ndc.z = depth*2.0-1.0;
#endif
 vec4 view = INV_PROJECTION_MATRIX*vec4(ndc,1.0);
 view /= view.w;
 vec3 behind = (INV_VIEW_MATRIX*view).xyz;
 vec2 cell = behind.xz-mask_origin+vec2(0.5);
 vec2 mask_uv = cell/mask_size;
 if (any(lessThan(mask_uv,vec2(0.0))) || any(greaterThan(mask_uv,vec2(1.0)))) { discard; }
 vec3 ground = texture(surface_field,mask_uv).rgb;
 float height = ground.r+dot(ground.gb,fract(cell)-vec2(0.5));
 // A continuous vertical envelope keeps faces and sprite heads above the low
 // atmosphere clear; there are no discrete height slices or tile sheet edges.
 float low_fog = 1.0-smoothstep(0.15,1.1,max(behind.y-height,0.0));
 float coverage = texture(coverage_mask,mask_uv).r;
 float mist_time = preview_time < 0.0 ? TIME : preview_time;
 vec2 advected = behind.xz-vec2(0.24,0.09)*mist_time;
 float cloud = noise(advected*0.35)*0.7+noise(advected*0.8)*0.3;
 float density = mix(0.65,1.0,cloud); // Subtle broad drift, never empty grid patches.
 ALBEDO = mist_color;
 // Continuous world-height blend, never a per-tile/discovery mask. Forest
 // lowlands can retain their colors while upper platforms keep their haze.
 float height_scale = mix(lowland_opacity_scale,1.0,smoothstep(0.35,2.35,behind.y));
 ALPHA = 1.0-exp(-max(opacity,0.0)*height_scale*1.5*density*low_fog*coverage);
}
