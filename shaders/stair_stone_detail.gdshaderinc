// Same cobble finish flows onto the upper rock facets; no separate cap layer.
uniform bool stair_support = false;
uniform sampler2D stair_cobbles : filter_nearest_mipmap, repeat_enable;
vec3 stair_detail(vec3 p, vec3 n, vec3 axis, float edge_blend) {
 vec3 stone = pixel_asset_detail(p,n,axis);
 if (!stair_support || edge_blend <= 0.001) { return stone; }
 vec3 weights = pow(abs(normalize(n)),vec3(4.0));
 weights /= max(dot(weights,vec3(1.0)),0.0001);
 vec3 q = p/2.0;
 float cobble = (texture(stair_cobbles,q.zy).r*weights.x+texture(stair_cobbles,q.xz).r*weights.y+texture(stair_cobbles,q.xy).r*weights.z)*1.4;
 return mix(stone,vec3(cobble),edge_blend);
}
