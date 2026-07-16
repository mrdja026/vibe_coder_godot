shader_type canvas_item;
// Gray State — clamps the screen to a 4-color desaturated (but warm) palette
// with a slowly scrolling horizontal scanline overlay. Applied to a full-rect
// overlay ColorRect when Morale bottoms out.

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float intensity : hint_range(0.0, 1.0) = 1.0;

const vec3 PAL0 = vec3(0.125, 0.110, 0.149);  // #201c26
const vec3 PAL1 = vec3(0.290, 0.255, 0.322);  // #4a4152
const vec3 PAL2 = vec3(0.639, 0.588, 0.671);  // #a396ab
const vec3 PAL3 = vec3(0.941, 0.910, 0.878);  // #f0e8e0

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
	// Scanlines scroll downward at a uniform rate (ADR spec).
	float row = floor(SCREEN_UV.y / SCREEN_PIXEL_SIZE.y - TIME * 12.0);
	gray *= mix(1.0, 0.84, mod(row, 2.0));
	COLOR = vec4(mix(src, gray, intensity), 1.0);
}
