// Shared scalar cluster maps, deliberately authored offline. No shader noise.
uniform sampler2D asset_detail : filter_nearest_mipmap, repeat_enable;
uniform int asset_kind = 0; // 1 bark, 2 leaves, 3 rock, 4 bridge wood
vec3 pixel_asset_detail(vec3 p, vec3 n, vec3 grain_axis) {
 vec3 weights = pow(abs(normalize(n)),vec3(4.0));
 weights /= max(dot(weights,vec3(1.0)),0.0001);
 vec3 pixel = p / 2.0; // 128px per two world units = 64 texels per tile.
 float value;
 if (asset_kind == 4) {
  vec3 axis = normalize(grain_axis);
  vec3 across = cross(vec3(0.0,1.0,0.0),axis);
  // Default boards follow local X; the loose broken rail supplies its
  // own longitudinal axis. Both follow tile quarter turns and flips.
  vec2 uv = vec2(dot(p,axis),mix(p.y,dot(p,across),weights.y)) / 2.0;
  value = texture(asset_detail,uv).r * 1.4;
 } else {
  // Three cheap reads avoid projecting a flat wallpaper onto sloped facets.
  value = (texture(asset_detail,pixel.zy).r*weights.x
         + texture(asset_detail,pixel.xz).r*weights.y
         + texture(asset_detail,pixel.xy).r*weights.z)*1.4;
 }
 return vec3(value);
}
