shader_type canvas_item;
// Stage 7.1: Gray State — clamps the whole screen to a 4-color palette and
// lays a horizontal scanline over it. Applied to a full-rect overlay ColorRect
// when Morale bottoms out.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float intensity : hint_range(0.0, 1.0) = 1.0;

const vec3 PAL0 = vec3(0.071, 0.071, 0.086);  // #121216
const vec3 PAL1 = vec3(0.227, 0.247, 0.345);  // #3a3f58
const vec3 PAL2 = vec3(0.541, 0.561, 0.769);  // #8a8fc4
const vec3 PAL3 = vec3(0.957, 0.957, 0.957);  // #f4f4f4

vec3 nearest_palette(vec3 c) {
	float lum = dot(c, vec3(0.299, 0.587, 0.114));
	if (lum < 0.18) { return PAL0; }
	if (lum < 0.45) { return PAL1; }
	if (lum < 0.75) { return PAL2; }
	return PAL3;
}

void fragment() {
	vec3 src = texture(screen_tex, SCREEN_UV).rgb;
	vec3 gray = nearest_palette(src);
	// Horizontal scanlines, every other screen row dimmed.
	float line = mod(floor(SCREEN_UV.y / SCREEN_PIXEL_SIZE.y), 2.0);
	gray *= mix(1.0, 0.82, line);
	COLOR = vec4(mix(src, gray, intensity), 1.0);
}
