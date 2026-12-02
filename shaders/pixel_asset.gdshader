shader_type spatial;
#include "res://shaders/pixel_asset_detail.gdshaderinc"
uniform vec3 base_color = vec3(1.0); // supplied in linear space
uniform vec3 shade = vec3(1.0); // original foliage fog shade, linear space
uniform bool vertex_tint = false;
uniform vec3 asset_local_center = vec3(0.0);
uniform vec3 local_grain_axis = vec3(1.0,0.0,0.0);
varying flat vec3 generic_grain_axis;
varying vec3 canopy_normal;
varying vec3 asset_world;
varying vec3 asset_normal;
void vertex() {
 asset_world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
 generic_grain_axis = normalize((MODEL_MATRIX * vec4(local_grain_axis,0.0)).xyz);
 asset_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
 canopy_normal = normalize(MODEL_NORMAL_MATRIX * (VERTEX-asset_local_center));
}
void fragment() {
 ALBEDO = base_color * shade * (vertex_tint ? COLOR.rgb : vec3(1.0)) * pixel_asset_detail(asset_world,asset_normal,generic_grain_axis);
 if (asset_kind == 2) {
  // A broad crown normal softens facet lighting without changing the silhouette.
  vec3 smooth_normal = normalize((VIEW_MATRIX * vec4(canopy_normal,0.0)).xyz);
  NORMAL = normalize(mix(NORMAL,smooth_normal,0.65));
 }
 ROUGHNESS = 0.92;
 SPECULAR = 0.2;
}
