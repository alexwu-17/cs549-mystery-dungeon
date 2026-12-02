shader_type canvas_item;
// GIF transparency also removed the enclosed white eye highlight. Restore only
// its exact atlas rectangle; the exterior and all other source pixels stay intact.
uniform vec4 eye_white_rect;
varying vec4 sprite_modulate;
void vertex() { sprite_modulate = COLOR; }
void fragment() {
 vec4 sprite = texture(TEXTURE, UV);
 vec2 pixel = UV / TEXTURE_PIXEL_SIZE;
 if (all(greaterThanEqual(pixel, eye_white_rect.xy)) && all(lessThan(pixel, eye_white_rect.zw))) {
  sprite = vec4(1.0);
 }
 COLOR = sprite * sprite_modulate;
}
